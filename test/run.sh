#!/usr/bin/env bash
set -eo pipefail

ROOT="$(git rev-parse --show-toplevel)"
BATS_IMAGE="${BATS_IMAGE:-"gh-my-bats:latest"}"

if docker image inspect "$BATS_IMAGE" >/dev/null 2>&1; then
  echo ">> Re-use $BATS_IMAGE"
else
  docker build -t "$BATS_IMAGE" -f "$ROOT/test/Dockerfile" "$ROOT/test"
fi

docker_args=(--rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$ROOT:/code" -w /code)
if [[ -t 1 ]]; then
  docker_args+=(-t)
fi

if [[ $# -eq 0 ]]; then
  set -- test
fi

docker run "${docker_args[@]}" "$BATS_IMAGE" "$@"
