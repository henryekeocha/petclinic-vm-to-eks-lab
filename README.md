# PetClinic: from VMware-style VMs to Kubernetes (EKS) with Terraform

> Status: **built and validated offline**. No AWS resources exist until you run the scripts.

A hands-on lab: migrate the [Spring PetClinic Microservices](https://github.com/spring-petclinic/spring-petclinic-microservices) estate (config server, Eureka, API gateway, customers, vets, visits, admin, MySQL) from a legacy VM setup (systemd units, nginx reverse proxy, a dedicated MySQL VM, simulated with EC2) to Amazon EKS. Built with Terraform and Argo CD, with **gradual traffic shifting and a live rollback**, then torn down. Expected AWS cost: about $18 (see [COST_ESTIMATE.md](COST_ESTIMATE.md)).

## 1. What you will build
See [docs/architecture.md](docs/architecture.md). One ALB with a weighted listener sends `100 - k8s_weight` % of traffic to the old VMs and `k8s_weight` % to the api-gateway pods on EKS. Both worlds share one database (RDS after phase 6), so moving traffic either way loses nothing.

## 2. Prerequisites
AWS account with a dedicated, least-privilege IAM user for the lab (policy and steps: [docs/aws-access.md](docs/aws-access.md)), AWS CLI v2 + session-manager-plugin, Terraform >= 1.9 (tested 1.17.2), kubectl, Helm 3, Docker, JDK 17 (Maven wrapper is in the upstream repo), Python 3, git. The cluster must be able to read this repo (Argo CD syncs from `repo_url`; the default is this public repo, or point it at your own fork).

## 3. Cost and safety first
- Everything is tagged `Project=petclinic-lab`; the IAM policy in `iam/` only lets the lab user touch resources carrying that tag or the `petclinic-` name prefix.
- Budgets: $40/month and $10/day email alerts (`terraform/bootstrap`).
- `scripts/cost-guard.sh` (read-only): what is running and for how long. `scripts/teardown.sh`: delete it all.
- Full lab burns about $0.52/hour. **Tear down after every session.**

## 4. Quick start
```bash
cp .env.example .env
cp terraform/bootstrap/terraform.tfvars.example terraform/bootstrap/terraform.tfvars   # alert_email (git-ignored, private)
cp terraform/envs/lab/terraform.tfvars.example terraform/envs/lab/terraform.tfvars     # git-ignored
scripts/set-my-ip.sh                 # writes admin_cidrs / alb_allowed_cidrs (your IP) into that file
make validate && make test           # offline checks, $0
scripts/preflight.sh
scripts/apply-phase.sh 0             # budgets, ECR, S3
scripts/fetch-source.sh && scripts/build-and-push.sh --jars --images --push
scripts/upload-artifacts.sh
scripts/apply-phase.sh 1             # legacy VMs + ALB
# ... phases 4-8: docs/phases/
scripts/teardown.sh                  # every session; --all at the very end
```

## 5. The eight phases
| Phase | Topic | Guide | Checkpoint |
|---|---|---|---|
| 1 | Tour of the legacy VMs | [phase-1](docs/phases/phase-1.md) | `scripts/verify/phase-1.sh` |
| 2 | Assessment: dependencies, config, state, risks | [phase-2](docs/phases/phase-2.md) | `scripts/verify/phase-2.sh` |
| 3 | Containerize every service | [phase-3](docs/phases/phase-3.md) | `scripts/verify/phase-3.sh` |
| 4 | Terraform the EKS cluster | [phase-4](docs/phases/phase-4.md) | `scripts/verify/phase-4.sh` |
| 5 | Helm + Argo CD app of apps | [phase-5](docs/phases/phase-5.md) | `scripts/verify/phase-5.sh` |
| 6 | Database, secrets, config | [phase-6](docs/phases/phase-6.md) | `scripts/verify/phase-6.sh` |
| 7 | Cutover with weighted traffic + rollback | [phase-7](docs/phases/phase-7.md) | `scripts/verify/phase-7.sh` |
| 8 | Observability + manager summary | [phase-8](docs/phases/phase-8.md) | `scripts/verify/phase-8.sh` |

## 6. Repo map
```
terraform/    bootstrap/ (budgets, ECR, S3)  envs/lab/ (root, phase flags, tests/)  modules/ (network, ssm-secrets, legacy-vms, alb-cutover, eks, eks-pod-identity, argocd-bootstrap, rds)
legacy/       what runs on the VMs: bootstrap/ (user-data), bin/, systemd/, nginx/, mysql/, config-repo/
docker/       one Dockerfile for all services, compose.yaml smoke test
helm/         petclinic-service/ (one generic chart) + values/<service>.yaml
argocd/       bootstrap/ (Argo values, root app)  apps/ (app-of-apps chart, sync waves)
k8s/          platform chart: SecretStore + ExternalSecrets
observability/ Prometheus + Grafana values, dashboards
scripts/      apply-phase, shift-traffic, rollback, migrate-db, cost-guard, teardown, verify/...
docs/         architecture, phases/, assessment/, runbooks/, pricing-snapshots/
```

## 7. How the cutover works
`terraform/modules/alb-cutover/main.tf`: the listener forwards to two target groups with weights `100 - var.k8s_weight` and `var.k8s_weight`. `scripts/shift-traffic.sh 10|50|100` changes the number and applies; `scripts/rollback.sh` sets it to 0 (listener-only apply, about 30 s). The k8s target group is filled with api-gateway pod IPs by a `TargetGroupBinding`.

## 8. Limitations (lab, not production)
HTTP only (no domain/TLS), single NAT, single-AZ RDS without backups, local Terraform state (holds the DB password: never commit it), no NetworkPolicies, all actuator endpoints exposed by upstream config.

## 9. Troubleshooting
Phase guides have per-phase notes. Common: `kubectl` Unauthorized -> `aws eks update-kubeconfig` with the identity that ran apply; services restarting on VMs during boot -> normal start-order retries; Argo waves stuck -> check `kubectl -n argocd get applications` and the child app's events.

## 10. Credits and license
Upstream Spring PetClinic Microservices and its config repo are Apache-2.0 (see [NOTICE.md](NOTICE.md)). This repo is licensed under the **Apache License 2.0** (see [LICENSE](LICENSE)).
