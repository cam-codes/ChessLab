#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."
# Isolate the test from any running development or deployment project.
export CHESSLAB_IMAGE=chesslab:tested
export CHESSLAB_PORT="${CHESSLAB_TEST_PORT:-3310}"
export COMPOSE_PROJECT_NAME="chesslab-test-$$"
compose_command=(docker compose -f infra/compose.yaml)
if [[ ${CHESSLAB_USE_BUILT_IMAGE:-0} == 1 ]]; then
  docker image inspect "$CHESSLAB_IMAGE" >/dev/null
else
  docker build --check -f infra/Dockerfile .
  docker build -f infra/Dockerfile --label "org.opencontainers.image.revision=$(git rev-parse HEAD)" \
    --label org.opencontainers.image.source=https://github.com/cam-codes/ChessLab \
    --tag "$CHESSLAB_IMAGE" .
fi

cleanup() {
  local exit_code=$?
  if [[ $exit_code != 0 ]]; then
    "${compose_command[@]}" logs web
  fi
  "${compose_command[@]}" down
}
trap cleanup EXIT
bash scripts/ci-up.sh
PLAYWRIGHT_BASE_URL="http://127.0.0.1:$CHESSLAB_PORT" npm --prefix frontend run test:e2e
