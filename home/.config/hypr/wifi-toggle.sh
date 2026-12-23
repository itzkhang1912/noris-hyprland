#!/usr/bin/env bash
# Toggle Wi-Fi (used by the waybar network module).
if [[ "$(nmcli radio wifi)" == "enabled" ]]; then
    nmcli radio wifi off
else
    nmcli radio wifi on
fi
