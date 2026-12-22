#!/usr/bin/env bash
set -euo pipefail
umask 077

fail() { echo "$*" >&2; exit 1; }
valid_image() { [[ $1 =~ ^ghcr\.io/cam-codes/chesslab@sha256:[0-9a-f]{64}$ ]]; }

[[ $# == 2 ]] || fail "Usage: deploy.sh staging|production IMAGE_DIGEST|rollback"
environment=$1
image=$2
case "$environment" in
  staging) export CHESSLAB_PORT=3101 ;;
  production) export CHESSLAB_PORT=3100 ;;
  *) fail "Invalid environment" ;;
esac
cd -- "$(dirname -- "$0")"
[[ ${PWD##*/} == "$environment" ]] || fail "Wrong deployment directory for $environment"
exec 9>.deploy.lock
flock -n 9 || fail "Cannot lock $environment for deployment"

# One record stores both digests so a reader never sees a partial update.
current=
previous=
if [[ -e .releases ]]; then
  read -r current previous < .releases || fail "Cannot read release history"
  valid_image "$current" || fail "Invalid current image"
  [[ -z $previous ]] || valid_image "$previous" || fail "Invalid previous image"
fi
if [[ $image == rollback ]]; then
  [[ -n $previous ]] || fail "No previous healthy release"
  image=$previous
fi
valid_image "$image" || fail "Expected a ChessLab image pinned by SHA-256 digest"
if [[ $image != "$current" ]]; then
  previous=$current
fi

compose=(docker compose -p "chesslab-$environment" -f compose.yaml)
base="http://127.0.0.1:$CHESSLAB_PORT"
activate() {
  CHESSLAB_IMAGE=$1 "${compose[@]}" up -d --pull missing --wait --wait-timeout 90 web &&
    curl -fsS --max-time 10 "$base/api/health" | jq -e '.status == "ok"' >/dev/null &&
    curl -fsS --max-time 10 "$base/" | grep -F '<title>ChessLab</title>' >/dev/null
}

recover() {
  [[ -e .releases.pending ]] || return 0
  if [[ -n $current ]]; then
    echo "Deployment failed. Restoring $current" >&2
    activate "$current" || fail "Recovery failed. Check $environment immediately."
  else
    echo "Initial deployment failed. Stopping the unhealthy service." >&2
    CHESSLAB_IMAGE=$image "${compose[@]}" stop web
  fi
}

printf '%s\n' "$image${previous:+ $previous}" > .releases.pending
trap recover EXIT
trap 'exit 1' HUP INT TERM
activate "$image"
mv .releases.pending .releases
echo "$environment is healthy on $image"
