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

system_info() {
    local model kernel up cpu gpu mem swap disk bat load hypr
    model=$(hostnamectl 2>/dev/null | awk -F': ' '/Hardware Model/{print $2; exit}')
    [ -n "$model" ] || model=$(uname -n)
    kernel=$(uname -r)
    up=$(awk '{printf "%dd %dh %dm", $1/86400, ($1%86400)/3600, ($1%3600)/60}' /proc/uptime)
    cpu=$(awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo \
        | sed -E 's/\(R\)//g; s/\(TM\)//g; s/ *CPU @.*//; s/ +/ /g')
    gpu=$(lspci 2>/dev/null | awk '/VGA|3D/{sub(/.*: /,""); print; exit}' \
        | sed -E 's/Intel Corporation //; s/ \(rev [0-9]+\)//')
    if [[ "$gpu" == *"["*"]"* ]]; then
        gpu="Intel ${gpu#*[}"; gpu=${gpu%%]*}
    fi
    mem=$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf "%.1f / %.1f GiB", (t-a)/1048576, t/1048576}' /proc/meminfo)
    swap=$(awk '/SwapTotal/{t=$2} /SwapFree/{f=$2} END{if (t) printf "%.1f / %.1f GiB", (t-f)/1048576, t/1048576; else print "none"}' /proc/meminfo)
    disk=$(df -h / | awk 'NR==2{printf "%s / %s", $3, $2}')
    bat=$(awk -F= '/CAPACITY=/{c=$2} /^POWER_SUPPLY_STATUS=/{s=$2} END{if (c) print c "% " s}' /sys/class/power_supply/BAT0/uevent 2>/dev/null)
    load=$(cut -d" " -f1-3 /proc/loadavg)
    hypr=$(hyprctl version | awk '/^Hyprland/{print $2; exit}')

    printf '%s\n' \
        "  $model" \
        "  Kernel      $kernel" \
        "  Uptime      $up" \
        "  Load        $load" \
        "  CPU         $cpu" \
        "  GPU         $gpu" \
        "  RAM         $mem" \
        "  Swap        $swap" \
        "  Disk /      $disk" \
        "  Battery     $bat" \
        "  Hyprland    $hypr" \
        "  Return"
}

volume_menu() {
    local out vol mute mic
    out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
    vol=$(printf '%s' "$out" | awk '{printf "%d%%", $2 * 100}')
    mute=""
    printf '%s' "$out" | grep -q MUTED && mute=" (muted)"
    mic=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -q MUTED && echo muted || echo unmuted)
    # Keep the cursor on the row you just clicked after the list reprints.
    printf '\0%s\x1f%s\n' keep-selection true
    printf '%b\n' \
        "  Volume  $vol$mute\0nonselectable\x1ftrue" \
        "  Volume +5%" \
        "  Volume -5%" \
        "  Toggle mute" \
        "  Mic mute (now $mic)" \
        "  Open pavucontrol" \
        "  Return"
}

misc_menu() {
    printf '%b\n' \
        "\uf363  Switch layout" \
        "\uf108  System info" \
        "\uf028  Volume mixer" \
        "\uf0ae  Task manager" \
        "\uf2d0  Window switcher" \
        "\uf07b  File finder" \
        "\uf120  Run command" \
        "\uf1fb  Color picker" \
        "\uf030  Screenshot" \
        "\uf021  Reload Hyprland"
}

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    sel=$1

    # A window from the Window switcher submenu: its address is in ROFI_INFO.
    if [[ "${ROFI_INFO:-}" == 0x* ]]; then
        hyprctl eval "hl.dispatch(hl.dsp.focus({ window = \"address:$ROFI_INFO\" }))" >/dev/null
        exit 0
    fi

    case "$sel" in
        *"Switch layout")
            cache="${XDG_CACHE_HOME:-$HOME/.cache}/rofi-layout"
            if [ "$(cat "$cache" 2>/dev/null || echo side)" = side ]; then
                echo top > "$cache"
            else
                echo side > "$cache"
            fi
            # Reopen in the new layout, same mode.
            ( sleep 0.25; setsid "$launcher" misc >/dev/null 2>&1 & )
            ;;
        *"System info")
            system_info
            ;;
        *"Volume +5%")
            wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
            volume_menu
            ;;
        *"Volume -5%")
            wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
            volume_menu
            ;;
        *"Toggle mute")
            wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
            volume_menu
            ;;
        *"Mic mute"*)
            wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
            volume_menu
            ;;
        *"Open pavucontrol")
            ( setsid pavucontrol >/dev/null 2>&1 & )
            ;;
        *"Volume mixer")
            volume_menu
            ;;
        *"Task manager")
            # Detach: rofi only closes once this script returns.
            ( setsid resources >/dev/null 2>&1 & )
            ;;
        *"Return")
            misc_menu
            ;;
        *"Window switcher")
            hyprctl clients -j | python3 -c '
import json, sys
wins = sorted(json.load(sys.stdin), key=lambda c: (c.get("workspace", {}).get("id", 0), c.get("class", "")))
for i, c in enumerate(wins, 1):
    title = c.get("title") or c.get("initialTitle") or "?"
    if len(title) > 64:
        title = title[:63] + "…"
    print("  %2d  %-14s %s\0info\x1f%s" % (i, c.get("class", "?"), title, c.get("address", "")))
print("  Return")
'
            ;;
        *"Run command")
            ( sleep 0.25; setsid "$launcher" run >/dev/null 2>&1 & )
            ;;
        *"File finder")
            # Detach: the launcher must close before the finder's rofi opens.
            ( sleep 0.25; setsid "$HOME/.config/rofi/file-finder.sh" >/dev/null 2>&1 & )
            ;;
        *"Color picker")
            if command -v hyprpicker >/dev/null 2>&1; then
                exec hyprpicker -a
            fi
            point=$(slurp -p -b '#00000099') || exit 0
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
                "\uf0c7  Full screen → save file" \
                "\uf112  Return"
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
            hyprctl reload >/dev/null 2>&1 && notify "Hyprland" "Config reloaded"
            ;;
    esac
    exit 0
fi


misc_menu

misc_menu
