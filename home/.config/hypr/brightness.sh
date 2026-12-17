#!/usr/bin/env bash
# Backlight percentage for ironbar.
p=$(brightnessctl -m 2>/dev/null | cut -d, -f4)
printf '%s\n' "${p:-?}"
