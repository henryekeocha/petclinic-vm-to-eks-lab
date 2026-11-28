#!/usr/bin/env bash
# Offline checks only: no AWS calls, no cluster needed. Safe to run anywhere.
#   terraform fmt/validate, helm lint/template, kubeconform, shellcheck
source "$(dirname "$0")/lib.sh"
need terraform helm kubeconform
fail=0
CRDS='https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
kc() { kubeconform -strict -summary -schema-location default -schema-location "$CRDS" -kubernetes-version 1.33.0 "$@"; }

say "terraform fmt"
terraform fmt -check -recursive "$ROOT/terraform" && ok fmt || { warn "fmt: run terraform fmt -recursive"; fail=1; }

for d in "$BOOT_DIR" "$LAB_DIR"; do
  say "terraform validate $(basename "$d")"
  terraform -chdir="$d" init -backend=false -input=false >/dev/null && terraform -chdir="$d" validate || fail=1
done

say "helm lint + kubeconform: service chart x every values file"
for v in "$ROOT"/helm/values/*.yaml; do
  args=(-f "$v" --set image.registry=123456789012.dkr.ecr.us-east-1.amazonaws.com/petclinic --set database.enabled=true
        --set targetGroupBinding.targetGroupArn=arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/x/1)
  helm lint --quiet "$ROOT/helm/petclinic-service" "${args[@]}" >/dev/null || { warn "lint $v"; fail=1; }
  helm template t "$ROOT/helm/petclinic-service" "${args[@]}" | kc - >/dev/null || { warn "kubeconform $v"; fail=1; }
done
ok "service chart"

say "platform chart (k8s/)"
helm lint --quiet "$ROOT/k8s" --set genai.enabled=true >/dev/null && helm template p "$ROOT/k8s" --set genai.enabled=true | kc - || fail=1

say "app-of-apps chart (argocd/apps)"
helm lint --quiet "$ROOT/argocd/apps" --set genai.enabled=true >/dev/null && helm template a "$ROOT/argocd/apps" --set genai.enabled=true | kc - || fail=1
kc "$ROOT/argocd/bootstrap/root-app.yaml" || fail=1

say "dashboards (kustomize)"
if command -v kustomize >/dev/null; then kustomize build "$ROOT/observability/dashboards" | kc - || fail=1; fi

say "IAM policies (valid JSON, under the 6,144-character limit, no account IDs)"
python3 - "$ROOT"/iam/*.json <<'PY' && ok "iam policies" || fail=1
import json, re, sys
bad = 0
for f in sys.argv[1:]:
    text = open(f).read()
    size = len(re.sub(r"\s", "", json.dumps(json.loads(text))))
    if size > 6144 or re.search(r"\b\d{12}\b", text):
        print("PROBLEM:", f, size); bad = 1
sys.exit(bad)
PY

if command -v shellcheck >/dev/null; then
  say "shellcheck"
  shellcheck -x -S warning "$ROOT"/scripts/*.sh "$ROOT"/scripts/verify/*.sh "$ROOT"/legacy/bin/*.sh "$ROOT"/legacy/mysql/*.sh && ok shellcheck || fail=1
fi

[[ $fail == 0 ]] && ok "ALL OFFLINE CHECKS PASSED" || die "some checks failed"
