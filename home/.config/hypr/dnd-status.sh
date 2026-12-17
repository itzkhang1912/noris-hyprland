#!/usr/bin/env bash
# Mako do-not-disturb indicator for ironbar.
if makoctl mode 2>/dev/null | grep -q 'do-not-disturb'; then
    printf '󰂛\n'
else
    printf '󰂚\n'
fi
