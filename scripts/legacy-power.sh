#!/usr/bin/env bash
# Phase 7 aftercare: power the legacy VMs off (disks kept) or back on.
#   legacy-power.sh stopped   |   legacy-power.sh running
source "$(dirname "$0")/lib.sh"
STATE="${1:?usage: legacy-power.sh stopped|running}"
[[ "$STATE" == stopped || "$STATE" == running ]] || die "use stopped or running"
[[ "$STATE" == stopped && "$(tfvar_get k8s_weight)" != 100 ]] && die "k8s_weight is not 100: VMs still get traffic"
tfvar_set legacy_power "\"$STATE\""
tf apply
