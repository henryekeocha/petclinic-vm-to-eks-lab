#!/usr/bin/env bash
# Shared helpers for every script. Source it:  source "$(dirname "$0")/lib.sh"
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAB_DIR="$ROOT/terraform/envs/lab"
BOOT_DIR="$ROOT/terraform/bootstrap"
TFVARS_JSON="$LAB_DIR/phase.auto.tfvars.json"   # the phase switches (git-ignored)
export PROJECT_TAG="petclinic-lab"

# shellcheck disable=SC1091
source "$ROOT/versions.env"
if [[ -f "$ROOT/.env" ]]; then set -a; source "$ROOT/.env"; set +a; fi
export AWS_REGION="${AWS_REGION:-us-east-1}"

say()  { printf '\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { printf '\033[1;32m  OK  %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m WARN %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m FAIL %s\033[0m\n' "$*" >&2; exit 1; }
need() { for c in "$@"; do command -v "$c" >/dev/null || die "missing tool: $c"; done; }

confirm() {  # confirm "question" -> continues only on "yes"
  local answer
  read -r -p "$1 Type 'yes' to continue: " answer
  [[ "$answer" == "yes" ]] || die "cancelled"
}

# Read/write one value in phase.auto.tfvars.json (Terraform loads it automatically).
tfvar_set() {  # tfvar_set k8s_weight 50   |   tfvar_set db_target '"rds"'
  python3 - "$TFVARS_JSON" "$1" "$2" <<'PY'
import json, os, sys
path, key, raw = sys.argv[1:4]
data = json.load(open(path)) if os.path.exists(path) else {}
data[key] = json.loads(raw)
json.dump(data, open(path, "w"), indent=2, sort_keys=True)
PY
}

tfvar_get() {
  python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2], ''))" "$TFVARS_JSON" "$1" 2>/dev/null || true
}

# Terraform prints ARNs; hide the 12-digit account number so it never shows on screen.
_mask()   { perl -e '$|=1; while (sysread(STDIN, $b, 65536)) { $b =~ s/\b\d{12}\b/************/g; print $b }'; }
tf()      { terraform -chdir="$LAB_DIR" "$@" 2> >(_mask >&2) | _mask; return "${PIPESTATUS[0]}"; }
tf_out()  { terraform -chdir="$LAB_DIR" output -raw "$1" 2>/dev/null; }
boot_out(){ terraform -chdir="$BOOT_DIR" output -raw "$1" 2>/dev/null; }

# Run a shell command on a legacy VM through SSM (no SSH). Prints the output.
ssm_run() {  # ssm_run <instance-id> "<commands>"
  local id="$1" cmd="$2" cid
  cid=$(aws ssm send-command --instance-ids "$id" --document-name AWS-RunShellScript \
        --parameters "$(python3 -c 'import json,sys; print(json.dumps({"commands":[sys.argv[1]]}))' "$cmd")" \
        --query Command.CommandId --output text)
  aws ssm wait command-executed --command-id "$cid" --instance-id "$id" || true
  aws ssm get-command-invocation --command-id "$cid" --instance-id "$id" \
      --query '[Status,StandardOutputContent,StandardErrorContent]' --output text
}

legacy_id() {  # legacy_id web|app-platform|app-services|db
  tf output -json legacy_instance_ids | python3 -c "import json,sys; print(json.load(sys.stdin).get(sys.argv[1],''))" "$1"
}
