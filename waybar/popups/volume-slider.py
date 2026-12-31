#!/usr/bin/env python3
import os
import re
import signal
import socket
import subprocess
import threading

import gi
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell  # noqa: E402

PIDFILE = "/tmp/waybar-volume-slider.pid"

# Toggle off if already running
if os.path.exists(PIDFILE):
    try:
        old_pid = int(open(PIDFILE).read().strip())
        os.kill(old_pid, signal.SIGTERM)
        os.remove(PIDFILE)
        raise SystemExit(0)
    except (ProcessLookupError, ValueError):
        pass

with open(PIDFILE, "w") as f:
    f.write(str(os.getpid()))


def cleanup(*_):
    try:
        if os.path.exists(PIDFILE):
            os.remove(PIDFILE)
    except OSError:
        pass
    Gtk.main_quit()


def get_volume():
    out = subprocess.check_output(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"], text=True)
    m = re.search(r"([0-9]+\.[0-9]+)", out)
    pct = int(round(float(m.group(1)) * 100)) if m else 50
    muted = "MUTED" in out
    return pct, muted


def get_sinks():
    out = subprocess.check_output(["wpctl", "status"], text=True)
    sinks = []
    in_audio = False
    in_sinks = False
    for line in out.splitlines():
        if "Audio" in line and "─" not in line:
            in_audio = True
            continue
        if "Video" in line and "─" not in line:
            in_audio = False
            continue
        if in_audio and "Sinks:" in line:
            in_sinks = True
            continue
        if in_audio and in_sinks and any(k in line for k in ("Sources:", "Streams:", "Filters:")):
            in_sinks = False
            continue
        if in_audio and in_sinks:
            cleaned = re.sub(r"^[ │├└─]+", "", line)
            m = re.match(r"^(\*?)\s*(\d+)\.\s+(.+?)(?:\s+\[vol:.*\])?$", cleaned)
            if m:
                sinks.append((m.group(1) == "*", m.group(2), m.group(3).strip()))
    return sinks


CSS = b"""
window, .popup-box {
    background-color: rgba(8, 8, 10, 0.95);
    border-radius: 12px;
    border: 1px solid rgba(255, 255, 255, 0.18);
    color: #ffffff;
    font-family: "JetBrainsMono Nerd Font";
    font-size: 12px;
}
.header-label {
    color: #ffffff;
    font-weight: bold;
}
.mute-btn {
    background-color: rgba(255, 255, 255, 0.10);
    color: #ffffff;
    border-radius: 8px;
    border: none;
    padding: 4px 10px;
}
.mute-btn:hover {
    background-color: rgba(255, 255, 255, 0.20);
}
scale trough {
    background-color: rgba(255, 255, 255, 0.16);
    border-radius: 6px;
    min-height: 8px;
}
scale highlight {
    background-color: #ffffff;
    border-radius: 6px;
}
scale slider {
    background-color: #ffffff;
    border-radius: 50%;
    min-width: 16px;
    min-height: 16px;
    margin: -4px 0;
}
.sink-btn {
    background: transparent;
    color: #a1a1aa;
    border: none;
    border-radius: 8px;
    padding: 5px 8px;
}
.sink-btn:hover {
    background-color: rgba(255, 255, 255, 0.10);
    color: #ffffff;
}
.sink-active {
    background-color: rgba(255, 255, 255, 0.18);
    color: #ffffff;
}
"""

provider = Gtk.CssProvider()
provider.load_from_data(CSS)
Gtk.StyleContext.add_provider_for_screen(
    Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
)

win = Gtk.Window()
GtkLayerShell.init_for_window(win)
GtkLayerShell.set_layer(win, GtkLayerShell.Layer.OVERLAY)
GtkLayerShell.set_anchor(win, GtkLayerShell.Edge.TOP, True)
GtkLayerShell.set_anchor(win, GtkLayerShell.Edge.RIGHT, True)
GtkLayerShell.set_margin(win, GtkLayerShell.Edge.TOP, 48)
GtkLayerShell.set_margin(win, GtkLayerShell.Edge.RIGHT, 12)
GtkLayerShell.set_keyboard_mode(win, GtkLayerShell.KeyboardMode.ON_DEMAND)

win.set_app_paintable(True)
visual = win.get_screen().get_rgba_visual()
if visual:
    win.set_visual(visual)

win.connect("destroy", cleanup)
win.connect("key-press-event", lambda w, e: cleanup() if e.keyval == Gdk.KEY_Escape else False)

box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
box.get_style_context().add_class("popup-box")
box.set_margin_top(0)
box.set_border_width(14)
box.set_size_request(300, -1)

pct, muted = get_volume()

top_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
label = Gtk.Label(label=f"Volume: {'Muted' if muted else f'{pct}%'}")
label.get_style_context().add_class("header-label")
label.set_halign(Gtk.Align.START)

mute_btn = Gtk.Button(label="Unmute" if muted else "Mute")
mute_btn.get_style_context().add_class("mute-btn")

top_row.pack_start(label, True, True, 0)
top_row.pack_end(mute_btn, False, False, 0)
box.pack_start(top_row, False, False, 0)

scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1)
scale.set_draw_value(False)
scale.set_value(pct)
box.pack_start(scale, False, False, 0)

updating = False


def on_scale_changed(s):
    if updating:
        return
    val = int(round(s.get_value()))
    subprocess.Popen(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", f"{val}%"])
    _, is_muted = get_volume()
    label.set_text(f"Volume: {'Muted' if is_muted else f'{val}%'}")


def on_mute_clicked(_btn):
    global updating
    subprocess.run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
    new_pct, is_muted = get_volume()
    updating = True
    scale.set_value(new_pct)
    updating = False
    mute_btn.set_label("Unmute" if is_muted else "Mute")
    label.set_text(f"Volume: {'Muted' if is_muted else f'{new_pct}%'}")


scale.connect("value-changed", on_scale_changed)
mute_btn.connect("clicked", on_mute_clicked)

sinks = get_sinks()
if sinks:
    sep = Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL)
    box.pack_start(sep, False, False, 2)
    for active, sink_id, sink_name in sinks:
        prefix = "✓ " if active else "  "
        btn = Gtk.Button(label=f"{prefix}{sink_name}")
        btn.set_alignment(0.0, 0.5)
        ctx = btn.get_style_context()
        ctx.add_class("sink-btn")
        if active:
            ctx.add_class("sink-active")

        def make_cb(sid):
            def _cb(_b):
                subprocess.run(["wpctl", "set-default", sid])
                cleanup()
            return _cb

        btn.connect("clicked", make_cb(sink_id))
        box.pack_start(btn, False, False, 0)

win.add(box)
win.show_all()


def watch_hyprland():
    sock_path = os.path.join(
        os.environ.get("XDG_RUNTIME_DIR", ""),
        "hypr",
        os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", ""),
        ".socket2.sock",
    )
    if not os.path.exists(sock_path):
        return
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.connect(sock_path)
        buf = ""
        while True:
            data = s.recv(4096)
            if not data:
                break
            buf += data.decode("utf-8", errors="ignore")
            while "\n" in buf:
                line, buf = buf.split("\n", 1)
                if line.startswith(("workspace>>", "activewindow>>", "focusedmon>>")):
                    GLib.idle_add(cleanup)
                    return


threading.Thread(target=watch_hyprland, daemon=True).start()
signal.signal(signal.SIGTERM, cleanup)
Gtk.main()
