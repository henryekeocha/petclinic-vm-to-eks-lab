# legacy/systemd

One unit per Spring Boot service (`petclinic-<service>.service`), installed by `legacy/bin/install-services.sh`.
- `EnvironmentFile=/etc/petclinic/common.env`: platform tag, tracing off.
- DB services (customers, vets, visits) run `ExecStartPre=+/opt/petclinic/bin/fetch-db-env.sh` which writes `/run/petclinic/db.env` from SSM. Changing `/petclinic/db/host` and restarting moves them to another database (phase 6).
- `Restart=always` + `RestartSec=10` is how the legacy estate copes with start order (config -> discovery -> the rest).
