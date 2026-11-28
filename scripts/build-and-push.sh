#!/usr/bin/env bash
# Phase 3: build jars, build images, push images to ECR.
#   build-and-push.sh --jars      mvn package -> app/artifacts/<svc>.jar
#   build-and-push.sh --images    docker build -> petclinic/<svc>:lab (+ :<git sha>)
#   build-and-push.sh --push      tag + push to ECR (needs AWS login + terraform/bootstrap)
source "$(dirname "$0")/lib.sh"

SERVICES="config-server discovery-server api-gateway admin-server customers-service visits-service vets-service genai-service"
port_of() {  # must match helm/values/*.yaml (plain function: works with macOS bash 3.2)
  case "$1" in
    config-server) echo 8888 ;; discovery-server) echo 8761 ;; api-gateway) echo 8080 ;;
    admin-server) echo 9090 ;; customers-service) echo 8081 ;; visits-service) echo 8082 ;;
    vets-service) echo 8083 ;; genai-service) echo 8084 ;;
  esac
}
TAG="${IMAGE_TAG:-lab}"
SHA=$(git -C "$ROOT/app/src" rev-parse --short HEAD 2>/dev/null || echo dev)

build_jars() {
  need java
  [[ -d "$ROOT/app/src" ]] || "$ROOT/scripts/fetch-source.sh"
  say "Maven build (tests skipped; upstream runs them in its own CI)"
  (cd "$ROOT/app/src" && ./mvnw -q -DskipTests package)
  mkdir -p "$ROOT/app/artifacts"
  for svc in $SERVICES; do
    for jar in "$ROOT"/app/src/spring-petclinic-"$svc"/target/spring-petclinic-"$svc"-*.jar; do
      [[ "$jar" == *-plain.jar ]] && continue
      cp "$jar" "$ROOT/app/artifacts/$svc.jar" && ok "$svc.jar"
    done
  done
}

build_images() {
  need docker
  for svc in $SERVICES; do
    target=app; [[ "$svc" == config-server ]] && target=config-server
    say "docker build $svc (target $target)"
    docker build -f "$ROOT/docker/Dockerfile" --platform linux/amd64 \
      --build-arg SERVICE="$svc" --build-arg PORT="$(port_of "$svc")" --target "$target" \
      -t "petclinic/$svc:$TAG" -t "petclinic/$svc:$SHA" "$ROOT"
  done
  docker images 'petclinic/*'
}

push_images() {
  need docker aws
  registry="${ECR_REGISTRY:-$(terraform -chdir="$BOOT_DIR" output -raw ecr_registry)}" || die "apply terraform/bootstrap first (or set ECR_REGISTRY, as CI does)"
  aws ecr get-login-password | docker login --username AWS --password-stdin "$registry"
  for svc in $SERVICES; do
    for t in "$TAG" "$SHA"; do
      docker tag "petclinic/$svc:$TAG" "$registry/petclinic/$svc:$t"
      docker push --quiet "$registry/petclinic/$svc:$t"
    done
    ok "pushed $svc ($TAG, $SHA)"
  done
}

[[ $# -gt 0 ]] || die "usage: $0 [--jars] [--images] [--push]"
for arg in "$@"; do
  case "$arg" in
    --jars) build_jars ;;
    --images) build_images ;;
    --push) push_images ;;
    *) die "unknown option $arg" ;;
  esac
done
