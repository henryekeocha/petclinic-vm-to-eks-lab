# docker/: containerize every service (phase 3)

- `Dockerfile`: one multi-stage file for all 8 services. Layered jar extract, Temurin 17 JRE, non-root (uid 10001), `MaxRAMPercentage=70`. `--target config-server` adds the pinned config files at `/config` and switches to the `native` profile.
- `Dockerfile.dockerignore`: build context is the repo root, but only `app/artifacts/*.jar` and `legacy/config-repo/` are sent.
- `compose.yaml`: local smoke test with the in-memory DB.

Build (on a machine with Docker, JDK 17, Maven):
```bash
scripts/fetch-source.sh
scripts/build-and-push.sh --jars --images        # local images petclinic/<svc>:lab
docker compose -f docker/compose.yaml up         # http://localhost:8080
scripts/build-and-push.sh --push                 # tag + push to ECR (needs AWS login)
```

| Service | Port | Target |
|---|---|---|
| config-server | 8888 | config-server |
| discovery-server | 8761 | app |
| api-gateway | 8080 | app |
| customers-service | 8081 | app |
| visits-service | 8082 | app |
| vets-service | 8083 | app |
| genai-service | 8084 | app |
| admin-server | 9090 | app |

Image sizes: fill in after the first build (`docker images petclinic/*`).
