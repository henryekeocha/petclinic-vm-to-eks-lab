#!/usr/bin/env bash
# Phase 7 live-rollback demo: ship a BAD change to Kubernetes, the GitOps way.
#   demo-break.sh on    commit "customers-service replicas: 0", push, sync now
#   demo-break.sh off   remove that line again, commit, push, sync now
# Why Git and not "kubectl scale"? Argo CD selfHeal would undo a hand edit in seconds.
# NOTE: this pushes to the repo Argo CD watches (origin). Run it only while recording.
source "$(dirname "$0")/lib.sh"
need git kubectl
F="$ROOT/helm/values/customers-service.yaml"

case "${1:-}" in
  on)
    grep -q 'DEMO BREAK' "$F" && die "already broken"
    echo "replicas: 0   # DEMO BREAK: no customers-service pods on Kubernetes" >> "$F"
    git -C "$ROOT" commit -qm "demo: break customers-service on Kubernetes" -- "$F" ;;
  off)
    grep -q 'DEMO BREAK' "$F" || die "nothing to fix"
    sed -i.bak '/DEMO BREAK/d' "$F" && rm -f "$F.bak"
    git -C "$ROOT" commit -qm "demo: fix customers-service on Kubernetes" -- "$F" ;;
  *) die "use on or off" ;;
esac

git -C "$ROOT" push
# Ask Argo CD to look at Git right now instead of in ~3 minutes.
kubectl -n argocd annotate application customers-service argocd.argoproj.io/refresh=hard --overwrite >/dev/null
ok "pushed; Argo CD is syncing customers-service now"
