#!/usr/bin/env bash
# Shared picker for the menu scripts: rofi when available, fuzzel otherwise.
# Usage: ui_pick PROMPT [LINES] [WIDTH] [NO_SORT] [PLACEHOLDER]

ui_pick() {
    local prompt="${1:-Search}" lines="${2:-12}" width="${3:-50}"
    local no_sort="${4:-0}" placeholder="${5:-Search…}"

    if command -v rofi >/dev/null 2>&1; then
        local args=(-dmenu -p "$prompt")
        if ((no_sort)); then args+=(-no-sort); fi
        rofi "${args[@]}"
    elif command -v fuzzel >/dev/null 2>&1; then
        local args=(--dmenu --prompt "$prompt  " --placeholder "$placeholder"
                    --lines "$lines" --width "$width")
        if ((no_sort)); then args+=(--no-sort); fi
        fuzzel "${args[@]}"
    else
        return 1
    fi
}
