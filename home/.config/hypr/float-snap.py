#!/usr/bin/env python3
"""Snap a floating window to a half/quarter of the monitor's work area.

Called by move-or-focus.sh. Pressing Up then Left gives the top-left quarter,
Left then Up does the same, and so on.
"""
import json
import subprocess
import sys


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

    x, y = win.get("at", [wx, wy])
    w, h = win.get("size", [ww, wh])

    if direction == "left":
        x, w = wx, ww // 2
    elif direction == "right":
        x, w = wx + ww // 2, ww // 2
    elif direction == "up":
        y, h = wy, wh // 2
    elif direction == "down":
        y, h = wy + wh // 2, wh // 2

    dispatch(f"hl.dsp.window.resize({{ x = {w}, y = {h}, relative = false }})")
    dispatch(f"hl.dsp.window.move({{ x = {x}, y = {y}, relative = false }})")


if __name__ == "__main__":
    main()
