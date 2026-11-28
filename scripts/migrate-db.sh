#!/usr/bin/env bash
# Phase 6: move the data from the legacy MySQL VM to RDS, then point
# BOTH worlds (VMs and Kubernetes) at RDS. Run after apply-phase.sh 6.
source "$(dirname "$0")/lib.sh"
need aws terraform
rds=$(tf_out rds_address) || die "no RDS yet: run scripts/apply-phase.sh 6"
app=$(legacy_id app-services); db=$(legacy_id db)
[[ -n "$app" && -n "$db" ]] || die "legacy VMs not found"
confirm "This stops legacy writes for ~2 minutes and copies the DB to $rds."

say "1/4 Write freeze: stop the services that write to MySQL"
ssm_run "$app" "systemctl stop petclinic-customers-service petclinic-vets-service petclinic-visits-service"

say "2/4 Copy the data VM -> RDS and compare row counts"
ssm_run "$db" "/opt/petclinic/mysql/dump-to.sh $rds"

say "3/4 Flip the switch: db_target = rds (SSM host param + Kubernetes database.enabled)"
tfvar_set db_target '"rds"'
tf apply

say "4/4 Start the legacy services again (they now read the RDS host from SSM)"
ssm_run "$app" "systemctl start petclinic-customers-service petclinic-vets-service petclinic-visits-service"

ok "Done. Both worlds now share RDS. Check with scripts/verify/phase-6.sh"
