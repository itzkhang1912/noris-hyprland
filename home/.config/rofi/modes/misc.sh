#!/usr/bin/env bash
# Misc actions as a rofi script mode.
#   no args -> print the menu, $1 + ROFI_RETV=1 -> run it (or open a submenu).
set -uo pipefail

launcher="$HOME/.config/hypr/launcher.sh"
shots_dir="$HOME/Pictures/Screenshots"

reopen() { # reopen the launcher in another rofi mode
    ( sleep 0.25; setsid "$launcher" "$1" >/dev/null 2>&1 & )
}

notify() { notify-send -t 2000 -a Misc "$@"; }

annotate() { # annotate <file> - clipboard + click-to-edit notification
    local f=$1 action
    wl-copy < "$f"
    action=$(notify-send -i "$f" -A 'default=Edit' \
        'Screenshot copied to clipboard' 'Click to annotate it with satty' 2>/dev/null) || action=""
    if [ "$action" = default ]; then
        satty --filename "$f" --copy-command wl-copy &
    fi
}

save_shot() { # save_shot [geometry]
    local file
    mkdir -p "$shots_dir"
    file="$shots_dir/$(date +%Y%m%d-%H%M%S).png"
    if [ -n "${1:-}" ]; then
        grim -g "$1" "$file" || return 1
    else
        grim "$file" || return 1
    fi
    wl-copy < "$file"
    notify "Screenshot saved" "$file"
}

active_window_geometry() {
    hyprctl activewindow -j | python3 -c '
import json, sys
w = json.load(sys.stdin)
at, size = w.get("at", [0, 0]), w.get("size", [0, 0])
print("%d,%d %dx%d" % (at[0], at[1], size[0], size[1]))'
}

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    sel=$1

    case "$sel" in
        *"System info")
            exec foot -T "System info" -e sh -c 'fastfetch; echo; read -rp "Press Enter to close…" _'
            ;;
        *"Volume mixer")
            exec pavucontrol
            ;;
        *"Task manager")
            exec resources
            ;;
        *"Window switcher")
            reopen window
            ;;
        *"File finder")
            reopen filebrowser
            ;;
        *"Color picker")
            if command -v hyprpicker >/dev/null 2>&1; then
                exec hyprpicker -a
            fi
            point=$(slurp -p) || exit 0
            x=${point%%,*}; y=${point##*,}
            grim -g "${x},${y} 1x1" /tmp/misc-pixel.png || exit 1
            hex=$(magick /tmp/misc-pixel.png -format '%[hex:p{0,0}]' info:)
            printf '#%s' "$hex" | wl-copy
            magick -size 64x64 "xc:#$hex" /tmp/misc-swatch.png 2>/dev/null
            notify-send -t 2000 -a Misc -i /tmp/misc-swatch.png "Color copied" "#$hex"
            ;;
        *"Screenshot")
            printf '%b\n' \
                "\uf030  Region → annotate" \
                "\uf030  Full screen → annotate" \
                "\uf030  Active window → annotate" \
                "\uf0c7  Region → save file" \
                "\uf0c7  Full screen → save file"
            ;;
        *"Region → annotate")
            geom=$(slurp -b '#00000099') || exit 0
            tmp=$(mktemp -t screenshot-XXXXXXXX.png)
            grim -g "$geom" "$tmp" && annotate "$tmp"
            ;;
        *"Full screen → annotate")
            tmp=$(mktemp -t screenshot-XXXXXXXX.png)
            grim "$tmp" && annotate "$tmp"
            ;;
        *"Active window → annotate")
            geom=$(active_window_geometry) || exit 0
            tmp=$(mktemp -t screenshot-XXXXXXXX.png)
            grim -g "$geom" "$tmp" && annotate "$tmp"
            ;;
        *"Region → save file")
            geom=$(slurp -b '#00000099') || exit 0
            save_shot "$geom"
            ;;
        *"Full screen → save file")
            save_shot
            ;;
        *"Reload Hyprland")
            hyprctl reload && notify "Hyprland" "Config reloaded"
            ;;
    esac
    exit 0
fi

printf '%b\n' \
    "\uf108  System info" \
    "\uf028  Volume mixer" \
    "\uf0ae  Task manager" \
    "\uf2d0  Window switcher" \
    "\uf07b  File finder" \
    "\uf1fb  Color picker" \
    "\uf030  Screenshot" \
    "\uf021  Reload Hyprland"
