#!/usr/bin/env bash
# Checkpoint 3: 8 images built locally and pushed to ECR.
source "$(dirname "$0")/../lib.sh"
need docker aws
n=$(docker images 'petclinic/*' --format '{{.Repository}}:{{.Tag}}' | grep -c ':lab$' || true)
[[ $n -ge 8 ]] && ok "$n local images tagged :lab" || die "only $n local images"
for r in $(aws ecr describe-repositories --query 'repositories[?starts_with(repositoryName, `petclinic/`)].repositoryName' --output text); do
  tags=$(aws ecr describe-images --repository-name "$r" --query 'imageDetails[].imageTags[]' --output text)
  echo "  $r: $tags"
done
