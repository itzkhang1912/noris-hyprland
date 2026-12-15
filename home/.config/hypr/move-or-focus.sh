#!/usr/bin/env bash
# Super+arrow: move a floating window, otherwise change focus.
# Usage: move-or-focus.sh left|right|up|down

set -uo pipefail

dir="${1:-}"
case "$dir" in
    left)  dx=-40; dy=0;  ;;
    right) dx=40;  dy=0;  ;;
    up)    dx=0;   dy=-40 ;;
    down)  dx=0;   dy=40  ;;
    *)     exit 1 ;;
esac

floating=$(hyprctl activewindow -j 2>/dev/null \
    | grep -oE '"floating"[[:space:]]*:[[:space:]]*(true|false)' \
    | grep -oE '(true|false)$')

if [[ "$floating" == "true" ]]; then
    hyprctl dispatch "hl.dsp.window.move({ x = $dx, y = $dy, relative = true })" >/dev/null
else
    hyprctl dispatch "hl.dsp.focus({ direction = \"$dir\" })" >/dev/null
fi
