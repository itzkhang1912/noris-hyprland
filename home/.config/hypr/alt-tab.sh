#!/usr/bin/env bash
# Alt+Tab: Hyprland's cyclenext plus a small "Desktop N" popup.
set -uo pipefail

hyprctl eval 'hl.dispatch(hl.dsp.window.cycle_next())' >/dev/null 2>&1

ws=$(hyprctl activeworkspace 2>/dev/null | awk '{print $3}')
[ -n "${ws:-}" ] && notify-send -t 700 -a Hyprland \
    -h string:x-canonical-private-synchronous:desktop \
    "Desktop $ws" " "
