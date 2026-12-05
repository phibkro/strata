import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


class Presets(unittest.TestCase):
    def test_semantic_roundtrip(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = os.environ | {"STRATA_STATE_DIR": tmp}
            spec = {"version": 1, "root": {"kind": "row", "children": [
                {"kind": "slot", "id": "focus", "size": "50%"},
                {"kind": "auto", "size": "1fr"}]}}
            source = Path(tmp) / "layout.json"
            source.write_text(json.dumps(spec))
            def call(*args, ok=True):
                p = subprocess.run([sys.executable, "presets/strata-preset.py", *args],
                                   env=env, capture_output=True, text=True)
                self.assertEqual(p.returncode == 0, ok, p.stderr)
                return p.stdout
            call("save-spec", "semantic", str(source))
            call("assign", "primary:1", "semantic")
            call("assign", "secondary:notes", "semantic")
            exported = json.loads(call("export-spec", "semantic"))
            self.assertEqual(exported["root"]["children"][0]["axis"], "column")
            self.assertEqual(json.loads(call("list"))["semantic"]["spec"], exported)
            self.assertEqual(json.loads(call("workspaces"))["secondary:notes"]["preset"], "semantic")
            source.write_text('{"version":2,"root":{}}')
            call("save-spec", "semantic", str(source), "--replace", ok=False)
            self.assertEqual(json.loads(call("export-spec", "semantic")), exported)

    def test_roundtrip(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = os.environ | {"STRATA_STATE_DIR": tmp}
            script = Path("presets/strata-preset.py")
            def call(*args, ok=True):
                p = subprocess.run([sys.executable, str(script), *args],
                                   env=env, capture_output=True, text=True)
                self.assertEqual(p.returncode == 0, ok, p.stderr)
                return p.stdout
            call("save", "research", "1 3 1", "--label", "Research")
            call("save", "research", "1 1", ok=False)
            call("save", "invalid", "a a; a b", ok=False)
            call("save", "../escape", "1 1", ok=False)
            call("assign", "primary:2", "research")
            call("assign", "secondary:notes", "research")
            call("label", "primary:2", "Study")
            data = json.loads(call("workspaces"))
            self.assertEqual(data["primary:2"], {"preset": "research", "label": "Study"})
            self.assertEqual(data["secondary:notes"]["preset"], "research")
            call("unassign", "primary:2")
            self.assertEqual(json.loads(call("workspaces"))["primary:2"], {"label": "Study"})
            self.assertEqual(json.loads(call("list"))["research"]["expression"], "1 3 1")


if __name__ == "__main__":
    unittest.main()
