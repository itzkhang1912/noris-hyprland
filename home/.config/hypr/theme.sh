#!/usr/bin/env bash
# Pick a wallpaper, regenerate the palette and reload the themed parts.
#
#   theme.sh                    GTK carousel picker (desktop only)
#   theme.sh --rofi             use the rofi thumbnail grid instead
#   theme.sh IMAGE              use IMAGE (desktop only)
#   theme.sh --sync-lock        also update the lock screen wallpaper
#   theme.sh IMAGE --no-apply   only regenerate colors
#
# The desktop wallpaper is ~/wallpaper.jpg. The lock screen uses
# ~/wallpaper-lock.jpg so changing the desktop theme doesn't change it.
# Wallpapers are searched in ~/wallpaper, ~/wallpapers, ~/Pictures and ~/wallpaper.jpg.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$script_dir/ui.sh"
apply=1
sync_lock=0
rofi_grid=0
img=""

for arg in "$@"; do
    case "$arg" in
        --no-apply)  apply=0 ;;
        --sync-lock) sync_lock=1 ;;
        --rofi)      rofi_grid=1 ;;
        *)           img="$arg" ;;
    esac
done

add_entry="＋  Add wallpaper"
remove_current_entry="−  Remove current wallpaper"
remove_all_entry="✕  Remove all wallpapers"

if [[ -z "$img" ]]; then
    # GTK carousel by default (theme.sh --rofi for the rofi grid).
    if [[ $rofi_grid -eq 0 && -x "$script_dir/wallpaper-carousel.py" ]]; then
        exec "$script_dir/wallpaper-carousel.py"
    fi

    while :; do
        mapfile -t imgs < <(
            find "$HOME/wallpaper" "$HOME/wallpapers" "$HOME/Pictures" -maxdepth 2 -type f \
                \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null \
                | sort -u
        )
        # Nothing yet? Offer the currently applied wallpaper.
        if [[ ${#imgs[@]} -eq 0 && -f "$HOME/wallpaper.jpg" ]]; then
            imgs=("$HOME/wallpaper.jpg")
        fi

        if command -v rofi >/dev/null 2>&1; then
            # Horizontal thumbnail strip - its own rofi UI (themes/wallpaper.rasi).
            sel=$(
                {
                    printf '%s\0display\x1f%s\x1ficon\x1flist-add-symbolic\n' "$add_entry" "$add_entry"
                    printf '%s\0display\x1f%s\x1ficon\x1fuser-trash-symbolic\n' "$remove_current_entry" "$remove_current_entry"
                    printf '%s\0display\x1f%s\x1ficon\x1fedit-delete-symbolic\n' "$remove_all_entry" "$remove_all_entry"
                    for f in "${imgs[@]}"; do
                        printf '%s\0display\x1f%s\x1ficon\x1f%s\n' "$f" "$(basename "$f")" "$f"
                    done
                } | rofi -dmenu -show-icons -theme wallpaper -wayland-layer overlay
            ) || exit 0
        else
            sel=$(printf '%s\n' "$add_entry" "$remove_current_entry" "$remove_all_entry" "${imgs[@]}" \
                | ui_pick 'Theme' 10 60 0 'Pick a wallpaper…') || exit 0
        fi

        case "$sel" in
            "$add_entry")
                picked=$(python "$script_dir/pick-file.py") || continue
                [[ -n "$picked" ]] || continue

                mkdir -p "$HOME/wallpapers"
                base=$(basename "$picked")
                stem="${base%.*}"
                ext="${base##*.}"
                dest="$HOME/wallpapers/$base"
                n=1
                while [[ -e "$dest" ]] && ! cmp -s "$picked" "$dest"; do
                    dest="$HOME/wallpapers/${stem}-${n}.${ext}"
                    n=$((n + 1))
                done
                [[ -e "$dest" ]] || cp -- "$picked" "$dest"
                img="$dest"
                break
                ;;
            "$remove_current_entry")
                cur=$(cat "$HOME/.cache/current-wallpaper" 2>/dev/null || true)
                if [[ -n "$cur" && -f "$cur" && "$cur" == "$HOME/wallpapers/"* ]]; then
                    gio trash "$cur" && notify-send "Wallpaper" "Removed $(basename "$cur")"
                else
                    notify-send "Wallpaper" "Current wallpaper is not a file in ~/wallpapers"
                fi
                continue
                ;;
            "$remove_all_entry")
                find "$HOME/wallpapers" -maxdepth 1 -type f \
                    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
                    -exec gio trash {} + 2>/dev/null || true
                notify-send "Wallpaper" "All wallpapers moved to trash"
                continue
                ;;
            "")
                exit 0
                ;;
            *)
                img="$sel"
                break
                ;;
        esac
    done
fi

[[ -f "$img" ]] || { notify-send "Theme" "Not a file: $img"; exit 1; }

if command -v matugen >/dev/null 2>&1; then
    # Adaptive palette: monochrome for neutral images, their hue otherwise.
    "$script_dir/matugen-apply.sh" "$img"
else
    # Fallback: only recolors Hyprland borders. Install matugen to theme
    # waybar, mako, foot, rofi, hyprlock and wlogout too.
    python "$script_dir/palette.py" "$img"
fi

if (( apply )); then
    lock="$HOME/wallpaper-lock.jpg"

    # Apply it: the source stays where it is, we only remember its path so
    # "Remove current" knows what to remove. No archive copies.
    cur_wall="$HOME/wallpaper.jpg"
    if [[ "$(readlink -f "$img")" != "$(readlink -f "$cur_wall")" ]]; then
        cp -f "$img" "$cur_wall"
    fi
    printf '%s\n' "$img" > "$HOME/.cache/current-wallpaper"

    # Frosted header for the rofi launcher (blurred wallpaper).
    if command -v magick >/dev/null 2>&1; then
        magick "$HOME/wallpaper.jpg" -resize 1000x -blur 0x16 \
            "$HOME/.cache/rofi-header.jpg" 2>/dev/null || true
    elif command -v convert >/dev/null 2>&1; then
        convert "$HOME/wallpaper.jpg" -resize 1000x -blur 0x16 \
            "$HOME/.cache/rofi-header.jpg" 2>/dev/null || true
    fi

    # Seed the lock wallpaper once; only update it when asked.
    [[ -f "$lock" ]] || cp -f "$HOME/wallpaper.jpg" "$lock"
    if (( sync_lock )); then
        cp -f "$HOME/wallpaper.jpg" "$lock"
    fi

    pkill -x swaybg 2>/dev/null || true
    setsid swaybg -i "$HOME/wallpaper.jpg" -m fill >/dev/null 2>&1 &

    hyprctl reload >/dev/null

    # Re-apply the generated palettes to the running apps.
    # (foot, rofi, hyprlock and wlogout pick theirs up on next launch.)
    pkill -SIGUSR2 waybar 2>/dev/null || true
    makoctl reload 2>/dev/null || true

    # gtklock blur follows the lock wallpaper, not the desktop one.
    if [[ -f "$lock" ]] && command -v ffmpeg >/dev/null 2>&1 && [[ -d "$HOME/.config/gtklock" ]]; then
        if (( sync_lock )) || [[ ! -f "$HOME/.config/gtklock/background-blur.jpg" ]]; then
            ffmpeg -y -loglevel error -i "$lock" \
                -vf "gblur=sigma=30,eq=brightness=-0.12:saturation=0.85" \
                -q:v 3 "$HOME/.config/gtklock/background-blur.jpg" || true
        fi
    fi

    # Tell the user if /etc/hyprlogin/hyprlogin.conf is out of sync
    if [[ -r /etc/hyprlogin/hyprlogin.conf ]] \
        && ! cmp -s "$HOME/.config/hyprlogin/hyprlogin.conf" /etc/hyprlogin/hyprlogin.conf; then
        if [[ -x /usr/local/bin/sync-hyprlogin-theme ]] && sudo -n /usr/local/bin/sync-hyprlogin-theme 2>/dev/null; then
            :
        else
            (
                action=$(notify-send -t 6000 -i dialog-information -A "default=Copy command" \
                    "Login screen" "Palette changed - click to copy the update command") || action=""
                if [[ "$action" = default ]]; then
                    printf 'sudo %s/dotfiles/system/upgrade-greeter.sh --from-home --prune-backups' "$HOME" | wl-copy
                    notify-send -t 1500 -a Clipboard "Command copied" "Paste it in a terminal"
                fi
            ) &
        fi
    fi

    notify-send -i "$HOME/wallpaper.jpg" "Theme updated" "$(basename "$img")"
fi
