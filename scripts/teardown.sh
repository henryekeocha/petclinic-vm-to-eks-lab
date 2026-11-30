#!/usr/bin/env bash
# Delete the lab so it stops costing money.
#   teardown.sh          destroy terraform/envs/lab (everything per-session)
#   teardown.sh --all    ALSO destroy terraform/bootstrap (budgets, ECR images, S3 bucket)
# Then lists anything still tagged Project=petclinic-lab (read-only check).
source "$(dirname "$0")/lib.sh"
need terraform aws
ALL="${1:-}"

echo "This DELETES the lab in $AWS_REGION (VMs, EKS, RDS, ALB, NAT, VPC)."
[[ "$ALL" == "--all" ]] && echo "  --all: also budgets, ECR repos with images, and the artifacts bucket."
read -r -p "Type 'destroy' to continue: " answer
[[ "$answer" == "destroy" ]] || die "cancelled"

if [[ -d "$LAB_DIR/.terraform" ]]; then
  say "terraform destroy (lab)"
  # A second pass catches the NAT address AWS is still letting go of.
  tf destroy -auto-approve || { warn "retrying once"; sleep 20; tf destroy -auto-approve; }
fi

# Reset the phase switches so the next session starts from zero.
rm -f "$TFVARS_JSON"

if [[ "$ALL" == "--all" && -d "$BOOT_DIR/.terraform" ]]; then
  say "terraform destroy (bootstrap)"
  terraform -chdir="$BOOT_DIR" destroy -auto-approve
fi

say "Leftovers tagged Project=$PROJECT_TAG (should be empty, or bootstrap only):"
aws resourcegroupstaggingapi get-resources --tag-filters "Key=Project,Values=$PROJECT_TAG" \
  --query 'ResourceTagMappingList[].ResourceARN' --output text | tr '\t' '\n' | _mask
"$ROOT/scripts/cost-guard.sh" || true
