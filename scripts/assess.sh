#!/usr/bin/env bash
# Phase 2: collect facts from every legacy VM (read-only) into docs/assessment/raw/.
source "$(dirname "$0")/lib.sh"
need aws
out="$ROOT/docs/assessment/raw"; mkdir -p "$out"
for vm in web app-platform app-services db; do
  id=$(legacy_id "$vm"); [[ -n "$id" ]] || die "no VM $vm"
  say "Collecting from $vm ($id)"
  ssm_run "$id" '
    echo "## hostname"; hostname; echo
    echo "## /etc/hosts (hard-coded neighbours)"; cat /etc/hosts; echo
    echo "## listening ports"; ss -tlnp; echo
    echo "## petclinic units"; systemctl list-units "petclinic-*" --no-pager || true; echo
    echo "## memory"; free -m; echo
    echo "## disk"; df -h /; echo
    echo "## java"; java -version 2>&1 || true; echo
    echo "## mysql tables"; mysql -uroot -p"$(aws ssm get-parameter --name /petclinic/db/password --with-decryption --query Parameter.Value --output text --region '"$AWS_REGION"')" -e "SELECT table_name, table_rows FROM information_schema.tables WHERE table_schema=\"petclinic\"" 2>/dev/null || true
  ' > "$out/$vm.txt"
  ok "docs/assessment/raw/$vm.txt"
done
