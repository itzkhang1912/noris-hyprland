#!/usr/bin/env bash
# Rofi launcher / modes.
# Usage: launcher.sh [drun|clipboard|emoji|keybinds|power|layout]
#
# Layout is remembered in ~/.cache/rofi-layout and toggled by the "Layout"
# mode button: "side" = columns, "top" = search row + mode row + list.

mode="${1:-drun}"
# Back-compat: older binds used "keys"
[ "$mode" = "keys" ] && mode=keybinds
cache="${XDG_CACHE_HOME:-$HOME/.cache}/rofi-layout"
layout=$(cat "$cache" 2>/dev/null || echo side)
theme=sidebar
[ "$layout" = top ] && theme=sidebar-top
# Single-purpose modes get their own simple UI.
[ "$mode" = run ] && theme=finder

if command -v rofi >/dev/null 2>&1; then
    args=(-show "$mode" -theme "$theme" -wayland-layer overlay)
    [ "$mode" = run ] && args+=(-theme-str 'entry { placeholder: "Run command…"; }')
    exec rofi "${args[@]}"
fi
exec wofi --show drun
