#!/usr/bin/env bash
# One fuzzel menu for the desktop scripts.

set -uo pipefail

choice=$(printf '%s\n' \
    "Change theme" \
    "Screenshot" \
    "Clipboard history" \
    "Emoji picker" \
    "Lock screen" \
    "Power menu" \
    "Keybind cheatsheet" \
    | fuzzel --dmenu --prompt 'Rice  ' --placeholder 'Pick an action…' --lines 7 --width 40) || exit 0

case "$choice" in
    "Change theme")       exec "$HOME/.config/hypr/theme.sh" ;;
    "Screenshot")         exec "$HOME/.config/hypr/screenshot.sh" ;;
    "Clipboard history")  exec "$HOME/.config/hypr/cliphist-menu.sh" ;;
    "Emoji picker")       exec "$HOME/.config/hypr/emoji-menu.sh" ;;
    "Lock screen")        exec hyprlock ;;
    "Power menu")         exec wlogout ;;
    "Keybind cheatsheet") exec "$HOME/.config/hypr/cheatsheet.sh" ;;
esac
