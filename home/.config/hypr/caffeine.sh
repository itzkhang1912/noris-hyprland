#!/usr/bin/env bash
# Notification companion for waybar's idle_inhibitor module (the coffee cup).
# waybar runs this via "on-click" AFTER it has toggled the inhibitor, so we
# just mirror the toggle in a state file and announce the new state.
# Note: state resets at logout; if waybar restarts mid-session it can desync
# (delete $XDG_RUNTIME_DIR/caffeine-on to resync).

set -uo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/caffeine-on"

if [[ -f "$state_file" ]]; then
    rm -f "$state_file"
    notify-send -t 2000 -h string:x-canonical-private-synchronous:caffeine \
        'Caffeine mode: Disabled' 'Idle inhibition disabled'
else
    touch "$state_file"
    notify-send -t 2000 -h string:x-canonical-private-synchronous:caffeine \
        'Caffeine mode: Enabled' 'Idle inhibition enabled'
fi
