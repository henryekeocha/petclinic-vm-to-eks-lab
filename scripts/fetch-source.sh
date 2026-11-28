#!/usr/bin/env bash
# Downloads the upstream PetClinic source at the pinned commit into app/src (git-ignored).
source "$(dirname "$0")/lib.sh"
need git
if [[ ! -d "$ROOT/app/src/.git" ]]; then
  git clone "$UPSTREAM_REPO" "$ROOT/app/src"
fi
git -C "$ROOT/app/src" fetch --quiet origin
git -C "$ROOT/app/src" checkout --quiet "$UPSTREAM_COMMIT"   # same code every time
ok "app/src at $(git -C "$ROOT/app/src" rev-parse --short HEAD)"
