#!/usr/bin/env bash
# Miscellaneous actions as a rofi script mode.
#   no args -> print the menu, $1 + ROFI_RETV=1 -> run it (or open a submenu).
set -uo pipefail

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    sel=$1

    # Submenu: a process was picked ("  <pid> <name>").
    if [[ "$sel" =~ ^[[:space:]]*([0-9]+)[[:space:]]+ ]]; then
        pid=${BASH_REMATCH[1]}
        kill "$pid" 2>/dev/null \
            && notify-send -t 1500 -a Misc "Killed process $pid" \
            || notify-send -t 1500 -a Misc "Could not kill $pid" "Permission denied or already gone"
        exit 0
    fi

    # Submenu: a block device was picked ("  /dev/sda1 ...").
    if [[ "$sel" =~ ^[[:space:]]*(/dev/[^[:space:]]+) ]]; then
        dev=${BASH_REMATCH[1]}
        if [ -n "$(lsblk -nrpo MOUNTPOINT "$dev")" ]; then
            udisksctl unmount -b "$dev"
        else
            udisksctl mount -b "$dev"
        fi
        exit 0
    fi

    case "$sel" in
        *"Screenshot")     exec "$HOME/.config/hypr/screenshot.sh" ;;
        *"System info")    exec foot -T "System info" -e sh -c 'fastfetch; echo; read -rp "Press Enter to close…" _' ;;
        *"Generate password")
            openssl rand -base64 18 | tr -d '\n' | wl-copy
            notify-send -t 1500 -a Misc "Password copied" "18 random bytes"
            ;;
        *"Toggle Bluetooth") exec "$HOME/.config/hypr/bt-toggle.sh" ;;
        *"Toggle Wi-Fi")     exec "$HOME/.config/hypr/wifi-toggle.sh" ;;
        *"Play/pause")       playerctl play-pause ;;
        *"Next track")       playerctl next ;;
        *"Previous track")   playerctl previous ;;
        *"Volume mixer")     exec pavucontrol ;;
        *"Task manager")     exec resources ;;
        *"Reload Hyprland")  hyprctl reload && notify-send -t 1200 -a Misc "Hyprland" "Config reloaded" ;;
        *"Mount/unmount drive")
            lsblk -nrpo NAME,SIZE,FSTYPE,LABEL | awk '$3 != "" && $3 != "swap" { printf "  %s  %s  %s  %s\n", $1, $2, $3, $4 }'
            ;;
        *"Kill process")
            ps -u "$USER" -o pid,comm --sort=-rss --no-headers | head -40 | awk '{ printf "  %s  %s\n", $1, $2 }'
            ;;
    esac
    exit 0
fi

printf '%s\n' \
    "  Screenshot (region)" \
    "  System info" \
    "  Generate password" \
    "  Toggle Bluetooth" \
    "  Toggle Wi-Fi" \
    "  Play/pause" \
    "  Next track" \
    "  Previous track" \
    "  Volume mixer" \
    "  Task manager" \
    "  Mount/unmount drive" \
    "  Kill process" \
    "  Reload Hyprland"
