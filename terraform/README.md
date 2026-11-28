# terraform/: infrastructure as code for both estates

```
terraform/
  bootstrap/            persistent, cheap: budgets ($40/month, $10/day), 8 ECR repos, artifacts S3 bucket
  envs/lab/             THE root module you apply; phases are feature flags
    tests/              terraform test with mock providers: every phase planned with $0 and no AWS account
  modules/
    network/            VPC, 2 public + 2 private subnets, IGW, 1 NAT, routes, S3 endpoint
    ssm-secrets/        generated DB password + db host/user + genai key in SSM Parameter Store
    legacy-vms/         4 EC2 VMs (fixed IPs, user-data, SSM role, security groups, power state)
    alb-cutover/        ALB + 2 target groups + weighted listener (k8s_weight)
    eks/                cluster, IAM, launch template, managed node group, add-ons, access entries
    eks-pod-identity/   IAM roles + Pod Identity for the LB controller and External Secrets
    argocd-bootstrap/   Argo CD (Helm) + the root app of apps
    rds/                RDS MySQL 8.4 db.t4g.micro (phase 6)
```

State is local (`terraform.tfstate`, git-ignored; it contains the DB password). Providers are pinned in `versions.tf`; commit `.terraform.lock.hcl`.

Phases are switched by `terraform/envs/lab/phase.auto.tfvars.json`, written by `scripts/apply-phase.sh`, `shift-traffic.sh`, `migrate-db.sh`, `legacy-power.sh`. You can also edit it by hand and run `terraform apply`.

Offline checks: `make validate` and `make test`.
