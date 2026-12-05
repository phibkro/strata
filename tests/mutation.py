"""Targeted source mutation checks. A surviving mutant fails CI."""
from pathlib import Path
import subprocess
import tempfile

source = Path("layouts/layout.lua").read_text()
mutations = [
    ("zero weight", "value <= 0", "value < 0"),
    ("repeat limit", "#weights + count > MAX_TRACKS", "#weights + count > MAX_TRACKS + 1"),
    ("rectangle validation", "cells[row][column] ~= area.name", "false"),
    ("arity check", "#grid.areas ~= target_count", "false"),
    ("weight scaling", "extent * cumulative / total", "extent * cumulative"),
    ("column width", "column_edges[right] - column_edges[named_area.column]", "column_edges[right] - origin" ),
]
# Use a syntactically valid behavioral mutant, not a runtime undefined-name error.
mutations[-1] = ("column width", mutations[-1][1], "column_edges[right] - column_edges[1]")
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "mutant.lua"
    for name, old, new in mutations:
        assert source.count(old) == 1, name
        path.write_text(source.replace(old, new, 1))
        subprocess.run(["luac", "-p", str(path)], check=True)
        result = subprocess.run(["lua", "layouts/layout_test.lua", str(path)], capture_output=True, timeout=20)
        if result.returncode == 0:
            result = subprocess.run(["lua", "tests/properties.lua", str(path)], capture_output=True, timeout=20)
        assert result.returncode != 0, f"surviving mutant: {name}"
        print("killed:", name)
print(f"targeted mutation score: {len(mutations)}/{len(mutations)}")
