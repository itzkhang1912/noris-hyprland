#!/usr/bin/env bash
# Emoji picker: rofi/fuzzel + a local emoji list (copied from wofi-emoji).
# Types the emoji into the focused window and copies it to the clipboard.

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$script_dir/ui.sh"

data="${XDG_DATA_HOME:-$HOME/.local/share}/emoji.txt"
[ -r "$data" ] || exit 0

choice=$(ui_pick 'Emoji' 12 50 0 'Search emoji…' < "$data") || exit 0
emoji=${choice%% *}
[ -n "$emoji" ] || exit 0

printf '%s' "$emoji" | wl-copy
command -v wtype >/dev/null 2>&1 && wtype "$emoji"
