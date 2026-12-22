#!/usr/bin/env bash
set -euo pipefail

# Isolate the test from any running development or deployment project.
export CHESSLAB_IMAGE=chesslab:tested CHESSLAB_PORT=${CHESSLAB_TEST_PORT:-3310}
compose=(docker compose -p "chesslab-test-$$" -f infra/compose.yaml)
docker build --check .
docker build --label "org.opencontainers.image.revision=$(git rev-parse HEAD)" \
  --label org.opencontainers.image.source=https://github.com/cam-codes/ChessLab \
  --tag "$CHESSLAB_IMAGE" .

cleanup() {
  if [[ $? != 0 ]]; then "${compose[@]}" logs web; fi
  "${compose[@]}" down
}
trap cleanup EXIT
"${compose[@]}" up -d --pull never --wait --wait-timeout 90
PLAYWRIGHT_BASE_URL="http://127.0.0.1:$CHESSLAB_PORT" npm run test:e2e
