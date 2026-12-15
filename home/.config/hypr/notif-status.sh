#!/usr/bin/env bash
# Waybar notification indicator for mako.

if makoctl mode 2>/dev/null | grep -q 'do-not-disturb'; then
    printf '{"text":"󰂛","class":"dnd","tooltip":"Do Not Disturb: ON"}\n'
else
    printf '{"text":"󰂚","class":"none","tooltip":"Notifications"}\n'
fi
