# Phase 3: Containerize every service

**Goal:** one image per service, one Dockerfile for all.
```bash
scripts/build-and-push.sh --images
docker compose -f docker/compose.yaml up      # http://localhost:8080
scripts/build-and-push.sh --push              # to ECR
scripts/verify/phase-3.sh
```
**Files to show:** `docker/Dockerfile` (layers, non-root, `MaxRAMPercentage`, `config-server` target), `docker/Dockerfile.dockerignore`, `terraform/bootstrap/ecr.tf` (scan on push, keep-3 lifecycle).

**Checkpoint:** 8 local images tagged `lab`, 8 ECR repos with `lab` + git-sha tags, UI works locally.
