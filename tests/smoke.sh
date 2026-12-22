#!/usr/bin/env bash
set -euo pipefail

port=${PORT:-3100}
base_url="http://127.0.0.1:$port"
next start --hostname 127.0.0.1 --port "$port" &
server_pid=$!
trap 'kill "$server_pid" 2>/dev/null || true' EXIT

# The first request may arrive before Next.js has opened its port.
if ! curl -fs --retry-connrefused --retry 10 --retry-delay 1 --max-time 15 "$base_url/" |
  grep -F '<title>ChessLab</title>' >/dev/null; then
  echo "Expected the ChessLab homepage at $base_url/" >&2
  exit 1
fi

# Check the generated Next.js wrapper as well as the Go handler.
curl -fsS --max-time 15 "$base_url/api/health" | jq -e '.status == "ok"' >/dev/null
kill -0 "$server_pid"
echo "Homepage and Go health check passed."
