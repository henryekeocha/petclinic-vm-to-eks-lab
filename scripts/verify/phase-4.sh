#!/usr/bin/env bash
# Checkpoint 4: EKS is up, 2 nodes Ready, system pods Running.
source "$(dirname "$0")/../lib.sh"
need kubectl
ready=$(kubectl get nodes --no-headers | grep -c ' Ready ' || true)
[[ $ready -ge 2 ]] && ok "$ready nodes Ready" || die "$ready nodes Ready"
kubectl get pods -A
echo "Terraform resources in state: $(tf state list | wc -l)"
