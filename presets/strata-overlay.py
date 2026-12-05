#!/usr/bin/env python3
"""Wayland layer-shell slot selector. No normal tiled window is created."""
import json
import sys
import subprocess
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gtk, Gdk, GtkLayerShell, GLib
from strata_rpc import rpc, cli_rpc


class Overlay:
    def __init__(self, session):
        self.session = session
        self.mode, self.slot, self.projected = "replace", None, None
        self.message = "Choose a slot · Tab: mode · Esc: cancel"
        self.pressed = False
        self.window = Gtk.Window()
        self.window.set_app_paintable(True)
        screen = self.window.get_screen()
        visual = screen.get_rgba_visual()
        if visual:
            self.window.set_visual(visual)
        GtkLayerShell.init_for_window(self.window)
        GtkLayerShell.set_namespace(self.window, "strata-preview")
        GtkLayerShell.set_layer(self.window, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_keyboard_mode(self.window, GtkLayerShell.KeyboardMode.EXCLUSIVE)
        GtkLayerShell.set_exclusive_zone(self.window, -1)
        display = Gdk.Display.get_default()
        a = session["area"]
        monitors = [display.get_monitor(i) for i in range(display.get_n_monitors())]
        matching = []
        for monitor in monitors:
            g = monitor.get_geometry()
            if g.x <= a["x"] < g.x+g.width and g.y <= a["y"] < g.y+g.height:
                matching.append(monitor)
        if len(matching) != 1:
            raise ValueError("cannot identify workspace output")
        monitor = matching[0]
        self.origin = monitor.get_geometry()
        GtkLayerShell.set_monitor(self.window, monitor)
        for edge in (GtkLayerShell.Edge.TOP, GtkLayerShell.Edge.BOTTOM,
                     GtkLayerShell.Edge.LEFT, GtkLayerShell.Edge.RIGHT):
            GtkLayerShell.set_anchor(self.window, edge, True)
        self.canvas = Gtk.DrawingArea()
        self.canvas.add_events(Gdk.EventMask.POINTER_MOTION_MASK | Gdk.EventMask.LEAVE_NOTIFY_MASK | Gdk.EventMask.ENTER_NOTIFY_MASK |
                               Gdk.EventMask.BUTTON_PRESS_MASK | Gdk.EventMask.BUTTON_RELEASE_MASK)
        self.canvas.connect("draw", self.draw)
        self.canvas.connect("motion-notify-event", self.motion)
        self.canvas.connect("enter-notify-event", self.motion)
        self.canvas.connect("leave-notify-event", self.leave)
        self.canvas.connect("button-press-event", self.press)
        self.canvas.connect("button-release-event", self.release)
        self.window.connect("key-press-event", self.key)
        self.window.connect("destroy", lambda *_: Gtk.main_quit())
        self.window.add(self.canvas)

    def rect(self, b):
        return b["x"]-self.origin.x, b["y"]-self.origin.y, b["w"], b["h"]

    def draw(self, widget, cr):
        cr.set_source_rgba(0.04, 0.06, 0.09, 0.32)
        cr.paint()
        windows = self.projected["windows"] if self.projected else self.session["windows"]
        for ident, b in windows.items():
            cr.rectangle(*self.rect(b))
            cr.set_source_rgba(0.25, 0.65, 0.95, 0.27 if ident == self.session["window"] else 0.09)
            cr.fill_preserve()
            cr.set_source_rgba(0.65, 0.85, 1, 0.9)
            cr.set_line_width(2)
            cr.stroke()
        for name, b in self.session["slots"].items():
            x,y,w,h = self.rect(b)
            cr.rectangle(x+2,y+2,max(0,w-4),max(0,h-4))
            cr.set_source_rgba(0.3, 1, 0.75, 1)
            cr.set_dash([7,4])
            cr.set_line_width(4 if name == self.slot else 2)
            cr.stroke()
            cr.set_dash([])
            cr.move_to(x+12,y+28)
            cr.set_font_size(17)
            cr.show_text(name)
        cr.set_source_rgba(0.02,0.03,0.04,0.93)
        cr.rectangle(12,12, min(720,widget.get_allocated_width()-24),44)
        cr.fill()
        cr.set_source_rgb(1,1,1)
        cr.move_to(24,40)
        cr.set_font_size(15)
        cr.show_text(self.mode.upper()+" | "+self.message[:85])
        return False

    def update(self):
        self.projected = None
        if self.slot:
            try:
                self.projected = json.loads(rpc("preview",self.session["token"],self.slot,self.mode))
                self.message = self.slot+" · release left button to commit"
            except (ValueError,OSError,subprocess.SubprocessError) as exc:
                self.message = str(exc)
        self.canvas.queue_draw()

    def target(self,x,y):
        for name,b in self.session["slots"].items():
            bx,by,w,h=self.rect(b)
            if bx<=x<bx+w and by<=y<by+h:
                return name
        return None

    def motion(self, _, event):
        slot=self.target(event.x,event.y)
        if slot!=self.slot:
            self.slot=slot
            self.update()
        return True

    def leave(self,*_):
        self.slot,self.projected=None,None
        self.pressed=False
        self.canvas.queue_draw()
        return False

    def press(self,_,event):
        if event.button==1:
            self.pressed=True
            return True
        return False

    def release(self,_,event):
        if event.button!=1 or not self.pressed:
            return False
        self.pressed=False
        slot=self.target(event.x,event.y)
        if slot!=self.slot:
            self.slot=slot
            self.update()
        if self.projected:
            try:
                rpc("drop",self.session["token"])
                self.window.destroy()
            except (ValueError,OSError,subprocess.SubprocessError) as exc:
                self.projected=None
                self.message=str(exc)
                self.canvas.queue_draw()
        return True

    def key(self,_,event):
        if event.keyval==Gdk.KEY_Escape:
            self.window.destroy()
        elif event.keyval==Gdk.KEY_Tab:
            self.mode="share" if self.mode=="replace" else "replace"
            self.update()
        else:
            return False
        return True


def main():
    if "--check-imports" in sys.argv:
        print("GTK and layer-shell introspection available")
        return
    if len(sys.argv)>1 and sys.argv[1]=="rpc":
        cli_rpc(sys.argv[2:])
        return
    if not GtkLayerShell.is_supported():
        raise ValueError("Wayland layer-shell unavailable")
    session=json.loads(rpc("begin"))
    try:
        overlay=Overlay(session)
        overlay.window.show_all()
        # Optional timeout for automated smoke tests; ordinary sessions are modal.
        if "--smoke" in sys.argv:
            GLib.timeout_add(1000, lambda: (overlay.window.destroy(),False)[1])
        Gtk.main()
    finally:
        rpc("cancel",session["token"])


if __name__=="__main__":
    try:
        main()
    except (ValueError,OSError,subprocess.SubprocessError) as exc:
        sys.exit("strata-overlay: "+str(exc))
