#!/usr/bin/env bash
# Launch gtklock with a time-of-day greeting baked into the layout.

set -euo pipefail

h=$(date +%H)
if   (( h < 12 )); then greeting="Good morning"
elif (( h < 18 )); then greeting="Good afternoon"
elif (( h < 22 )); then greeting="Good evening"
else                   greeting="Good night"
fi

user=$(id -un)
user="${user^}"

layout="${XDG_RUNTIME_DIR:-/tmp}/gtklock-layout.xml"
sed "s|@GREETING@|$greeting, $user.|" "$HOME/.config/gtklock/layout.xml" > "$layout"

exec gtklock -x "$layout" "$@"
