#!/usr/bin/env python3
import os, socket, subprocess, time

sock_path = os.path.join(
    os.environ["XDG_RUNTIME_DIR"],
    "hypr",
    os.environ["HYPRLAND_INSTANCE_SIGNATURE"],
    ".socket2.sock",
)

# Wait briefly for wofi to finish mapping/focusing
time.sleep(0.2)

with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
    s.settimeout(0.5)
    s.connect(sock_path)
    buf = ""
    while True:
        # Exit if wofi is no longer running
        if subprocess.run(["pgrep", "-x", "wofi"], stdout=subprocess.DEVNULL).returncode != 0:
            break
        try:
            data = s.recv(4096)
            if not data:
                break
            buf += data.decode("utf-8", errors="ignore")
            while "\n" in buf:
                line, buf = buf.split("\n", 1)
                if line.startswith(("workspace>>", "activewindow>>", "focusedmon>>")):
                    subprocess.run(["pkill", "-x", "wofi"], stdout=subprocess.DEVNULL)
                    raise SystemExit(0)
        except socket.timeout:
            continue
