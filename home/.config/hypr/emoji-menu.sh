#!/usr/bin/env bash
# Emoji picker: fuzzel + a local emoji list (copied from wofi-emoji).
# Types the emoji into the focused window and copies it to the clipboard.

data="${XDG_DATA_HOME:-$HOME/.local/share}/emoji.txt"
[ -r "$data" ] || exit 0

choice=$(fuzzel --dmenu --prompt 'Emoji  ' --placeholder 'Search emoji…' --lines 12 --width 50 < "$data") || exit 0
emoji=${choice%% *}
[ -n "$emoji" ] || exit 0

printf '%s' "$emoji" | wl-copy
command -v wtype >/dev/null 2>&1 && wtype "$emoji"
