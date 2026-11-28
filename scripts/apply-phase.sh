#!/usr/bin/env bash
# Turn on everything up to phase N, then run terraform apply.
#   apply-phase.sh 0             persistent stack (budgets, ECR, S3)
#   apply-phase.sh 1             legacy VMs + ALB
#   apply-phase.sh 4 [--eks-only] EKS (with --eks-only: no legacy VMs, for session B)
#   apply-phase.sh 5             + Argo CD
#   apply-phase.sh 6             + RDS (then run scripts/migrate-db.sh)
# The switches are saved in terraform/envs/lab/phase.auto.tfvars.json.
source "$(dirname "$0")/lib.sh"
need terraform
PHASE="${1:?usage: apply-phase.sh <0|1|4|5|6> [--eks-only]}"
EKS_ONLY="${2:-}"

if [[ "$PHASE" == 0 ]]; then
  terraform -chdir="$BOOT_DIR" init -input=false
  terraform -chdir="$BOOT_DIR" apply
  exit 0
fi

legacy=false; eks=false; argocd=false; rds=false
(( PHASE >= 1 )) && legacy=true
(( PHASE >= 4 )) && eks=true
(( PHASE >= 5 )) && argocd=true
(( PHASE >= 6 )) && rds=true
[[ "$EKS_ONLY" == "--eks-only" ]] && legacy=false

# These lines ARE the phase: flip a switch, Terraform builds the difference.
tfvar_set enable_legacy "$legacy"
tfvar_set enable_alb    "$legacy"
tfvar_set enable_eks    "$eks"
tfvar_set enable_argocd "$argocd"
tfvar_set enable_rds    "$rds"
[[ -n "$(tfvar_get k8s_weight)" ]] || tfvar_set k8s_weight 0
[[ -n "$(tfvar_get db_target)" ]]  || tfvar_set db_target '"vm"'

say "Phase $PHASE switches:"; cat "$TFVARS_JSON"
tf init -input=false
tf apply        # shows the plan and asks "yes" first

if $eks; then
  say "Connect kubectl:"; eval "$(tf_out kubeconfig_command)"
fi
tf output app_url 2>/dev/null || true
