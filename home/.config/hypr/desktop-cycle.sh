#!/usr/bin/env bash
# Desktop navigation with a mako popup.
#   desktop-cycle.sh [next|prev]   cycle desktops that have windows (wraps)
#   desktop-cycle.sh go N          jump to desktop N
#
# Bound to Alt+Tab (next), Super+Ctrl+Right/Left (next/prev) and Super+1..0.
set -uo pipefail

popup() {
    # The synchronous hint replaces the previous popup on rapid presses.
    notify-send -t 900 -a Hyprland \
        -h string:x-canonical-private-synchronous:desktop \
        "Desktop $1"
}

focus() { hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = $1 }))" >/dev/null 2>&1; }

cur=$(hyprctl activeworkspace | awk '/^workspace / {print $2}')
action=${1:-next}

if [ "$action" = go ]; then
    n=${2:?usage: desktop-cycle.sh go N}
    focus "$n"
    popup "$n"
    exit 0
fi

# Only desktops that actually hold windows (+ the current one).
mapfile -t ws < <({
    hyprctl workspaces | awk '/^workspace /{id=$2} /windows:/{if ($2 > 0 && id > 0) print id}'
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

focus "$next"
popup "$next"
