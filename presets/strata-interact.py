#!/usr/bin/env python3
"""Modal graphical slot selector; compositor owns all geometry."""
import json
import os
from pathlib import Path
import secrets
import shutil
import re
import subprocess
import sys
import tkinter as tk


def rpc(name, *args):
    if name not in {"begin", "preview", "drop", "cancel"}:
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


class Selector:
    def __init__(self, root, session):
        self.root, self.session = root, session
        self.mode, self.slot, self.projected = "replace", None, None
        self.canvas = tk.Canvas(root, background="#20242b", highlightthickness=0)
        self.canvas.pack(fill="both", expand=True)
        self.status = tk.StringVar(value="Hover over a slot; click to select. Tab switches mode; Escape cancels.")
        tk.Label(root, textvariable=self.status, anchor="w").pack(fill="x")
        self.canvas.bind("<Configure>", lambda _: self.draw())
        self.canvas.bind("<Motion>", self.motion)
        self.canvas.bind("<Leave>", self.leave)
        self.canvas.bind("<Button-1>", self.select)
        root.bind("<Tab>", self.toggle)
        root.bind("<Escape>", lambda _: root.destroy())
        root.protocol("WM_DELETE_WINDOW", root.destroy)

    def transform(self):
        a = self.session["area"]
        scale = min(max(1, self.canvas.winfo_width()-24)/a["w"],
                    max(1, self.canvas.winfo_height()-24)/a["h"])
        return a, scale

    def rect(self, b):
        a, scale = self.transform()
        x, y = 12+(b["x"]-a["x"])*scale, 12+(b["y"]-a["y"])*scale
        return x, y, x+b["w"]*scale, y+b["h"]*scale

    def draw(self):
        c = self.canvas
        c.delete("all")
        windows = self.projected["windows"] if self.projected else self.session["windows"]
        for ident, b in windows.items():
            coords = self.rect(b)
            c.create_rectangle(*coords, fill="#415a77" if ident == self.session["window"] else "#343c48",
                               outline="#a0aec0", width=2)
            c.create_text(coords[0]+6, coords[1]+6, text=ident, anchor="nw", fill="white")
        for name, b in self.session["slots"].items():
            coords = self.rect(b)
            c.create_rectangle(*coords, outline="#7dd3fc" if name == self.slot else "#90b6a0",
                               width=3 if name == self.slot else 1, dash=(5, 3))
            c.create_text(coords[0]+6, coords[3]-6, text=name, anchor="sw", fill="white")

    def update_preview(self):
        self.projected = None
        if self.slot:
            try:
                self.projected = json.loads(rpc("preview", self.session["token"], self.slot, self.mode))
                self.status.set(f"{self.mode}: {self.slot} | click to select, Tab to switch")
            except (ValueError, OSError, subprocess.SubprocessError) as exc:
                self.status.set(f"Preview unavailable: {exc}")
        self.draw()

    def motion(self, event):
        target = None
        for name, box in self.session["slots"].items():
            x0, y0, x1, y1 = self.rect(box)
            if x0 <= event.x < x1 and y0 <= event.y < y1:
                target = name
                break
        if target != self.slot:
            self.slot = target
            self.update_preview()

    def leave(self, _):
        self.slot, self.projected = None, None
        self.draw()

    def toggle(self, _):
        self.mode = "share" if self.mode == "replace" else "replace"
        self.update_preview()
        return "break"

    def select(self, _):
        if self.projected:
            try:
                rpc("drop", self.session["token"])
            except (ValueError, OSError, subprocess.SubprocessError) as exc:
                self.status.set(f"Drop rejected: {exc}")
                self.projected = None
                self.draw()
                return
            self.root.destroy()


def main():
    session = json.loads(rpc("begin"))
    try:
        root = tk.Tk(className="StrataInteract")
        root.title("Strata slot preview")
        root.overrideredirect(True)
        root.attributes("-topmost", True)
        root.after(100, root.focus_force)
        root.geometry("800x480")
        Selector(root, session)
        root.mainloop()
    finally:
        rpc("cancel", session["token"])


if __name__ == "__main__":
    try:
        if len(sys.argv)>1 and sys.argv[1]=="rpc":
            cli_rpc(sys.argv[2:])
        else:
            main()
    except (ValueError, OSError, subprocess.SubprocessError, tk.TclError) as exc:
        sys.exit(f"strata-interact: {exc}")
