#!/bin/bash
# app-platform VM: the "plumbing" services everyone else needs first.
set -euxo pipefail
# Config Server reads its settings from this folder (no GitHub at runtime).
mkdir -p /etc/petclinic/config-repo
cp -r /opt/petclinic/config-repo/. /etc/petclinic/config-repo/
/opt/petclinic/bin/install-services.sh config-server discovery-server api-gateway admin-server
