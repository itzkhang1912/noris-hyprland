#!/usr/bin/env bash
# Power profile indicator / cycler for ironbar.
case "${1:-}" in
    cycle)
        case "$(powerprofilesctl get 2>/dev/null)" in
            performance) powerprofilesctl set balanced ;;
            balanced)    powerprofilesctl set power-saver ;;
            *)           powerprofilesctl set performance ;;
        esac
        ;;
    *)
        case "$(powerprofilesctl get 2>/dev/null)" in
            performance) printf 'Perf\n' ;;
            power-saver) printf 'Saver\n' ;;
            *)           printf 'Bal\n' ;;
        esac
        ;;
esac
