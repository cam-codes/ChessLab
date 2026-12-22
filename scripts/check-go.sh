#!/usr/bin/env bash
set -euo pipefail

unformatted=$(gofmt -l app cmd internal)
if [[ -n $unformatted ]]; then
  printf 'Run gofmt on these files\n%s\n' "$unformatted" >&2
  exit 1
fi
go mod tidy -diff
go vet ./...
go test -race -shuffle=on -count=1 -coverprofile=coverage.out ./...
go tool cover -func=coverage.out |
  awk '{ print }
       /^total:/ { covered = $NF + 0 }
       END { if (covered < 80) { print "Go coverage must reach 80%"; exit 1 } }'
