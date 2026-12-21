#!/usr/bin/env bash
# Emoji picker as a rofi script mode.
#   no args -> print the list, $1 + ROFI_RETV=1 -> copy and type the chosen emoji.
# Recently used emoji are shown first.
set -uo pipefail

data="${XDG_DATA_HOME:-$HOME/.local/share}/emoji.txt"
recent_file="${XDG_CACHE_HOME:-$HOME/.cache}/rofi-emoji-recent"
max_recent=12

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    emoji=${1%% *}
    [ -n "$emoji" ] || exit 0
    printf '%s' "$emoji" | wl-copy
    notify-send -t 1200 -a Emoji "Emoji copied" "$emoji"

    # Remember it: dedupe, newest first, capped.
    {
        printf '%s\n' "$emoji"
        if [ -f "$recent_file" ]; then
            grep -vxF -- "$emoji" "$recent_file" || true
        fi
    } | head -"$max_recent" > "$recent_file.tmp"
    mv "$recent_file.tmp" "$recent_file"

    # Let rofi close first, then type into the focused window.
    sleep 0.12
    if command -v wtype >/dev/null 2>&1; then
        wtype "$emoji"
    fi
    exit 0
fi

# Recent section first; the header is not selectable.
if [ -s "$recent_file" ]; then
    printf '%s\0%s\x1f%s\n' "── Recent ──" nonselectable true
    while IFS= read -r e; do
        printf '%s\0%s\x1f%s\n' "$e" meta recent
    done < "$recent_file"
fi

[ -r "$data" ] && cat "$data"
