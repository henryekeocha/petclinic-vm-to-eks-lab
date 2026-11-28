#!/usr/bin/env bash
# Checkpoint 7: 100% on Kubernetes, k8s targets healthy.
source "$(dirname "$0")/../lib.sh"
need aws
echo "k8s_weight = $(tf_out k8s_weight)"
for tg in legacy_target_group_arn k8s_target_group_arn; do
  echo "== $tg"; aws elbv2 describe-target-health --target-group-arn "$(tf_out $tg)" \
    --query 'TargetHealthDescriptions[].[Target.Id,TargetHealth.State]' --output text
done
"$ROOT/scripts/verify/traffic-split.sh" 100
