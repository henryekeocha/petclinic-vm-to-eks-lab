#!/usr/bin/env bash
# Checkpoint 2: the assessment is written down (no TODOs left in the risk register).
source "$(dirname "$0")/../lib.sh"
f="$ROOT/docs/assessment/risk-register.md"
rows=$(grep -c '^| R[0-9]' "$f" || true)
ok "$rows risks in the register"
if grep -q 'TODO' "$ROOT"/docs/assessment/*.md; then die "TODOs left in docs/assessment"; fi
ls "$ROOT"/docs/assessment/raw/*.txt >/dev/null 2>&1 && ok "raw facts collected (scripts/assess.sh)" || warn "run scripts/assess.sh"
