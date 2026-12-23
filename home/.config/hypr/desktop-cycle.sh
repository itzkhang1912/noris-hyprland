#!/usr/bin/env bash
# Desktop navigation with a mako popup.
#   desktop-cycle.sh [next|prev]   cycle all existing desktops (wraps)
#   desktop-cycle.sh go N          jump to desktop N (max 20)
#
# Bound to Alt+Tab (next), Super+Ctrl+Right/Left (next/prev) and Super+1..0.
set -uo pipefail

MAX_DESKTOP=20

popup() {
    # The synchronous hint replaces the previous popup on rapid presses.
    notify-send -t 900 -a Hyprland \
        -h string:x-canonical-private-synchronous:desktop \
        "Desktop $1"
}

error_max() {
    notify-send -u critical -t 1400 -a Hyprland \
        -h string:x-canonical-private-synchronous:desktop \
        "Desktop $MAX_DESKTOP is the maximum" "Can't go further"
}

focus() { hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = $1 }))" >/dev/null 2>&1; }

cur=$(hyprctl activeworkspace | awk '/^workspace / {print $2}')
action=${1:-next}

if [ "$action" = go ]; then
    n=${2:?usage: desktop-cycle.sh go N}
    if [ "$n" -gt "$MAX_DESKTOP" ]; then
        focus "$MAX_DESKTOP"
        error_max
    else
        focus "$n"
        popup "$n"
    fi
    exit 0
fi

mapfile -t ws < <({
    hyprctl workspaces | awk '/^workspace / && $2 > 0 {print $2}'
    printf '%s\n' "${cur:-}"
} | grep -E '^[0-9]+$' | sort -nu)
[ "${#ws[@]}" -gt 0 ] || exit 0

n=${#ws[@]}
next=${ws[0]}
for i in "${!ws[@]}"; do
    if [ "${ws[$i]}" = "$cur" ]; then
        if [ "$action" = prev ]; then
            next=${ws[$(((i - 1 + n) % n))]}
        else
            next=${ws[$(((i + 1) % n))]}
        fi
        break
    fi
done

if [ "$next" -gt "$MAX_DESKTOP" ]; then
    focus "$MAX_DESKTOP"
    error_max
else
    focus "$next"
    popup "$next"
fi
