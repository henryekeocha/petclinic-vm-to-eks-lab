# Phase 7: Cutover with weighted traffic + live rollback

**Goal:** move 100% of traffic to Kubernetes in steps, and prove the way back.
```bash
scripts/verify/traffic-split.sh 20 --loop   # terminal 2: live tally
scripts/shift-traffic.sh 10
scripts/shift-traffic.sh 50
# break it on purpose:
scripts/demo-break.sh on    # Git commit: customers-service replicas 0 -> k8s "bad" count rises
scripts/rollback.sh                                                # back to 0% in ~30 s
scripts/demo-break.sh off   # fix forward in Git; wait for customers-service Healthy
scripts/shift-traffic.sh 50 && scripts/shift-traffic.sh 100
scripts/verify/phase-7.sh
```
Keep the VMs for a fast rollback, then power them off with `scripts/legacy-power.sh stopped` (disks kept; `running` brings them back).

Why `demo-break.sh` and not `kubectl scale`? Argo CD `selfHeal` would undo a hand edit within seconds, so the break has to arrive through Git (pushes to the repo Argo CD watches).

**Files to show:** `terraform/modules/alb-cutover/main.tf` (the two `weight` lines), `variables.tf` validation, `helm/petclinic-service/templates/targetgroupbinding.yaml`, `scripts/shift-traffic.sh`, `scripts/rollback.sh`, `scripts/verify/traffic-split.sh`, `docs/runbooks/{cutover,rollback}.md`.

**Checkpoint:** tally tracks 10/50/100%; after rollback 100% legacy and 0 bad; at the end k8s targets healthy and 100% k8s.
