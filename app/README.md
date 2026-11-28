# app/: upstream source pin

We do not copy the PetClinic source into this repo. `scripts/fetch-source.sh` clones
https://github.com/spring-petclinic/spring-petclinic-microservices into `app/src/` (git-ignored)
at the commit pinned in `versions.env` (`UPSTREAM_COMMIT`), and `scripts/build-and-push.sh --jars`
copies the built jars to `app/artifacts/<service>.jar` (git-ignored). No patches are needed.

Pinned: `main` @ `81152fa10d1c2ba4ec5fdf2ede021a284b200726` (2026-11-28): Spring Boot 4.1.2, Spring Cloud 2025.1.4, Java 17. License: Apache-2.0 (see NOTICE.md).
