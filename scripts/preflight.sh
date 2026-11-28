#!/usr/bin/env bash
# Checks your laptop is ready BEFORE anything costs money. Read-only.
source "$(dirname "$0")/lib.sh"

say "Tools"
for c in aws terraform kubectl helm docker java git python3 session-manager-plugin; do
  if command -v "$c" >/dev/null; then ok "$c"; else warn "$c not found"; fi
done
terraform version | head -1

say "AWS identity (read-only)"
aws sts get-caller-identity --output table || die "no working AWS credentials: set AWS_PROFILE (see docs/aws-access.md)"

say "Region: $AWS_REGION"

say "EKS version ${EKS_K8S_VERSION} must be in STANDARD support (extended = \$0.60/h)"
status=$(aws eks describe-cluster-versions --cluster-versions "$EKS_K8S_VERSION" \
          --query 'clusterVersions[0].versionStatus' --output text 2>/dev/null || echo unknown)
[[ "$status" == "STANDARD_SUPPORT" ]] && ok "$EKS_K8S_VERSION is $status" || warn "$EKS_K8S_VERSION status: $status - change kubernetes_version"

say "Your public IP (put it in terraform.tfvars admin_cidrs)"
echo "  $(curl -s https://checkip.amazonaws.com)/32"

say "Anything already running? (cost-guard)"
"$ROOT/scripts/cost-guard.sh" || true
