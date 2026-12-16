#!/usr/bin/env bash
# App launcher: rofi if installed, wofi otherwise.

if command -v rofi >/dev/null 2>&1; then
    exec rofi -show drun
fi
exec wofi --show drun
