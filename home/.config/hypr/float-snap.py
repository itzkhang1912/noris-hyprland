#!/usr/bin/env python3
"""Snap a floating window to halves/quarters of the monitor work area.

One arrow gives a full half (e.g. Left = left half, full height).
A perpendicular arrow pressed shortly after composes into a quarter
(e.g. Left then Up = top-left quarter).

Called by move-or-focus.sh.
"""
import json
import os
import subprocess
import sys
import time

COMPOSE_TIMEOUT = 0.8  # seconds


def hyprctl(*args):
    return subprocess.check_output(["hyprctl", *args], text=True)


def dispatch(expr):
    subprocess.run(["hyprctl", "dispatch", expr],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ("left", "right", "up", "down"):
        sys.exit(1)
    direction = sys.argv[1]

    win = json.loads(hyprctl("activewindow", "-j"))
    if not win or win.get("fullscreen", 0) != 0:
        return

    monitors = json.loads(hyprctl("monitors", "-j"))
    mon = monitors[win.get("monitor", 0)]

    # reserved = [left, top, right, bottom], i.e. waybar and friends
    left, top, right, bottom = mon.get("reserved", [0, 0, 0, 0])
    wx = mon["x"] + left
    wy = mon["y"] + top
    ww = mon["width"] - left - right
    wh = mon["height"] - top - bottom

    # Was the perpendicular axis pressed just before? Then keep it (quarter).
    state_path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"),
                              "float-snap-state")
    address = win.get("address", "")
    now = time.time()
    last_dir, last_time = "", 0.0
    try:
        with open(state_path) as f:
            parts = f.read().split()
        if len(parts) == 3 and parts[0] == address:
            last_dir, last_time = parts[1], float(parts[2])
    except (OSError, ValueError):
        pass

    horizontal = direction in ("left", "right")
    compose = (
        now - last_time < COMPOSE_TIMEOUT
        and ((horizontal and last_dir in ("up", "down"))
             or (not horizontal and last_dir in ("left", "right")))
    )

    x, y = win.get("at", [wx, wy])
    w, h = win.get("size", [ww, wh])

    if direction == "left":
        x, w = wx, ww // 2
        if not compose:
            y, h = wy, wh
    elif direction == "right":
        x, w = wx + ww // 2, ww // 2
        if not compose:
            y, h = wy, wh
    elif direction == "up":
        y, h = wy, wh // 2
        if not compose:
            x, w = wx, ww
    elif direction == "down":
        y, h = wy + wh // 2, wh // 2
        if not compose:
            x, w = wx, ww

    try:
        with open(state_path, "w") as f:
            f.write(f"{address} {direction} {now}")
    except OSError:
        pass

    dispatch(f"hl.dsp.window.resize({{ x = {w}, y = {h}, relative = false }})")
    dispatch(f"hl.dsp.window.move({{ x = {x}, y = {y}, relative = false }})")


if __name__ == "__main__":
    main()
