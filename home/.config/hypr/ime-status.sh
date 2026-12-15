#!/usr/bin/env bash
# Waybar IME indicator for fcitx5: EN (inactive) / VN (active).
state=$(fcitx5-remote 2>/dev/null)
if [ "$state" = "2" ]; then
    printf '{"text":"VN","class":"vn","tooltip":"Vietnamese input - click to toggle"}'
else
    printf '{"text":"EN","class":"en","tooltip":"English input - click to toggle"}'
fi
