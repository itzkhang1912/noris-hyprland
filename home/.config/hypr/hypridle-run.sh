#!/usr/bin/env bash
# Start hypridle with the low-battery profile when battery-guard.sh asks for it.
low="${XDG_CACHE_HOME:-$HOME/.cache}/hypridle-low"
conf="$HOME/.config/hypr/hypridle.conf"
[ -f "$low" ] && conf="$HOME/.config/hypr/hypridle-low.conf"
exec hypridle -c "$conf"
