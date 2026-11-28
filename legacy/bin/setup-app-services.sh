#!/bin/bash
# app-services VM: the business services that own the data.
set -euxo pipefail
/opt/petclinic/bin/install-services.sh customers-service vets-service visits-service
