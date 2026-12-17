#!/usr/bin/env bash
# Toggle the Bluetooth adapter via its D-Bus property (faster than bluetoothctl).
path=$(busctl tree org.bluez 2>/dev/null | grep -oE '/org/bluez/hci[0-9]+' | head -1)
[[ -n "$path" ]] || exit 0
if busctl get-property org.bluez "$path" org.bluez.Adapter1 Powered 2>/dev/null | grep -q 'b true'; then
    busctl set-property org.bluez "$path" org.bluez.Adapter1 Powered b false
    msg="Bluetooth off"
else
    busctl set-property org.bluez "$path" org.bluez.Adapter1 Powered b true
    msg="Bluetooth on"
fi
( sleep 1; notify-send -h string:x-canonical-private-synchronous:bluetooth -i bluetooth "Bluetooth" "$msg" ) &
