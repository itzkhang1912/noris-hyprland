#!/usr/bin/env bash
# Power menu for rofi script mode.
#   no args -> print the entries (rofi reads them)
#   $1      -> the chosen entry, executed when rofi returns it (ROFI_RETV=1)
set -uo pipefail

run() {
    case "$1" in
        *Shutdown)  systemctl poweroff ;;
        *Reboot)    systemctl reboot ;;
        *Suspend)   systemctl suspend ;;
        *Lock)      hyprlock ;;
        *Logout)    hyprctl dispatch exit ;;
    esac
}

if [ "${ROFI_RETV:-0}" = 1 ] && [ $# -gt 0 ]; then
    run "$1"
    exit 0
fi

printf '%b\n' \
    '\uf011  Shutdown' \
    '\uf021  Reboot' \
    '\uf186  Suspend' \
    '\uf023  Lock' \
    '\uf08b  Logout'
