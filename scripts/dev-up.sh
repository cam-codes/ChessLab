#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-chesslab-dev}"

docker compose -f infra/compose.dev.yaml -f infra/compose.local.yaml \
  up -d --build --wait
