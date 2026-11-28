# Risk register

| ID | Risk | Likelihood | Impact | Mitigation | Phase |
|---|---|---|---|---|---|
| R1 | Config Server pulls config from a third-party GitHub repo at runtime | Medium | High (no config = no start) | Pin a copy, `native` backend, bake into image | 1, 3 |
| R2 | Default DB credentials (`root` / `petclinic`) in the config repo | High | High | Generated password in SSM; env override; External Secrets; nothing in Git | 6 |
| R3 | Neighbours found through hand-edited `/etc/hosts` and fixed IPs | High | Medium | Kubernetes Services with the same names; no code change | 5 |
| R4 | Single MySQL VM holds all state, no HA, no backups | Medium | High | Move to RDS (managed); for production add Multi-AZ + backups | 6 |
| R5 | Split-brain data if VMs and Kubernetes use different DBs during cutover | High if ignored | High | Both platforms share RDS before any traffic shifts | 6, 7 |
| R6 | Start order (config -> discovery -> rest) | High | Medium | Argo sync waves + startup probes | 5 |
| R7 | JVM memory vs container limits (OOM kills) | Medium | Medium | `MaxRAMPercentage=70`, requests/limits per service | 3, 5 |
| R8 | All actuator endpoints exposed | Medium | Medium | Only the gateway is behind the ALB; follow-up: restrict exposure | 8 (follow-up) |
| R9 | Moving everything at once = big blast radius | Medium | High | Gradual weights 10/50/100, live tally, one-command rollback (~30 s) | 7 |
| R10 | Rollback impossible if VMs are deleted too early | Low | High | Stop (not delete) VMs; keep 24 h; destroy later | 7 |
| R11 | No tracing on legacy | Low | Low | Zipkin in Kubernetes; accept gap on VMs | 8 |
| R12 | Logs only in journald | Medium | Low | stdout in pods; Prometheus/Grafana metrics | 8 |
| R13 | Cloud cost overrun from a forgotten environment | Medium | Medium | Budgets ($40/month, $10/day), `cost-guard.sh`, `teardown.sh` | all |
| R14 | No NetworkPolicies in the cluster | Medium | Medium | Out of lab scope; production: enable VPC CNI network policy | follow-up |
| R15 | HTTP only (no domain/TLS) | High | Low for lab | Production: Route 53 + ACM certificate on the ALB | follow-up |
