#!/usr/bin/env bash
# Keybind cheatsheet as a rofi script mode (reference only).
set -uo pipefail

[ "${ROFI_RETV:-0}" = 1 ] && exit 0
exec "$HOME/.config/hypr/cheatsheet.sh" --print
