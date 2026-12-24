#!/usr/bin/env bash
# Shared picker for the menu scripts: rofi when available, wofi otherwise.
# Usage: ui_pick PROMPT [LINES] [WIDTH] [NO_SORT] [PLACEHOLDER]

ui_pick() {
    local prompt="${1:-Search}" lines="${2:-12}" width="${3:-50}"
    local no_sort="${4:-0}" placeholder="${5:-Search…}"

    if command -v rofi >/dev/null 2>&1; then
        local args=(-dmenu -p "$prompt")
        if ((no_sort)); then args+=(-no-sort); fi
        rofi "${args[@]}"
    elif command -v wofi >/dev/null 2>&1; then
        wofi --dmenu --prompt "$prompt"
    else
        return 1
    fi
}
