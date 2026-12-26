#!/usr/bin/env bash
# Launch gtklock with a hyprlock-like greeting.

hour=$(date +%H)
if [ "$hour" -lt 12 ]; then
  greeting="Good morning"
elif [ "$hour" -lt 18 ]; then
  greeting="Good afternoon"
elif [ "$hour" -lt 22 ]; then
  greeting="Good evening"
else
  greeting="Good night"
fi

user="${USER:-$(id -un)}"
user="${user^}"

layout="${XDG_RUNTIME_DIR:-/tmp}/gtklock-layout.xml"
sed "s|@GREETING@|$greeting, $user.|" "$HOME/.config/gtklock/layout.xml" > "$layout"

exec gtklock -c "$HOME/.config/gtklock/config.ini" -x "$layout" "$@"
