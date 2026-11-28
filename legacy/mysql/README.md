# legacy/mysql

- `init-db.sh`: runs once on the db VM (from `legacy/bin/setup-db.sh`): creates database `petclinic` and user `petclinic` with the password from SSM `/petclinic/db/password`. Tables + sample data are created by the services on first start (`spring.sql.init.mode: ALWAYS`, idempotent `CREATE TABLE IF NOT EXISTS` / `INSERT IGNORE`).
- `dump-to.sh <host>`: phase 6. `mysqldump | mysql` into RDS, then compares row counts (owners, pets, visits, vets). Called by `scripts/migrate-db.sh` through SSM Run Command.
