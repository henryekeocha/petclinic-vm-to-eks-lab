#!/usr/bin/env bash
# Phase 1 prep: put the jars + the legacy bundle where the VMs can download them.
source "$(dirname "$0")/lib.sh"
need aws tar
bucket=$(boot_out artifacts_bucket) || die "apply terraform/bootstrap first"
[[ -f "$ROOT/app/artifacts/api-gateway.jar" ]] || die "no jars: run scripts/build-and-push.sh --jars"

say "Packing legacy/ -> legacy-bundle.tgz"
tar -czf /tmp/legacy-bundle.tgz -C "$ROOT/legacy" bin systemd nginx mysql config-repo
aws s3 cp /tmp/legacy-bundle.tgz "s3://$bucket/legacy-bundle.tgz"

say "Uploading jars"
for svc in config-server discovery-server api-gateway admin-server customers-service vets-service visits-service; do
  aws s3 cp --only-show-errors "$ROOT/app/artifacts/$svc.jar" "s3://$bucket/jars/$svc.jar" && ok "$svc.jar"
done
