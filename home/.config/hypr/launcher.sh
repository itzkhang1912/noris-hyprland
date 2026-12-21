#!/usr/bin/env bash
# Rofi launcher / modes.
# Usage: launcher.sh [drun|clipboard|emoji|keys|power]

mode="${1:-drun}"

if command -v rofi >/dev/null 2>&1; then
    exec rofi -show "$mode" -theme sidebar -wayland-layer overlay
fi
exec wofi --show drun
