#!/usr/bin/env bash
# Alt+Tab: next active desktop (wraps around) + a small Hyprland popup.
set -uo pipefail

cur=$(hyprctl activeworkspace | awk '/^workspace / {print $2}')
mapfile -t ws < <(hyprctl workspaces | awk '/^workspace / && $2 > 0 {print $2}' | sort -n)
[ "${#ws[@]}" -gt 0 ] || exit 0

next=${ws[0]}
for i in "${!ws[@]}"; do
    if [ "${ws[$i]}" = "$cur" ]; then
        next=${ws[$(((i + 1) % ${#ws[@]}))]}
        break
    fi
done

hyprctl eval "hl.dispatch(hl.dsp.focus({ workspace = $next }))" >/dev/null 2>&1

# mako popup - the synchronous hint makes rapid presses replace the
# previous popup, so the number is always the current one.
notify-send -t 900 -a Hyprland \
    -h string:x-canonical-private-synchronous:desktop \
    "Desktop $next"
