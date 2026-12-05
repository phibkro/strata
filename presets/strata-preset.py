#!/usr/bin/env python3
"""Named, portable layout templates and workspace metadata."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

DEFAULTS = {
    "balanced": {"expression": "1 1", "label": "Balanced"},
    "focus": {"expression": "1 2 1", "label": "Center focus"},
    "wide": {"expression": "2 1", "label": "Wide left"},
    "reading": {"expression": "a b; a c", "label": "Reading and reference"},
}
NAME = re.compile(r"[A-Za-z0-9_-]{1,64}")
WORKSPACE = re.compile(r"(?:primary:[1-9]|secondary:[A-Za-z0-9_-]{1,64})")


def path():
    return Path(os.environ.get("STRATA_STATE_DIR",
        Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "strata")) / "presets.json"


def checked(value, pattern):
    if not pattern.fullmatch(value):
        raise ValueError("invalid identifier: " + value)
    return value


def read(p):
    if not p.exists():
        return {"version": 1, "presets": {}, "workspaces": {}}
    data = json.loads(p.read_text())
    if data.get("version") != 1:
        raise ValueError("unsupported preset state version")
    return data


def write(p, data):
    with tempfile.NamedTemporaryFile(mode="w", dir=p.parent, delete=False) as f:
        name = f.name
        try:
            json.dump(data, f, indent=2, ensure_ascii=False)
            f.write("\n")
            f.flush()
            os.fsync(f.fileno())
            os.replace(name, p)
        finally:
            if os.path.exists(name):
                os.unlink(name)


def run(*args):
    return subprocess.check_output(args, text=True).strip()


def active():
    monitors = json.loads(run("hyprctl", "monitors", "-j"))
    m = next(m for m in monitors if m["focused"])
    special = m["specialWorkspace"]["name"]
    return checked("secondary:" + special.removeprefix("special:") if special else
                   "primary:" + m["activeWorkspace"]["name"], WORKSPACE)


def engine_root():
    return os.environ.get("STRATA_ENGINE_ROOT",
                          str(Path(__file__).resolve().parent.parent / "engine"))


def normalize_spec(source):
    root = engine_root()
    output = subprocess.check_output(
        ["lua", str(Path(root) / "validate.lua"), root],
        input=source, text=True)
    return json.loads(output)


def validate(preset):
    if "spec" in preset:
        normalize_spec(json.dumps(preset["spec"], allow_nan=False))
        return
    validator = os.environ.get("STRATA_LAYOUT_VALIDATOR", str(Path(__file__).with_name("validate.lua")))
    layout = os.environ.get("STRATA_LAYOUT_CORE", str(Path(__file__).parent.parent / "layouts/layout.lua"))
    subprocess.run(["lua", validator, layout, preset["expression"],
                    preset.get("columns", ""), preset.get("rows", "")], check=True)


def apply(preset):
    validate(preset)
    if "spec" in preset:
        key = active()
        payload = json.dumps(preset["spec"], separators=(",", ":"), allow_nan=False).encode().hex()
        call = '_G.strata_apply_spec_hex("' + key + '","' + payload + '")'
        output = run("hyprctl", "-r", "eval", call)
        if output != "ok":
            raise ValueError(output)
        return
    args = ["hypr-layout"]
    for field in ("columns", "rows"):
        if preset.get(field):
            args += ["--" + field, preset[field]]
    subprocess.run(args + ["--", preset["expression"]], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("list")
    sub.add_parser("workspaces")
    save = sub.add_parser("save")
    save.add_argument("name")
    save.add_argument("expression")
    save.add_argument("--label")
    save.add_argument("--columns")
    save.add_argument("--rows")
    save.add_argument("--replace", action="store_true")
    save_spec = sub.add_parser("save-spec")
    save_spec.add_argument("name")
    save_spec.add_argument("file", type=Path)
    save_spec.add_argument("--label")
    save_spec.add_argument("--replace", action="store_true")
    export = sub.add_parser("export-spec")
    export.add_argument("name")
    assign = sub.add_parser("assign")
    assign.add_argument("workspace")
    assign.add_argument("name")
    label = sub.add_parser("label")
    label.add_argument("workspace")
    label.add_argument("label")
    forget = sub.add_parser("unassign")
    forget.add_argument("workspace")
    use = sub.add_parser("apply")
    use.add_argument("name", nargs="?")
    sub.add_parser("menu")
    a = parser.parse_args()
    p = path()
    p.parent.mkdir(parents=True, exist_ok=True)
    with (p.parent / ".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        data = read(p)
        defaults_path = os.environ.get("STRATA_PRESET_DEFAULTS")
        defaults = json.loads(Path(defaults_path).read_text()) if defaults_path else DEFAULTS
        presets = defaults | data["presets"]
        if a.command == "list":
            print(json.dumps(presets, indent=2, ensure_ascii=False))
        elif a.command == "workspaces":
            print(json.dumps(data["workspaces"], indent=2, ensure_ascii=False))
        elif a.command == "export-spec":
            checked(a.name, NAME)
            preset = presets.get(a.name, {})
            if "spec" not in preset:
                raise ValueError("not a semantic template")
            print(json.dumps(preset["spec"], indent=2, allow_nan=False))
        elif a.command == "save-spec":
            checked(a.name, NAME)
            if a.name in presets and not a.replace:
                raise ValueError("preset already exists; use --replace")
            if a.file.stat().st_size > 65536:
                raise ValueError("specification too large")
            spec = normalize_spec(a.file.read_text())
            data["presets"][a.name] = {"spec": spec, "label": a.label or a.name}
            write(p, data)
        elif a.command == "save":
            checked(a.name, NAME)
            if a.name in presets and not a.replace:
                raise ValueError("preset already exists; use --replace")
            preset = {"expression": a.expression, "label": a.label or a.name}
            for field in ("columns", "rows"):
                if getattr(a, field):
                    preset[field] = getattr(a, field)
            validate(preset)
            data["presets"][a.name] = preset
            write(p, data)
        elif a.command in ("assign", "label", "unassign"):
            key = active() if a.workspace == "current" else checked(a.workspace, WORKSPACE)
            entry = data["workspaces"].setdefault(key, {})
            if a.command == "assign":
                checked(a.name, NAME)
                if a.name not in presets:
                    raise ValueError("unknown preset")
                entry["preset"] = a.name
            elif a.command == "label":
                if not a.label.strip() or len(a.label) > 128:
                    raise ValueError("label must contain 1–128 characters")
                entry["label"] = a.label
            else:
                entry.pop("preset", None)
            write(p, data)
        else:
            if a.command == "menu":
                keys = sorted(presets)
                choices = ["@assigned — Apply workspace preset"] + [
                    k + " — " + presets[k].get("label", k) for k in keys]
                result = subprocess.run(["fuzzel", "--dmenu", "--only-match", "--index"],
                                        input="\n".join(choices)+"\n", text=True, capture_output=True)
                if result.returncode == 1:
                    return
                result.check_returncode()
                index = int(result.stdout.strip())
                if not 0 <= index < len(choices):
                    raise ValueError("invalid menu selection")
                name = keys[index-1] if index else None
            else:
                name = a.name
            if name is None:
                name = data["workspaces"].get(active(), {}).get("preset")
            if not name or name not in presets:
                raise ValueError("no matching preset; assign one first")
            apply(presets[name])


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, StopIteration, OSError, subprocess.CalledProcessError) as exc:
        raise SystemExit("strata-preset: " + str(exc)) from exc
