#!/usr/bin/env bash
# Fcitx5 input state for ironbar: EN or VN.
if [[ "$(fcitx5-remote 2>/dev/null)" == "2" ]]; then
    printf 'VN\n'
else
    printf 'EN\n'
fi
