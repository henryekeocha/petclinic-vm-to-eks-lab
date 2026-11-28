# Phase 6: Database, secrets, config

**Goal:** move the only stateful part first; both worlds share it.
```bash
scripts/apply-phase.sh 6        # creates RDS (~8 min, do it before the camera rolls)
scripts/migrate-db.sh           # freeze writes, dump VM -> RDS, compare counts, db_target=rds, restart
scripts/verify/phase-6.sh
```
**Files to show:** `terraform/modules/rds/main.tf`, `terraform/modules/ssm-secrets/main.tf`, `legacy/bin/fetch-db-env.sh`, `legacy/mysql/dump-to.sh`, `k8s/templates/{secretstore,externalsecret-db}.yaml`, the `database` block in `helm/petclinic-service/templates/deployment.yaml`, `.gitignore`.

**Checkpoint:** ExternalSecret `SecretSynced`; identical owners list from VMs (ALB) and Kubernetes (port-forward); password not in any repo file.

**Note:** the services override the config repo's `localhost:3306` via `SPRING_DATASOURCE_*` env vars (allowed by `allow-override`/`override-none` in `legacy/config-repo/application.yml`). Verify on the first dry run.
