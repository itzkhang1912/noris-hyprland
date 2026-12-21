#!/usr/bin/env bash
# Caffeine (idle inhibitor) for waybar's custom/caffeine module.
#
# Single source of truth: the hypridle user service.
#   hypridle active   -> caffeine OFF (normal dim/lock/suspend)
#   hypridle stopped  -> caffeine ON  (nothing idles, for videos/calls)
#
#   caffeine.sh status   JSON for waybar (text + class + tooltip)
#   caffeine.sh toggle   flip the state, notify, refresh waybar

set -uo pipefail

unit=hypridle.service
idle_active() { systemctl --user is-active --quiet "$unit"; }

case "${1:-status}" in
    toggle)
        if idle_active; then
            systemctl --user stop "$unit"
            notify-send -t 2000 -h string:x-canonical-private-synchronous:caffeine \
                'Caffeine mode: Enabled' 'Idle inhibition enabled'
        else
            systemctl --user start "$unit"
            notify-send -t 2000 -h string:x-canonical-private-synchronous:caffeine \
                'Caffeine mode: Disabled' 'Idle inhibition disabled'
        fi
        pkill -SIGRTMIN+9 waybar 2>/dev/null || true
        ;;
    *)
        if idle_active; then
            printf '{"text":"\U000f06ca","class":"off","tooltip":"Caffeine mode: Disabled"}\n'
        else
            printf '{"text":"\U000f0176","class":"on","tooltip":"Caffeine mode: Enabled"}\n'
        fi
        ;;
esac
