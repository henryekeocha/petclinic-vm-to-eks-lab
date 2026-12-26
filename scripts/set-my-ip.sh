#!/usr/bin/env bash
# Write "who may reach the lab" into terraform/envs/lab/terraform.tfvars (git-ignored: it holds an IP).
#   set-my-ip.sh                      use this machine's public IP
#   set-my-ip.sh 198.51.100.7/32 ...  ALSO allow these extra addresses (for example a viewer's IP)
# admin_cidrs      = who may call the Kubernetes API (kubectl, Helm, Terraform run from here)
# alb_allowed_cidrs = who may open the demo app in a browser or with curl
# This only asks a public "what is my IP" website. It makes NO AWS calls.
source "$(dirname "$0")/lib.sh"
need curl python3
F="$LAB_DIR/terraform.tfvars"
[[ -f "$F" ]] || cp "$LAB_DIR/terraform.tfvars.example" "$F"
me="$(curl -fsS -m 10 https://api.ipify.org)" || die "could not look up the public IP"
[[ "$me" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "unexpected answer from the IP lookup"
python3 - "$F" "$me/32" ${1+"$@"} <<'PY'
import re, sys
path, me, extra = sys.argv[1], sys.argv[2], sys.argv[3:]
cidrs = [me] + extra
lst = "[" + ", ".join(f'"{c}"' for c in cidrs) + "]"
text = open(path).read()
for key in ("admin_cidrs", "alb_allowed_cidrs"):
    line = f"{key} = {lst}"
    pat = re.compile(rf"^#?\s*{key}\s*=.*$", re.M)
    text = pat.sub(line, text, count=1) if pat.search(text) else text.rstrip("\n") + "\n" + line + "\n"
open(path, "w").write(text)
PY
command -v terraform >/dev/null && terraform fmt "$F" >/dev/null
ok "wrote admin_cidrs and alb_allowed_cidrs to terraform/envs/lab/terraform.tfvars (git-ignored)"
warn "If this machine's public IP changes between sessions, run this script again."
