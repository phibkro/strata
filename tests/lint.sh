#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
shellcheck --severity=error layers/current-layer layers/layer-toggle layers/layer-cycle layers/layer-autohide layouts/*.sh tests/*.sh
ruff check --no-cache --select E9,F63,F7,F82 presets tests
statix check .
deadnix --fail .
actionlint .github/workflows/*.yml
