#!/usr/bin/env bash
# Cycle the active desktops (wrapping) and pop the desktop number.
#   desktop-cycle.sh [next|prev]      (default: next)
#
# Bound to Alt+Tab (next), Super+Ctrl+Right (next) and Super+Ctrl+Left (prev).
set -uo pipefail

dir=${1:-next}
cur=$(hyprctl activeworkspace | awk '/^workspace / {print $2}')
mapfile -t ws < <(hyprctl workspaces | awk '/^workspace / && $2 > 0 {print $2}' | sort -n)
[ "${#ws[@]}" -gt 0 ] || exit 0

n=${#ws[@]}
next=${ws[0]}
for i in "${!ws[@]}"; do
    if [ "${ws[$i]}" = "$cur" ]; then
        if [ "$dir" = prev ]; then
            next=${ws[$(((i - 1 + n) % n))]}
        else
            next=${ws[$(((i + 1) % n))]}
        fi
        break
    fi
done

hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = $next }))" >/dev/null 2>&1

# mako popup - the synchronous hint makes rapid presses replace the
# previous popup, so the number is always the current one.
notify-send -t 900 -a Hyprland \
    -h string:x-canonical-private-synchronous:desktop \
    "Desktop $next"
