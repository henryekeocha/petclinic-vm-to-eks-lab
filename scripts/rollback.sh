#!/usr/bin/env bash
# Phase 7: EMERGENCY. Send 100% of traffic back to the VMs, right now.
# No questions asked, and only the listener is touched (-target), so it is fast.
source "$(dirname "$0")/lib.sh"
need terraform
say "ROLLBACK: k8s_weight -> 0"
tfvar_set k8s_weight 0
tf apply -auto-approve -target='module.alb[0].aws_lb_listener.http'
ok "All traffic is on the legacy VMs again."
sleep 15   # the load balancer needs a few seconds to switch over
"$ROOT/scripts/verify/traffic-split.sh" 50
