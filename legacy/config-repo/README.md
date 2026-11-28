# legacy/config-repo

Pinned copy of https://github.com/spring-petclinic/spring-petclinic-microservices-config
at commit `323993ce2519c6d02df63e08bf4458d123d3b611` (fetched 2026-11-28). Apache-2.0, see `LICENSE` here.

Config Server runs with the `native` profile and `GIT_REPO` pointing at this folder:
- on the legacy VM: copied to `/etc/petclinic/config-repo` (`legacy/bin/setup-app-platform.sh`)
- in Kubernetes: baked into the config-server image at `/config` (`docker/Dockerfile`, target `config-server`)

So both worlds read identical settings and nothing depends on GitHub at runtime.
Do not edit the YAML here; override with environment variables instead (the config sets
`spring.cloud.config.allow-override: true` and `override-none: true`, so local env wins).
