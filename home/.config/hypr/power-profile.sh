#!/usr/bin/env bash
# Power profile indicator / cycler for the waybar power-profile module.
# Shows a notification on change - no background watcher needed.
#
#   power-profile.sh         plain icon      (any bar)
#   power-profile.sh waybar  JSON for waybar (text + CSS class + tooltip)
#   power-profile.sh cycle   next profile + notification
#
# Talks to power-profiles-daemon over D-Bus with busctl (a few ms) instead of
# powerprofilesctl (a Python CLI, ~200 ms per call).

ppd_name=net.hadess.PowerProfiles
ppd_path=/net/hadess/PowerProfiles
ppd_iface=net.hadess.PowerProfiles

get_profile() {
    local p=""
    if command -v busctl >/dev/null 2>&1; then
        p=$(busctl get-property "$ppd_name" "$ppd_path" "$ppd_iface" ActiveProfile 2>/dev/null \
            | sed 's/^s "//; s/"$//')
    fi
    [ -n "$p" ] || p=$(powerprofilesctl get 2>/dev/null)
    printf '%s' "$p"
}

set_profile() {
    if command -v busctl >/dev/null 2>&1; then
        busctl set-property "$ppd_name" "$ppd_path" "$ppd_iface" ActiveProfile s "$1" 2>/dev/null \
            && return 0
    fi
    powerprofilesctl set "$1"
}

notify_profile() {
    local profile="${1:-$(get_profile)}" pretty icon
    case "$profile" in
        performance) pretty="Performance"; icon="power-profile-performance-symbolic" ;;
        power-saver) pretty="Power Saver"; icon="power-profile-power-saver-symbolic" ;;
        *)           pretty="Balanced";    icon="power-profile-balanced-symbolic" ;;
    esac
    notify-send -t 1800 -i "$icon" \
        -h string:x-canonical-private-synchronous:power-profile \
        "Power profile" "$pretty"
}

case "${1:-}" in
    cycle)
        case "$(get_profile)" in
            power-saver) next=balanced ;;
            balanced)    next=performance ;;
            *)           next=power-saver ;;
        esac
        set_profile "$next"
        # Notify first (instant feedback), then refresh the waybar icon.
        notify_profile "$next"
        pkill -SIGRTMIN+7 waybar 2>/dev/null || true
        ;;
    waybar)
        profile=$(get_profile)
        case "$profile" in
            performance) icon='\uf0e7'; pretty="Performance" ;;
            power-saver) icon='\uf06c'; pretty="Power Saver" ;;
            *)           icon='\uf24e'; pretty="Balanced" ;;
        esac
        printf '{"text":"%s","class":"%s","tooltip":"Power profile: %s"}\n' \
            "$icon" "${profile:-balanced}" "$pretty"
        ;;
    *)
        case "$(get_profile)" in
            performance) printf '\uf0e7\n' ;;
            power-saver) printf '\uf06c\n' ;;
            *)           printf '\uf24e\n' ;;
        esac
        ;;
esac
