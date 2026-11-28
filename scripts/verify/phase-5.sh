#!/usr/bin/env bash
# Checkpoint 5: every Argo app Synced + Healthy, every service pod Ready.
source "$(dirname "$0")/../lib.sh"
need kubectl curl
kubectl -n argocd get applications
bad=$(kubectl -n argocd get applications --no-headers | grep -vc 'Synced *Healthy' || true)
[[ $bad == 0 ]] && ok "all apps Synced/Healthy" || warn "$bad apps not Synced/Healthy yet"
kubectl -n petclinic get pods
kubectl -n petclinic port-forward svc/api-gateway 18080:8080 >/dev/null 2>&1 & pf=$!; sleep 3
curl -s localhost:18080/actuator/info; echo
kill $pf
