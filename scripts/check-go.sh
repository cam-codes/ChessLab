#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."
unformatted_files=
for directory in frontend/app backend; do
  if [[ -d $directory ]]; then
    files=$(gofmt -l "$directory")
    if [[ -n $files ]]; then
      unformatted_files+="$files"$'\n'
    fi
  fi
done
if [[ -n $unformatted_files ]]; then
  printf 'Run gofmt on these files\n%s\n' "$unformatted_files" >&2
  exit 1
fi
go mod tidy -diff
go vet ./...
mkdir -p backend
go test -race -shuffle=on -count=1 -coverprofile=backend/coverage.out ./...
minimum_coverage=95
go tool cover -func=backend/coverage.out |
  awk -v minimum="$minimum_coverage" '
    { print }
    /^total:/ { coverage = $NF + 0 }
    END {
      if (coverage < minimum) {
        printf "Go coverage must reach %s%%\n", minimum
        exit 1
      }
    }
  '
