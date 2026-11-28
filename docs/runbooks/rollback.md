# Runbook: rollback

**When:** errors rise on the k8s side of the tally, 5xx on the dashboard, or anyone says "roll back".

1. `scripts/rollback.sh`: sets `k8s_weight = 0` and applies only the ALB listener (`-target`), no prompt. Takes about 30 s including the 15 s deregistration delay.
2. Confirm: tally shows 100% legacy-vm, 0 bad.
3. Data is safe: both platforms use the same RDS, so nothing written during the cutover is lost.
4. Fix forward in Git (Argo syncs), re-run `scripts/verify/phase-5.sh`, then start the cutover again.

If the VMs were already stopped: `scripts/legacy-power.sh running`, wait for `legacy-vm` targets healthy, then rollback.
