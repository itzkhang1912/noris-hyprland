#!/usr/bin/env bash
# Start the polkit authentication agent with the best available UI:
#   rofi-polkit-agent (AUR) if installed - it is a rofi frontend for cmd-polkit,
#   otherwise our own cmd-polkit + rofi script.
#
# Install rofi-polkit-agent with:  yay -S rofi-polkit-agent
# It is picked up automatically the next time this service starts.

if command -v rofi-polkit-agent >/dev/null 2>&1; then
    exec rofi-polkit-agent
fi

exec cmd-polkit-agent -s -c "$HOME/.config/cmd-polkit/rofi.sh"
