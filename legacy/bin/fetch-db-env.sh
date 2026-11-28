#!/bin/bash
# Runs right before each database service starts (ExecStartPre in its unit).
# Reads WHERE the database is and the password from SSM Parameter Store,
# and writes them to a file only root and the service can read.
# Phase 6 changes /petclinic/db/host -> a restart moves the service to RDS.
set -euo pipefail
source /etc/petclinic/lab.env

get() { aws ssm get-parameter --name "${SSM_PREFIX}/db/$1" --with-decryption --query Parameter.Value --output text; }

DB_HOST=$(get host)
mkdir -p /run/petclinic
umask 077
cat > /run/petclinic/db.env <<ENV
SPRING_DATASOURCE_URL=jdbc:mysql://${DB_HOST}:3306/petclinic?allowPublicKeyRetrieval=true&sslMode=PREFERRED
SPRING_DATASOURCE_USERNAME=$(get username)
SPRING_DATASOURCE_PASSWORD=$(get password)
ENV
chown petclinic /run/petclinic/db.env
