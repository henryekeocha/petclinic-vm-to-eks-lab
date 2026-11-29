#!/usr/bin/env bash
# Phase 7: move traffic from the VMs to Kubernetes.
#   shift-traffic.sh 10     -> 10% to Kubernetes, 90% to the VMs
#   shift-traffic.sh 100    -> all traffic to Kubernetes
# Only the ALB listener changes. Nothing is created or deleted.
source "$(dirname "$0")/lib.sh"
need terraform
WEIGHT="${1:?usage: shift-traffic.sh <0|10|50|100>}"
case "$WEIGHT" in 0|10|50|100) ;; *) [[ "${2:-}" == "--force" ]] || die "use 0, 10, 50 or 100 (or add --force)";; esac

say "Setting k8s_weight = $WEIGHT (was $(tfvar_get k8s_weight))"
tfvar_set k8s_weight "$WEIGHT"   # <- the dial
tf apply                          # plan shows ONE change: the listener weights

say "Sampling traffic (after ~20 s: the load balancer takes a moment to use new weights)"
sleep 20
"$ROOT/scripts/verify/traffic-split.sh" 100
