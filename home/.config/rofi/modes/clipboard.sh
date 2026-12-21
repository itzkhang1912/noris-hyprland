#!/usr/bin/env bash
# Clipboard history as a rofi script mode.
#   no args -> print the list, $1 + ROFI_RETV=1 -> restore the chosen entry.
set -uo pipefail

clear_entry=":: clear clipboard history ::"

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    if [ "$1" = "$clear_entry" ]; then
        cliphist wipe && wl-copy -c
    else
        printf '%s' "$1" | cliphist decode | wl-copy
        notify-send -t 1200 -a Clipboard "Copied to clipboard" "Paste it with Ctrl+V"
    fi
    exit 0
fi

printf '%s\n' "$clear_entry"
cliphist list
