#!/usr/bin/env bash
# One fuzzel menu for the desktop scripts.

set -uo pipefail
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$script_dir/ui.sh"

choice=$(printf '%s\n' \
    "Change theme" \
    "Screenshot" \
    "Clipboard history" \
    "Emoji picker" \
    "Lock screen" \
    "Power menu" \
    "Keybind cheatsheet" \
    | ui_pick 'Menu' 7 40 0 'Pick an action…') || exit 0

case "$choice" in
    "Change theme")       exec "$HOME/.config/hypr/theme.sh" ;;
    "Screenshot")         exec "$HOME/.config/hypr/screenshot.sh" ;;
    "Clipboard history")  exec "$HOME/.config/hypr/cliphist-menu.sh" ;;
    "Emoji picker")       exec "$HOME/.config/hypr/emoji-menu.sh" ;;
    "Lock screen")        exec hyprlock ;;
    "Power menu")         exec wlogout ;;
    "Keybind cheatsheet") exec "$HOME/.config/hypr/cheatsheet.sh" ;;
esac
