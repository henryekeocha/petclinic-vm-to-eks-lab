# Architecture

```
                         Internet
                            |
                 ALB (HTTP :80, Terraform)        <- module alb-cutover
          listener: weighted forward (k8s_weight)
           /                                \
  TG legacy-vm (100 - k)                TG k8s-pods (k)   <- filled by TargetGroupBinding
          |                                    |
  vm-web 10.20.10.10 (nginx)           api-gateway pods (x2)     EKS 1.36, 2x t3.large
          |                                    |
  vm-app-platform 10.20.10.11          config-server, discovery-server (Eureka),
   config, discovery, gateway, admin   customers, vets, visits, admin, zipkin
  vm-app-services 10.20.10.12                  |
   customers, vets, visits                     |
          \____________ MySQL ________________/
     phase 1-5: vm-db 10.20.10.13      phase 6+: RDS db.t4g.micro (shared by both)
```

- **One VPC** `10.20.0.0/16`, 2 AZs, public subnets (ALB, NAT), private subnets (VMs, nodes, RDS), one NAT gateway, free S3 gateway endpoint.
- **No SSH, no public IPs on machines.** VMs are reached with SSM Session Manager; EKS API is limited to `admin_cidrs`.
- **One source of truth for DB settings:** SSM Parameter Store `/petclinic/db/{host,username,password}`. VMs read it at service start (`legacy/bin/fetch-db-env.sh`); Kubernetes reads it via External Secrets. Phase 6 changes `host` once to move both worlds to RDS.
- **Same artifacts, two platforms:** the same jars run under systemd and in containers; upstream's `docker` profile hostnames are satisfied by `/etc/hosts` on VMs and by Service names in Kubernetes. No code changes.
- **Terraform owns AWS; Argo CD owns the cluster.** Terraform passes cluster facts (VPC id, target group ARN, image registry, `database.enabled`) to the root Argo app; Git holds everything else.
- **Teardown-safe:** nothing in Kubernetes creates AWS load balancers or volumes, so `terraform destroy` removes everything.

Phase switches (`terraform/envs/lab/phase.auto.tfvars.json`, written by scripts):

| Variable | Phase | Effect |
|---|---|---|
| `enable_legacy`, `enable_alb` | 1 | 4 VMs + ALB (100% legacy) |
| `enable_eks` | 4 | cluster, node group, add-ons, Pod Identity roles |
| `enable_argocd` | 5 | Argo CD + root app |
| `enable_rds` | 6 | RDS MySQL |
| `db_target = "rds"` | 6 | SSM host -> RDS; Kubernetes `database.enabled=true` |
| `k8s_weight` | 7 | 0 / 10 / 50 / 100 traffic to Kubernetes |
| `legacy_power = "stopped"` | 7 | VMs powered off (disks kept for rollback) |
