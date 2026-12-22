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

# Centered OSD (Hyprland's own notify is stuck in the top-right corner).
printf 'Desktop %s\n' "$next" > "${XDG_CACHE_HOME:-$HOME/.cache}/desktop-osd.txt"
if ! pkill -SIGUSR1 -f '[d]esktop-osd\.py' 2>/dev/null; then
    ( setsid "$HOME/.config/hypr/desktop-osd.py" >/dev/null 2>&1 & )
fi
