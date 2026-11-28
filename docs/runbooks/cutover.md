# Runbook: cutover (phase 7)

Preconditions (all must be true):
- [ ] `scripts/verify/phase-6.sh` passes (both platforms on RDS, identical data)
- [ ] `kubectl -n argocd get applications`: all Synced/Healthy
- [ ] `aws elbv2 describe-target-health` on the k8s target group: all `healthy`
- [ ] Grafana Migration dashboard open; `scripts/verify/traffic-split.sh 20 --loop` running

| Step | Command | Bake | Go / no-go |
|---|---|---|---|
| 1 | `scripts/shift-traffic.sh 10` | 5 min | k8s "bad" = 0, 5xx flat |
| 2 | `scripts/shift-traffic.sh 50` | 10 min | same; latency similar |
| 3 | `scripts/shift-traffic.sh 100` | 30 min | same |
| 4 | keep VMs running 24 h, then `scripts/legacy-power.sh stopped` | | |
| 5 | decommission later: `enable_legacy=false` in `phase.auto.tfvars.json` + apply | | |

Any no-go: `scripts/rollback.sh` (see rollback.md).
