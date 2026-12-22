#!/usr/bin/env bash
set -euo pipefail

unformatted=
for directory in app cmd internal; do
  if [[ -d $directory ]]; then
    files=$(gofmt -l "$directory")
    if [[ -n $files ]]; then
      unformatted+="$files"$'\n'
    fi
  fi
done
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
