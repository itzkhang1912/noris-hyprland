#!/usr/bin/env bash
# Volume / mic / brightness OSD via mako notifications.
# Usage: osd.sh volume-up|volume-down|volume-mute|mic-mute|brightness-up|brightness-down

set -uo pipefail

case "${1:-}" in
    volume-up)       wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    volume-down)     wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    volume-mute)     wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    mic-mute)        wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle ;;
    brightness-up)   brightnessctl set 5%+ ;;
    brightness-down) brightnessctl set 5%- ;;
    *) echo "unknown action: ${1:-}" >&2; exit 1 ;;
esac

# notify <sync-id> <percent> <icon> <summary> <body>
notify() {
    notify-send -t 2000 \
        -h string:x-canonical-private-synchronous:"$1" \
        -h int:value:"$2" \
        -i "$3" "$4" "$5"
}

case "$1" in
    volume-*)
        out="$(wpctl get-volume @DEFAULT_AUDIO_SINK@)"
        vol="${out#Volume: }"; vol="${vol%% *}"
        pct="$(awk -v v="$vol" 'BEGIN { printf "%d", v * 100 + 0.5 }')"
        if [[ "$out" == *MUTED* ]]; then
            notify volume "$pct" audio-volume-muted "Volume" "Muted"
        else
            notify volume "$pct" audio-volume-high "Volume" "${pct}%"
        fi
        ;;
    mic-mute)
        if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED; then
            notify mic 0 audio-input-microphone-muted "Microphone" "Muted"
        else
            notify mic 100 audio-input-microphone "Microphone" "Unmuted"
        fi
        ;;
    brightness-*)
        pct="$(brightnessctl -m | awk -F, '{ gsub(/%/, "", $4); print $4 }')"
        notify brightness "$pct" display-brightness "Brightness" "${pct}%"
        ;;
esac
