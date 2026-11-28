# scripts/

Offline (safe anywhere): `validate-offline.sh`, `cost-model.py`. Everything else talks to AWS from Henry's machine.

| Script | Phase | What it does |
|---|---|---|
| `set-my-ip.sh [extra/32...]` | 0 | write admin_cidrs + alb_allowed_cidrs (git-ignored tfvars); no AWS call |
| `preflight.sh` | 0 | tools, AWS identity, EKS version support, your IP (read-only) |
| `fetch-source.sh` | 1/3 | clone upstream at the pinned commit into `app/src` |
| `build-and-push.sh --jars/--images/--push` | 1/3 | Maven jars, Docker images, push to ECR |
| `upload-artifacts.sh` | 1 | jars + legacy bundle -> S3 |
| `apply-phase.sh 0/1/4/5/6 [--eks-only]` | all | set phase switches, `terraform apply` (asks first) |
| `assess.sh` | 2 | read-only facts from the VMs via SSM |
| `migrate-db.sh` | 6 | write freeze, dump VM -> RDS, compare counts, `db_target=rds`, restart |
| `shift-traffic.sh 0/10/50/100` | 7 | set `k8s_weight`, apply, sample traffic |
| `rollback.sh` | 7 | `k8s_weight=0`, listener-only apply, no prompt |
| `demo-break.sh on/off` | 7 | live-rollback demo: commit + push `replicas: 0` for customers-service to origin, force an Argo sync (and undo) |
| `legacy-power.sh stopped/running` | 7 | power VMs off/on (refuses to stop unless weight is 100) |
| `cost-guard.sh [--watch N / report]` | all | READ-ONLY list of billable resources + uptime; month-to-date cost |
| `teardown.sh [--all]` | end | destroy lab (and bootstrap with --all), then list leftovers |
| `verify/phase-N.sh`, `verify/traffic-split.sh` | 1-8 | checkpoint checks; traffic tally by `X-Served-By` header |
| `lib.sh` | - | shared helpers |
