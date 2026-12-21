#!/usr/bin/env bash
# Emoji picker as a rofi script mode.
#   no args -> print the list, $1 + ROFI_RETV=1 -> copy and type the chosen emoji.
set -uo pipefail

data="${XDG_DATA_HOME:-$HOME/.local/share}/emoji.txt"

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    emoji=${1%% *}
    [ -n "$emoji" ] || exit 0
    printf '%s' "$emoji" | wl-copy
    # Let rofi close first, then type into the focused window.
    sleep 0.1
    if command -v wtype >/dev/null 2>&1; then
        wtype "$emoji"
    fi
    exit 0
fi

[ -r "$data" ] && cat "$data"
