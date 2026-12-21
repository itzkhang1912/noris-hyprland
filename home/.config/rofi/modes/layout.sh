#!/usr/bin/env bash
# Layout toggle for the launcher: flip between the column layout (sidebar)
# and the top layout (sidebar-top), then reopen the launcher in the new one.
set -uo pipefail

cache="${XDG_CACHE_HOME:-$HOME/.cache}/rofi-layout"

current() { cat "$cache" 2>/dev/null || echo side; }

if [ "${ROFI_RETV:-0}" = 1 ]; then
    if [ "$(current)" = side ]; then echo top > "$cache"; else echo side > "$cache"; fi
    # Reopen once this rofi instance has closed.
    ( sleep 0.2; setsid "$HOME/.config/hypr/launcher.sh" >/dev/null 2>&1 & )
    exit 0
fi

if [ "$(current)" = side ]; then
    printf '%s\n' "⇄  Switch to top layout"
else
    printf '%s\n' "⇄  Switch to column layout"
fi
