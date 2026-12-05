import json
import os
from pathlib import Path
import secrets
import shutil
import re
import subprocess
import sys


def rpc(name, *args):
    if name not in {"begin", "preview", "drop", "cancel", "resize_preview", "resize_commit"}:
        raise ValueError("unknown interaction operation")
    if any(not re.fullmatch(r"[A-Za-z0-9_-]+", a) for a in args):
        raise ValueError("unsafe interaction argument")
    token = secrets.token_hex(16)
    directory = Path(os.environ["XDG_RUNTIME_DIR"]) / ("strata-rpc-" + token)
    directory.mkdir(mode=0o700)
    try:
        call = "_G.strata_interaction_rpc(" + ",".join(
            json.dumps(a) for a in (token, name, *args)) + ")"
        subprocess.check_output(["hyprctl", "-r", "eval", call], text=True, timeout=3)
        response = (directory / "reply").read_text()
        status, _, body = response.partition("\n")
        if status != "ok":
            raise ValueError(body or "invalid compositor response")
        return body
    finally:
        shutil.rmtree(directory)


def cli_rpc(args):
    print(rpc(*args))

