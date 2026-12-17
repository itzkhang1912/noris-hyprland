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
            performance) printf '\uf0e7\n' ;;
            power-saver) printf '\uf06c\n' ;;
            *)           printf '\uf24e\n' ;;
        esac
        ;;
esac
