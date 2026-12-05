#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
existing=$(git config --local --get core.hooksPath || true)
if [[ -n $existing && $existing != .githooks ]]; then
  printf 'Existing hooksPath: %s; integrate .githooks/pre-commit manually.\n' "$existing" >&2
  exit 1
fi
if [[ -z $existing && -e $(git rev-parse --git-path hooks/pre-commit) ]]; then
  echo "Existing pre-commit hook; integrate manually." >&2
  exit 1
fi
git config --local core.hooksPath .githooks
