#!/usr/bin/env bash
# Super+arrow: snap a floating window into halves/quarters, otherwise change focus.
# Usage: move-or-focus.sh left|right|up|down

set -uo pipefail

dir="${1:-}"
case "$dir" in
    left|right|up|down) ;;
    *) exit 1 ;;
esac

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

floating=$(hyprctl activewindow -j 2>/dev/null \
    | grep -oE '"floating"[[:space:]]*:[[:space:]]*(true|false)' \
    | grep -oE '(true|false)$')

if [[ "$floating" == "true" ]]; then
    python "$script_dir/float-snap.py" "$dir"
else
    hyprctl dispatch "hl.dsp.focus({ direction = \"$dir\" })" >/dev/null
fi
