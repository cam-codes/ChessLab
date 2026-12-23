#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-chesslab-ci}"
export CHESSLAB_IMAGE="${CHESSLAB_IMAGE:-chesslab-frontend:local}"
export CHESSLAB_PORT="${CHESSLAB_PORT:-3310}"

docker compose -f infra/compose.yaml up -d --pull never --wait --wait-timeout 90 web
