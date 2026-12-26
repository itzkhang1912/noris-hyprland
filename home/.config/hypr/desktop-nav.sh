#!/usr/bin/env bash
# Super+Ctrl+Left/Right: step through desktop 1..20 (clamped at 1 and 20).
#
#   desktop-nav.sh [next|prev]
set -uo pipefail

MAX_DESKTOP=20

popup() {
    notify-send -t 900 -a Hyprland \
        -h string:x-canonical-private-synchronous:desktop \
        "Desktop $1"
}

error_limit() {
    notify-send -u critical -t 1400 -a Hyprland \
        -h string:x-canonical-private-synchronous:desktop \
        "$1" "Can't go further"
}

focus() { hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = $1 }))" >/dev/null 2>&1; }

cur=$(hyprctl activeworkspace | awk '/^workspace / {print $2}')
case "${cur:-}" in ''|*[!0-9]*) cur=1 ;; esac

if [ "${1:-next}" = prev ]; then
    if [ "$cur" -le 1 ]; then
        error_limit "Desktop 1 is the minimum"
        exit 0
    fi
    next=$((cur - 1))
else
    if [ "$cur" -ge "$MAX_DESKTOP" ]; then
        error_limit "Desktop $MAX_DESKTOP is the maximum"
        exit 0
    fi
    next=$((cur + 1))
fi

focus "$next"
popup "$next"
