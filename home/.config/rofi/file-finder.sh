#!/usr/bin/env bash
# Floating file finder: crawl $HOME (pruned), filter live in rofi, open on select.
set -uo pipefail

sel=$(find "$HOME" -xdev \
        \( -path "$HOME/.cache" -o -path "$HOME/.local/share" \
           -o -path '*/node_modules' -o -path '*/.git' \
           -o -path "$HOME/.cargo" -o -path "$HOME/.rustup" \) -prune -o \
        -type f -print 2>/dev/null \
    | sed "s|^$HOME/||" \
    | rofi -dmenu -i -p "Find file…" -theme finder -wayland-layer overlay) || exit 0

[ -n "$sel" ] || exit 0
xdg-open "$HOME/$sel" >/dev/null 2>&1 &
