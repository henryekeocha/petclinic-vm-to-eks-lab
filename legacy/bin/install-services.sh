#!/bin/bash
# Installs Java, downloads one jar per service, and turns on its systemd unit.
# Usage: install-services.sh <service> [<service> ...]
set -euxo pipefail
source /etc/petclinic/lab.env

dnf install -y java-17-amazon-corretto-headless   # Java 17, same as the containers
id petclinic >/dev/null 2>&1 || useradd --system --home /opt/petclinic --shell /sbin/nologin petclinic

# Settings shared by every service on this VM.
cat > /etc/petclinic/common.env <<'ENV'
# Tell the app which world it is running in (shows up in /actuator/info).
INFO_PLATFORM=legacy-vm
MANAGEMENT_INFO_ENV_ENABLED=true
# The legacy estate has no Zipkin server: don't try to send traces.
MANAGEMENT_TRACING_SAMPLING_PROBABILITY=0.0
ENV

mkdir -p /opt/petclinic/jars
for svc in "$@"; do
  aws s3 cp "s3://${ARTIFACTS_BUCKET}/jars/${svc}.jar" "/opt/petclinic/jars/${svc}.jar"
  cp "/opt/petclinic/systemd/petclinic-${svc}.service" /etc/systemd/system/
done
chown -R petclinic:petclinic /opt/petclinic/jars

systemctl daemon-reload
for svc in "$@"; do
  systemctl enable --now "petclinic-${svc}.service"
done
