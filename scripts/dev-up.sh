#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."

GIT_COMMIT=$(git rev-parse HEAD)
GIT_TAG=$(git describe --tags --exact-match HEAD 2>/dev/null || true)
LATEST_TAG=$(git describe --tags --abbrev=0 HEAD 2>/dev/null || true)

echo "🚀 Starting local development at $GIT_COMMIT (tag: ${GIT_TAG:-none}, latest: ${LATEST_TAG:-none})"

compose=(docker compose -p "${COMPOSE_PROJECT_NAME:-chesslab-dev}" -f infra/compose.dev.yaml -f infra/compose.local.yaml)
"${compose[@]}" build \
  --build-arg "GIT_COMMIT=$GIT_COMMIT" \
  --build-arg "GIT_TAG=$GIT_TAG" \
  --build-arg "LATEST_TAG=$LATEST_TAG" frontend
"${compose[@]}" up -d --wait
