# Phase 1: Tour of the legacy VM estate

**Goal:** show the "VMware-style" estate we are about to migrate.

**Before the camera (once):** `cp .env.example .env`, `cp terraform/bootstrap/terraform.tfvars.example terraform/bootstrap/terraform.tfvars` (set `alert_email`), `cp terraform/envs/lab/terraform.tfvars.example terraform/envs/lab/terraform.tfvars` (set `admin_cidrs`), then:
```bash
scripts/preflight.sh
scripts/apply-phase.sh 0                 # budgets, ECR, S3 (persistent, pennies)
scripts/fetch-source.sh && scripts/build-and-push.sh --jars
scripts/upload-artifacts.sh              # jars + legacy bundle -> S3
```
**On camera:**
```bash
scripts/apply-phase.sh 1                 # VPC, NAT, 4 VMs, ALB at 100% legacy (~6 min)
scripts/verify/phase-1.sh
aws ssm start-session --target <app-services id>   # systemctl status petclinic-customers-service
```
**Files to show:** `legacy/systemd/petclinic-customers-service.service`, `legacy/nginx/nginx.conf`, `legacy/bootstrap/vm.sh.tftpl` (`/etc/hosts`), `terraform/modules/legacy-vms/main.tf` (fixed IPs), `terraform/modules/alb-cutover/main.tf` (foreshadow the weights).

**Checkpoint:** UI 200 via ALB, owners JSON, `X-Served-By: legacy-vm`, 7 `petclinic-*` units active.

**Troubleshooting:** services restart a few times while config/discovery start (normal, `Restart=always`). Boot log: `/var/log/cloud-init-output.log`. Service log: `journalctl -u petclinic-<svc>`.
