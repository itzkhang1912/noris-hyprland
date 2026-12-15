#!/usr/bin/env bash
# Pick a wallpaper, regenerate the palette and reload the themed parts.
#
#   theme.sh                 fuzzel picker
#   theme.sh IMAGE           use IMAGE
#   theme.sh IMAGE --no-apply  only regenerate colors
#
# Wallpapers are searched in ~/wallpapers, ~/Pictures and ~/wallpaper.jpg.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
apply=1
img=""

for arg in "$@"; do
    case "$arg" in
        --no-apply) apply=0 ;;
        *) img="$arg" ;;
    esac
done

if [[ -z "$img" ]]; then
    mapfile -t imgs < <(
        {
            [[ -f "$HOME/wallpaper.jpg" ]] && echo "$HOME/wallpaper.jpg"
            find "$HOME/wallpapers" "$HOME/Pictures" -maxdepth 2 -type f \
                \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null
        } | awk '!seen[$0]++'
    )
    ((${#imgs[@]})) || { notify-send "Theme" "No images found. Put some in ~/wallpapers"; exit 1; }
    img=$(printf '%s\n' "${imgs[@]}" | fuzzel --dmenu --prompt 'Theme  ' \
        --placeholder 'Pick a wallpaper…' --lines 10 --width 60) || exit 0
fi

[[ -f "$img" ]] || { notify-send "Theme" "Not a file: $img"; exit 1; }

if command -v wallust >/dev/null 2>&1; then
    wallust run "$img"
elif command -v matugen >/dev/null 2>&1; then
    matugen image "$img"
else
    python "$script_dir/palette.py" "$img"
fi

if (( apply )); then
    if [[ "$(readlink -f "$img")" != "$(readlink -f "$HOME/wallpaper.jpg")" ]]; then
        cp -f "$img" "$HOME/wallpaper.jpg"
    fi

    pkill -x swaybg 2>/dev/null || true
    setsid swaybg -i "$HOME/wallpaper.jpg" -m fill >/dev/null 2>&1 &

    hyprctl reload >/dev/null
    if pidof kitty >/dev/null; then kill -SIGUSR1 "$(pidof kitty)"; fi

    # Keep the gtklock blur in sync with the new wallpaper.
    if command -v ffmpeg >/dev/null 2>&1 && [[ -d "$HOME/.config/gtklock" ]]; then
        ffmpeg -y -loglevel error -i "$HOME/wallpaper.jpg" \
            -vf "gblur=sigma=30,eq=brightness=-0.12:saturation=0.85" \
            -q:v 3 "$HOME/.config/gtklock/background-blur.jpg" || true
    fi

    notify-send -i "$HOME/wallpaper.jpg" "Theme updated" "$(basename "$img")"
fi
