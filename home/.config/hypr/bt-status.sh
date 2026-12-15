#!/usr/bin/env bash
if bluetoothctl show | grep -q "Powered: yes"; then
    connected=$(bluetoothctl devices Connected | cut -d' ' -f3- | paste -sd', ' -)
    if [[ -n "$connected" ]]; then
        tooltip="Bluetooth: Enabled\nConnected device: ${connected//\"/\\\"}"
    else
        tooltip="Bluetooth: Enabled\nNo device connected"
    fi
    printf '{"text":"","class":"on","tooltip":"%s"}\n' "$tooltip"
else
    printf '{"text":"","class":"off","tooltip":"Bluetooth: Disabled"}\n'
fi
