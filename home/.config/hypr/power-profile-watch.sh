#!/usr/bin/env bash
# Watch power-profiles-daemon profile changes and show an OSD notification.
# Started once at login; costs a few MiB and only wakes up on changes.

set -uo pipefail

stdbuf -oL -eL dbus-monitor --system \
    "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged'" 2>/dev/null |
awk '
    /"ActiveProfile"/ { want = 1; next }
    want && /variant/ {
        if (match($0, /"[^"]+"/))
            print substr($0, RSTART + 1, RLENGTH - 2)
        want = 0
        fflush()
    }
' |
while read -r profile; do
    case "$profile" in
        performance) pretty="Performance" ;;
        balanced)    pretty="Balanced" ;;
        power-saver) pretty="Power Saver" ;;
        *)           pretty="$profile" ;;
    esac
    notify-send -t 2000 \
        -h string:x-canonical-private-synchronous:power-profile \
        "Power profile: $pretty"
done
