# legacy/bootstrap

`vm.sh.tftpl` is the EC2 user-data that Terraform renders for each legacy VM (`terraform/modules/legacy-vms`).
It writes `/etc/hosts`, downloads `legacy-bundle.tgz` (built by `scripts/upload-artifacts.sh` from `legacy/`)
from the artifacts bucket, then runs `/opt/petclinic/bin/setup-<role>.sh`.

Roles: `web` (nginx), `app-platform` (config, discovery, gateway, admin), `app-services` (customers, vets, visits), `db` (MySQL 8.4).
