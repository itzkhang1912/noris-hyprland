#!/usr/bin/env bash
# Keybind cheatsheet as a rofi script mode (reference only).
# Rows are non-selectable, so Enter or double-click does nothing; Exit closes.
set -uo pipefail

[ "${ROFI_RETV:-0}" = 1 ] && exit 0

"$HOME/.config/hypr/cheatsheet.sh" --print | while IFS= read -r line; do
    printf '%s\0nonselectable\x1ftrue\n' "$line"
done
printf '%b\n' "\uf00d  Exit"
