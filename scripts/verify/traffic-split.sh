#!/usr/bin/env bash
# Sends N requests to the ALB and counts who answered.
#   legacy-vm = the response had the nginx header "X-Served-By: legacy-vm"
#   k8s       = it did not (it came straight from an api-gateway pod)
# "bad" = not HTTP 200, or not a JSON list of owners.
#   traffic-split.sh 100          one sample of 100 requests
#   traffic-split.sh 20 --loop    keep sampling (for the live rollback demo)
source "$(dirname "$0")/../lib.sh"
need curl
N="${1:-100}"; LOOP="${2:-}"
url="$(tf_out app_url)/api/customer/owners"
[[ "$url" == http* ]] || die "no app_url: is enable_alb on?"

sample() {
  local legacy=0 k8s=0 bad_legacy=0 bad_k8s=0 hdr body code who
  hdr=$(mktemp); body=$(mktemp)
  for _ in $(seq "$N"); do
    code=$(curl -s -m 5 -D "$hdr" -o "$body" -w '%{http_code}' "$url" || echo 000)
    if grep -qi '^x-served-by: legacy-vm' "$hdr"; then who=legacy; else who=k8s; fi
    if [[ "$code" == 200 && "$(head -c1 "$body")" == "[" ]]; then
      [[ $who == legacy ]] && legacy=$((legacy+1)) || k8s=$((k8s+1))
    else
      [[ $who == legacy ]] && bad_legacy=$((bad_legacy+1)) || bad_k8s=$((bad_k8s+1))
    fi
  done
  rm -f "$hdr" "$body"
  printf '%s  weight=%s%%  legacy-vm: %3d ok %3d bad | k8s: %3d ok %3d bad\n' \
    "$(date +%H:%M:%S)" "$(tfvar_get k8s_weight)" "$legacy" "$bad_legacy" "$k8s" "$bad_k8s"
}

if [[ "$LOOP" == "--loop" ]]; then while true; do sample; done; else sample; fi
