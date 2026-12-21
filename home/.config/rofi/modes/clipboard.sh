#!/usr/bin/env bash
# Clipboard history as a rofi script mode.
#   no args -> print the list, $1 + ROFI_RETV=1 -> restore the chosen entry.
set -uo pipefail

clear_entry="Clear clipboard history"

# Shift+Delete on an entry: remove it from the history (stays open).
if [ "${ROFI_RETV:-0}" = 3 ] && [ $# -gt 0 ]; then
    printf '%s' "$1" | cliphist delete
    printf '%s\n' "$clear_entry"
    cliphist list
    exit 0
fi

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    if [ "$1" = "$clear_entry" ]; then
        cliphist wipe
        wl-copy -c
        # cliphist keeps its id counter in the database; drop it so the next
        # entries start again at 1 instead of continuing at 1.4k.
        rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/cliphist/db"
        notify-send -t 1200 -a Clipboard "Clipboard history cleared"
        # Fall through and reprint the (now empty) list: the menu stays open.
    else
        printf '%s' "$1" | cliphist decode | wl-copy
        notify-send -t 1200 -a Clipboard "Copied to clipboard" "Paste it with Ctrl+V"
        exit 0
    fi
fi

printf '%s\n' "$clear_entry"
cliphist list
