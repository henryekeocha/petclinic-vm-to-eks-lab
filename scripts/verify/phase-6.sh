#!/usr/bin/env bash
# Checkpoint 6: secrets come from SSM, and BOTH worlds read the SAME database.
source "$(dirname "$0")/../lib.sh"
need kubectl curl
kubectl -n petclinic get externalsecret petclinic-db
echo "db_host = $(tf_out db_host)"
legacy=$(curl -s "$(tf_out app_url)/api/customer/owners" -H 'Cache-Control: no-cache')   # weight 0 -> VMs
kubectl -n petclinic port-forward svc/api-gateway 18080:8080 >/dev/null 2>&1 & pf=$!; sleep 3
k8s=$(curl -s localhost:18080/api/customer/owners); kill $pf
[[ "$legacy" == "$k8s" ]] && ok "VMs and Kubernetes return identical owners -> one shared DB" || die "owners differ"
if grep -rIl "$(aws ssm get-parameter --name /petclinic/db/password --with-decryption --query Parameter.Value --output text)" "$ROOT" --exclude-dir=.terraform --exclude='*.tfstate*' 2>/dev/null; then
  die "the DB password is in a repo file!"
else ok "DB password is not in any repo file"; fi
