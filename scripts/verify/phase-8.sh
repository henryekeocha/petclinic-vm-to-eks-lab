#!/usr/bin/env bash
# Checkpoint 8: Prometheus sees both worlds; Grafana is up; what is still billable.
source "$(dirname "$0")/../lib.sh"
need kubectl curl
kubectl -n observability get pods
kubectl -n observability port-forward svc/prometheus-server 19090:80 >/dev/null 2>&1 & pf=$!; sleep 3
curl -s 'localhost:19090/api/v1/query?query=sum%20by%20(platform)%20(up%7Bjob%3D~%22petclinic-.*%22%7D)' ; echo
kill $pf
echo "Grafana: kubectl -n observability port-forward svc/grafana 3000:80  -> dashboard 'PetClinic - Migration (VM to K8s)'"
"$ROOT/scripts/cost-guard.sh" || true   # no "report": billing stays off screen
