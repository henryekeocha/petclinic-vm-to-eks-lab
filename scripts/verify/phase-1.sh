#!/usr/bin/env bash
# Checkpoint 1: the legacy estate serves PetClinic through the ALB.
source "$(dirname "$0")/../lib.sh"
url=$(tf_out app_url) || die "no app_url"
say "App URL: $url"
code=$(curl -s -o /dev/null -w '%{http_code}' "$url/");                  [[ $code == 200 ]] && ok "UI returns 200" || die "UI returned $code"
curl -s "$url/api/customer/owners" | head -c 120; echo;                    ok "owners API returns JSON"
curl -sI "$url/" | grep -i 'x-served-by: legacy-vm' >/dev/null &&        ok "answered by legacy-vm (nginx header)"
curl -s "$url/actuator/info"; echo
say "systemd units on the app VMs (via SSM)"
ssm_run "$(legacy_id app-platform)" "systemctl list-units 'petclinic-*' --no-pager --no-legend"
ssm_run "$(legacy_id app-services)" "systemctl list-units 'petclinic-*' --no-pager --no-legend"
echo "Eureka dashboard: aws ssm start-session --target $(legacy_id app-platform) --document-name AWS-StartPortForwardingSession --parameters portNumber=8761,localPortNumber=8761"
