#!/usr/bin/env bash
# Clipboard history picker (rofi/fuzzel).

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$script_dir/ui.sh"

choice=$(printf "󰃢  Clear History\n%s" "$(cliphist list)" | ui_pick 'Clipboard' 15 60 0 'Search clipboard…')

if [[ "$choice" == "󰃢  Clear History" ]]; then
    cliphist wipe && wl-copy -c
elif [[ -n "$choice" ]]; then
    printf '%s' "$choice" | cliphist decode | wl-copy
    # Fuzzel has closed by now, so focus is back on the previous window: paste there.
    sleep 0.08
    if hyprctl activewindow -j 2>/dev/null | grep -qiE '"class"[[:space:]]*:[[:space:]]*"(kitty|foot|alacritty|wezterm|ghostty)"'; then
        wtype -M ctrl -M shift -k v -m shift -m ctrl
    else
        wtype -M ctrl -k v -m ctrl
    fi
fi
