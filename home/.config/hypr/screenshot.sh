#!/usr/bin/env bash
# Region screenshot -> clipboard -> notification with an "Edit" action.
# Clicking the notification (or its Edit button) opens the shot in satty (floating).

set -uo pipefail

tmp="$(mktemp -t screenshot-XXXXXXXX.png)"

# 1) Select a region (60% black dim). Abort quietly on Esc.
geometry="$(slurp -b '#00000099')" || exit 0

# 2) Capture it and put it on the clipboard.
grim -g "$geometry" "$tmp" || exit 1
wl-copy < "$tmp"

# 3) Notify; this blocks until the notification is clicked, dismissed or expired.
action="$(notify-send -i "$tmp" \
    -A 'default=Edit' \
    'Screenshot copied to clipboard' \
    'Click to annotate it with satty' 2>/dev/null)" || action=""

# 4) On click: open satty (floating via window rule). Copy from satty goes back to the clipboard.
case "$action" in
    default)
        satty --filename "$tmp" --copy-command wl-copy &
        ;;
esac
