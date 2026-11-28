# Dependency map (legacy estate)

```
Browser -> ALB :80 -> nginx (vm-web) -> api-gateway :8080 (vm-app-platform)
api-gateway --lb://--> customers-service :8081, visits-service :8082, vets-service :8083 (vm-app-services)  [via Eureka]
every service --> config-server :8888 (at startup; fails fast if missing)
every service --> discovery-server :8761 (register + look up)
customers / vets / visits --> MySQL :3306 (vm-db)
admin-server --> discovery-server (finds apps to monitor)
every VM --> S3 (jars), SSM (parameters, sessions) through the NAT / S3 endpoint
```

| From | To | How it is found | Port | Breaks if missing |
|---|---|---|---|---|
| nginx | api-gateway | `/etc/hosts` name `api-gateway` | 8080 | whole site |
| all services | config-server | `/etc/hosts` + `docker` profile URL `http://config-server:8888` | 8888 | service will not start |
| all services | discovery-server | config `eureka.client.serviceUrl.defaultZone` | 8761 | gateway can't route |
| api-gateway | customers/vets/visits | Eureka (`lb://`), registered by IP | 8081-8083 | API calls fail (circuit breaker fallback) |
| customers/vets/visits | MySQL | SSM `/petclinic/db/host` -> `SPRING_DATASOURCE_URL` | 3306 | data APIs fail |
| services | tracing-server | `docker` profile -> `http://tracing-server:9411` | 9411 | nothing (sampling set to 0 on VMs) |

Start order: config-server -> discovery-server -> everything else (`Restart=always` papers over it on VMs; sync waves + probes in Kubernetes).
