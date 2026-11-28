# State inventory: where data lives

| State | Location (legacy) | Size | Survives restart? | Migration |
|---|---|---|---|---|
| Owners, pets, types | MySQL `petclinic` on vm-db | tiny (sample data) | yes | phase 6 dump -> RDS |
| Vets, specialties | MySQL `petclinic` | tiny | yes | phase 6 |
| Visits | MySQL `petclinic` | tiny | yes | phase 6 |
| Eureka registry | memory of discovery-server | - | no (rebuilt on start) | none needed |
| Config | files (pinned config repo) | KB | yes | baked into image |
| vets cache | memory of vets-service (`vets.cache.ttl: 60`) | - | no | none |
| HTTP sessions | none: UI is stateless (AngularJS + REST) | - | - | weighted routing is safe, no stickiness needed |
| Logs | journald on each VM | MB | rotates | stdout in pods; metrics in Prometheus |
| Schema/data init | `spring.sql.init.mode: ALWAYS` runs `schema.sql` (`CREATE TABLE IF NOT EXISTS`) and `data.sql` (`INSERT IGNORE`) on every start | - | idempotent | safe with multiple replicas and after the dump |

Conclusion: **MySQL is the only state that matters.** Move it first (phase 6) and make both platforms use it; then traffic can move freely in either direction.
