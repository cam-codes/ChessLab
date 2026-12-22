#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for target in staging production; do
  mkdir "$tmp/$target"
  cp infra/{compose.yaml,deploy.sh} "$tmp/$target/"
done

# Model Compose replacing a service before its health check can fail.
cat > "$tmp/docker" <<'STUB'
#!/usr/bin/env bash
set -eu
[[ $* == "compose -p chesslab-${PWD##*/} -f compose.yaml "* ]] || exit 1
[[ $CHESSLAB_PORT == "$EXPECTED_PORT" ]] || exit 1
case "$*" in
  *" up "*" --wait "*)
    echo "$CHESSLAB_IMAGE" > running
    [[ $CHESSLAB_IMAGE != "${FAIL_UP:-}" ]] ;;
  *" stop web") echo stopped > running ;;
  *) exit 1 ;;
esac
STUB
cat > "$tmp/curl" <<'STUB'
#!/usr/bin/env bash
set -eu
case "${!#}" in
  "http://127.0.0.1:$EXPECTED_PORT/api/health")
    if [[ $(<running) == "${FAIL_API:-}" ]]; then
      echo '{"status":"error"}'
    else
      echo '{"status":"ok"}'
    fi ;;
  "http://127.0.0.1:$EXPECTED_PORT/")
    [[ $(<running) != "${FAIL_HOME:-}" ]] || exit 22
    echo '<title>ChessLab</title>' ;;
  *) exit 1 ;;
esac
STUB
cat > "$tmp/flock" <<'STUB'
#!/usr/bin/env bash
[[ $* == '-n 9' && -z ${LOCKED:-} ]]
STUB
chmod +x "$tmp"/{docker,curl,flock}
export PATH="$tmp:$PATH" EXPECTED_PORT=3101

reject() {
  if "$@" > "$tmp/log" 2>&1; then
    echo "Unexpected success: $*" >&2
    exit 1
  fi
}

cd "$tmp/staging"
repo=ghcr.io/cam-codes/chesslab
a="$repo@sha256:$(printf '%064d' 1)"
b="$repo@sha256:$(printf '%064d' 2)"
deploy() { bash deploy.sh staging "$1"; }

reject deploy rollback
reject deploy "$repo:latest"
reject deploy "${a/chesslab/other}"
reject bash deploy.sh production "$a"
LOCKED=1 reject deploy "$a"
[[ ! -e running && ! -e .releases ]] || exit 1

FAIL_UP=$a reject deploy "$a"
[[ $(<running) == stopped && ! -e .releases ]] || exit 1
deploy "$a"
reject deploy rollback
FAIL_API=$b reject deploy "$b"
[[ $(<running) == "$a" && $(<.releases) == "$a" ]] || exit 1
FAIL_API=$b FAIL_HOME=$a reject deploy "$b"
grep -F 'Recovery failed' "$tmp/log" >/dev/null
[[ $(<.releases) == "$a" ]] || exit 1

deploy "$b"
deploy "$b"
FAIL_HOME=$a reject deploy rollback
[[ $(<running) == "$b" && $(<.releases) == "$b $a" ]] || exit 1
deploy rollback
[[ $(<running) == "$a" && $(<.releases) == "$a $b" ]] || exit 1

echo "$a invalid" > .releases
reject deploy rollback
EXPECTED_PORT=3100 bash "$tmp/production/deploy.sh" production "$b"
[[ $(<"$tmp/production/running") == "$b" && $(<running) == "$a" ]] || exit 1
echo "Deployment and recovery checks passed."
