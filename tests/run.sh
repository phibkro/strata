#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for file in core/*.lua layouts/*.lua tests/*.lua; do luac -p "$file"; done
for file in layers/current-layer layers/layer-* layouts/*.sh tests/*.sh; do
  [[ $file == *.md ]] || bash -n "$file"
done
lua layouts/layout_test.lua layouts/layout.lua
lua layouts/rice_test.lua layouts/layout.lua layouts/rice.lua
lua tests/core.lua core/workspaces.lua
for name in hypr-layout hypr-layout-menu tile-ratio; do
  bash "layouts/${name}_test.sh" "layouts/$name.sh"
done
lua tests/properties.lua layouts/layout.lua
lua tests/fuzz.lua layouts/layout.lua
python3 tests/mutation.py

python3 tests/presets_test.py

for file in engine/*.lua presets/*.lua; do luac -p "$file"; done
lua tests/engine.lua

lua tests/model.lua

lua tests/lifecycle.lua

lua tests/bounds.lua

lua tests/interaction.lua

lua tests/divider.lua
