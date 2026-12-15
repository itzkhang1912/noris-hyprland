#!/usr/bin/env bash
#
# Noris dotfiles installer
#
# Copies the configs in home/ into $HOME, backing up anything it would
# overwrite. Absolute paths from the author's machine (/home/khang) are
# rewritten to your $HOME.
#
# Usage:
#   ./install.sh            install
#   ./install.sh --dry-run  show what would happen
#
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
DRY=0
[[ "${1:-}" == "--dry-run" ]] && DRY=1

log() { printf '%s\n' "$*"; }

copy_one() {
    local src="$1"
    local rel="${src#"$DOTFILES/home/"}"
    local dst="$HOME/$rel"

    mkdir -p "$(dirname "$dst")"

    if (( DRY )); then
        log "would    $rel"
        return
    fi

    if [[ -e "$dst" ]] && ! cmp -s "$src" "$dst"; then
        mkdir -p "$BACKUP/$(dirname "$rel")"
        cp -a "$dst" "$BACKUP/$rel"
        log "backup   $rel"
    fi

    if grep -Iq '^' "$src"; then
        sed "s|/home/khang|$HOME|g" "$src" > "$dst"
    else
        cp -a "$src" "$dst"
    fi
    log "install  $rel"
}

while IFS= read -r -d '' file; do
    copy_one "$file"
done < <(find "$DOTFILES/home" -type f -print0 | sort -z)

if (( ! DRY )); then
    find "$HOME/.config/hypr" "$HOME/.config/gtklock" -name '*.sh' -exec chmod +x {} + 2>/dev/null || true

    # Wallpaper-derived assets (both are optional: the themes have fallbacks).
    if [[ -f "$HOME/wallpaper.jpg" ]] && command -v ffmpeg >/dev/null 2>&1; then
        ffmpeg -y -loglevel error -i "$HOME/wallpaper.jpg" \
            -vf "gblur=sigma=30,eq=brightness=-0.12:saturation=0.85" \
            -q:v 3 "$HOME/.config/gtklock/background-blur.jpg" || true
        log "created  .config/gtklock/background-blur.jpg"
    fi
    if [[ -f "$HOME/wallpaper.jpg" && -d "$HOME/.config/sddm/themes/noris-greeter" ]]; then
        cp "$HOME/wallpaper.jpg" "$HOME/.config/sddm/themes/noris-greeter/background.jpg"
        log "created  .config/sddm/themes/noris-greeter/background.jpg"
    fi
fi

cat <<'EOF'

Done. Remaining manual steps:

  packages      install what you need from packages.txt
  wallpaper     put one at ~/wallpaper.jpg (used by Hyprland, hyprlock, gtklock, SDDM)
  fonts         ttf-jetbrains-mono-nerd + Dancing Script
  SDDM theme    sudo cp -r ~/.config/sddm/themes/noris-greeter /usr/share/sddm/themes/
                sudo mkdir -p /etc/sddm.conf.d
                sudo tee /etc/sddm.conf.d/20-theme.conf <<'CONF'
                [Theme]
                Current=noris-greeter
                CursorTheme=breeze_cursors
                CursorSize=24
                Font=JetBrainsMono Nerd Font
                CONF
  lid switch    see system/logind-lid.conf (stops suspend on lid close)
  Qt apps       install qt6ct and set QT_QPA_PLATFORMTHEME=qt6ct if you drop Plasma

Backups of overwritten files are in:
EOF
log "  $BACKUP"
