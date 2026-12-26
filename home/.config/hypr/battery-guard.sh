#!/usr/bin/env bash
# Battery guard: threshold popups, auto power-saver, aggressive idle, shutdown.
#
#   35%  "getting low" - recommends charging
#   20%  power saver on, dim after 1 min (25%), sleep after 5 min
#   10%  very low warning
#    5%  critical - shuts down (not while charging, so you can plug it in)
#
# Plugging in dismisses the alert, restores the power profile and the normal
# idle timings.
#
# Runs as a systemd user service (battery-guard.service).
# Test: BAT_PATH=/tmp/fakebat ONCE=1 DRY_RUN=1 battery-guard.sh
set -uo pipefail

BAT=${BAT_PATH:-/sys/class/power_supply/BAT0}
STATE="${XDG_RUNTIME_DIR:-/tmp}/battery-guard.state"
LOW_MARKER="${XDG_CACHE_HOME:-$HOME/.cache}/hypridle-low"
INTERVAL=${INTERVAL:-30}
DRY=${DRY_RUN:-0}

declare -A S=()
load_state() {
    S=()
    [ -r "$STATE" ] || return 0
    while IFS='=' read -r k v; do S[$k]=$v; done < "$STATE"
}
save_state() {
    : > "$STATE"
    for k in "${!S[@]}"; do printf '%s=%s\n' "$k" "${S[$k]}" >> "$STATE"; done
}

run() { # run a command, or print it in dry-run
    if [ "$DRY" = 1 ]; then echo "[dry] $*"; else "$@"; fi
}

notify() { # notify <urgency> <summary> <body> -> notification id in S[id]
    local urgency=$1 summary=$2 body=$3 id
    if [ "$DRY" = 1 ]; then
        echo "[dry] notify-send -u $urgency $summary / $body"
        return
    fi
    id=$(notify-send -p -u "$urgency" -a Battery -i battery-caution-symbolic "$summary" "$body" 2>/dev/null)
    [ -n "${id:-}" ] && S[id]=$id
}

dismiss_alert() {
    [ -n "${S[id]:-}" ] && run makoctl dismiss -n "${S[id]}" 2>/dev/null
    S[id]=""
}

set_profile() { # set_profile <profile>
    run powerprofilesctl set "$1"
}

set_idle() { # set_idle low|normal
    local want=$1 have
    if [ "$want" = low ]; then
        run touch "$LOW_MARKER"
    else
        run rm -f "$LOW_MARKER"
    fi
    have=$(systemctl --user is-active hypridle.service 2>/dev/null || true)
    if [ "$have" = active ]; then
        run systemctl --user restart hypridle.service
    fi
}

handle() { # handle <capacity> <status>
    local capacity=$1 status=$2 charging level last
    [ -n "$capacity" ] || return 0
    charging=0
    case "${status,,}" in charging|full|fully-charged|pending-charge) charging=1 ;; esac
    last=${S[level]:-0}

    if [ "$charging" = 1 ]; then
        if [ "${S[charging]:-}" != 1 ]; then
            # Just plugged in: clear the alert and restore everything.
            dismiss_alert
            if [ "${S[level]:-0}" != 0 ]; then
                [ -n "${S[saved_profile]:-}" ] && set_profile "${S[saved_profile]}"
                [ -f "$LOW_MARKER" ] && set_idle normal
                notify normal "Charging - ${capacity}%" "Battery alerts cleared"
            else
                notify low "Charging - ${capacity}%" "Power connected"
            fi
            S[level]=0
            S[saved_profile]=""
        fi
        if { [ "${status,,}" = full ] || [ "${status,,}" = fully-charged ] || [ "$capacity" -ge 100 ]; } && [ "${S[full]:-0}" != 1 ]; then
            notify normal "Battery full - ${capacity}%" "You can unplug the charger"
            S[full]=1
        fi
        S[charging]=1
        save_state
        return 0
    fi

    if [ "${S[charging]:-}" = 1 ]; then
        notify low "Discharging - ${capacity}%" "Charger unplugged"
    fi
    S[charging]=0
    S[full]=0

    if   [ "$capacity" -le 5 ];  then level=5
    elif [ "$capacity" -le 10 ]; then level=10
    elif [ "$capacity" -le 20 ]; then level=20
    elif [ "$capacity" -le 35 ]; then level=35
    else level=0; fi

    # Only act when crossing a new, lower threshold.
    if [ "$level" -gt 0 ] && [ "$level" -lt "$last" ] || { [ "$level" -gt 0 ] && [ "$last" = 0 ]; }; then
        case "$level" in
            35) notify normal "Battery ${capacity}%" "Getting low - recommend charging" ;;
            20) notify normal "Battery low - ${capacity}%" "Power saver on · dim in 1 min · sleep in 5 min"
                S[saved_profile]=$(powerprofilesctl get 2>/dev/null || echo balanced)
                set_profile power-saver
                set_idle low ;;
            10) notify critical "Very low battery - ${capacity}%" "Charge your device now" ;;
            5)  notify critical "Critically low - ${capacity}%" "Shutting down now"
                run sleep 3
                run systemctl poweroff ;;
        esac
        S[level]=$level
    fi
    save_state
}

read_bat() {
    local c s
    c=$(cat "$BAT/capacity" 2>/dev/null) || return 0
    s=$(cat "$BAT/status" 2>/dev/null || echo Unknown)
    handle "$c" "$s"
}

watch_upower() { # event driven: react to BAT0 property changes
    local capacity="" status="" line active=0
    upower --monitor 2>/dev/null | while IFS= read -r line; do
        case "$line" in
            *"device changed:"*)
                case "$line" in *BAT0*) active=1 ;; *) active=0 ;; esac
                continue
                ;;
            *percentage:*)
                [ "$active" = 1 ] || continue
                capacity=${line##* }
                capacity=${capacity%\%}
                ;;
            *"state:"*)
                [ "$active" = 1 ] || continue
                status=${line##* }
                ;;
            *) continue ;;
        esac
        [ -n "$capacity" ] && [ -n "$status" ] && handle "$capacity" "$status"
    done
}

load_state

# upower events when available, tiny polling loop otherwise
if [ "${ONCE:-0}" != 1 ] && command -v upower >/dev/null 2>&1 && upower -e >/dev/null 2>&1; then
    watch_upower
fi

while :; do
    read_bat
    [ "${ONCE:-0}" = 1 ] && break
    sleep "$INTERVAL"
done
