#!/usr/bin/env bash
#
# Own dotfiles installer
#
# Copies home/ into $HOME (optionally installing selected packages first)
# and works on Arch, Debian/Ubuntu/Kali, Fedora and Void.
#
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

DRY=0
NO_PKGS=0
DEFAULTS=0
KEEP_EXISTING=0
FORCED_DISTRO=""

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

  --dry-run         show what would happen, change nothing
  --no-packages     only copy configs, skip the package menus
  --keep-existing   keep existing config files, only add missing ones
  --defaults        non-interactive: keep current apps, default extras
  --distro=NAME     force a distro: arch, debian, fedora, void
  -h, --help        this help
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run)       DRY=1 ;;
        --no-packages)   NO_PKGS=1 ;;
        --keep-existing) KEEP_EXISTING=1 ;;
        --defaults)      DEFAULTS=1 ;;
        --distro=*)      FORCED_DISTRO="${arg#*=}" ;;
        --distro)        echo "use --distro=NAME" >&2; exit 1 ;;
        -h|--help)       usage; exit 0 ;;
        *)               echo "unknown option: $arg" >&2; usage >&2; exit 1 ;;
    esac
done

log() { printf '%s\n' "$*"; }

# ---------------------------------------------------------------- distro

detect_distro() {
    if [[ -n "$FORCED_DISTRO" ]]; then
        printf '%s' "$FORCED_DISTRO"
        return
    fi
    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        local ids="${ID:-} ${ID_LIKE:-}"
        case "$ids" in
            *arch*)             printf 'arch' ;;
            *debian*|*ubuntu*)  printf 'debian' ;;
            *fedora*)           printf 'fedora' ;;
            *void*)             printf 'void' ;;
            *)                  printf 'unknown' ;;
        esac
    else
        printf 'unknown'
    fi
}

DISTRO="$(detect_distro)"
DEPS_FILE="$DOTFILES/deps/$DISTRO.txt"

# ---------------------------------------------------------------- packages

declare -a PKGS=()
declare -A APPS=()

pkg_installed() {
    local p="$1"
    case "$DISTRO" in
        arch)   pacman -Qq "$p" >/dev/null 2>&1 ;;
        debian) command -v dpkg >/dev/null && dpkg -s "$p" >/dev/null 2>&1 ;;
        fedora) command -v rpm  >/dev/null && rpm -q "$p"   >/dev/null 2>&1 ;;
        void)   command -v xbps-query >/dev/null && xbps-query -R "$p" >/dev/null 2>&1 ;;
        *)      return 1 ;;
    esac
}

add_pkg() {
    local p="$1" x
    for x in "${PKGS[@]}"; do
        [[ "$x" == "$p" ]] && return 0
    done
    PKGS+=("$p")
}

install_pkg() {
    local p="$1"
    if pkg_installed "$p"; then
        log "have     $p"
        return 0
    fi
    case "$DISTRO" in
        arch)
            if pacman -Si "$p" >/dev/null 2>&1; then
                log "install  $p (repo)"
                sudo pacman -S --needed "$p"
            elif command -v yay >/dev/null 2>&1 && yay -Si "$p" >/dev/null 2>&1; then
                log "install  $p (AUR)"
                yay -S --needed "$p"
            elif command -v paru >/dev/null 2>&1 && paru -Si "$p" >/dev/null 2>&1; then
                log "install  $p (AUR)"
                paru -S --needed "$p"
            else
                log "skip     $p (not in repo or AUR)"
            fi
            ;;
        debian)
            log "install  $p (apt)"
            sudo apt-get install "$p"
            ;;
        fedora)
            log "install  $p (dnf)"
            sudo dnf install "$p"
            ;;
        void)
            log "install  $p (xbps)"
            sudo xbps-install "$p"
            ;;
        *)
            log "skip     $p (unsupported distro)"
            ;;
    esac
}

cat_items() {
    local cat="$1"
    [[ -r "$DEPS_FILE" ]] || return 0
    awk -F'|' -v c="$cat" '!/^#/ && NF >= 3 && $1 == c { print $2"|"$3"|"$4 }' "$DEPS_FILE"
}

resolve_cmd() {
    local cmd="$1"
    if [[ "$cmd" == tui:* ]]; then
        local app="${cmd#tui:}"
        local term="${APPS[terminal]:-}"
        if [[ -z "$term" ]]; then
            if command -v foot >/dev/null 2>&1; then term=foot
            else term=xterm
            fi
        fi
        printf '%s -e %s' "$term" "$app"
    else
        printf '%s' "$cmd"
    fi
}

detect_cmd() {
    local line pkg cmd label first
    for line in "$@"; do
        IFS='|' read -r pkg cmd label <<< "$line"
        [[ -n "$cmd" ]] || continue
        first="$cmd"
        [[ "$first" == tui:* ]] && first="${first#tui:}"
        first="${first%% *}"
        if command -v "$first" >/dev/null 2>&1; then
            resolve_cmd "$cmd"
            return 0
        fi
    done
    return 1
}

vars_key() {
    case "$1" in
        filemanager) printf 'fileManager' ;;
        *)           printf '%s' "$1" ;;
    esac
}

choose_one() {
    local key="$1" title="$2"
    local -a lines=()
    mapfile -t lines < <(cat_items "$key")
    ((${#lines[@]})) || return 0

    printf '\n── %s ──\n' "$title"
    local i=1 line pkg cmd label mark
    for line in "${lines[@]}"; do
        IFS='|' read -r pkg cmd label <<< "$line"
        mark=""
        pkg_installed "$pkg" && mark="  [installed]"
        printf '  %2d) %-24s %s%s\n' "$i" "$label" "$pkg" "$mark"
        i=$((i + 1))
    done
    printf '   0) Keep the current one\n'

    local ans=0
    if ((DEFAULTS)); then
        printf '  Choose [0]: 0\n'
    else
        read -rp '  Choose [0]: ' ans || ans=0
    fi
    ans="${ans:-0}"

    if [[ "$ans" =~ ^[0-9]+$ ]] && ((ans >= 1 && ans <= ${#lines[@]})); then
        IFS='|' read -r pkg cmd label <<< "${lines[$((ans - 1))]}"
        if [[ -n "$cmd" ]]; then APPS["$(vars_key "$key")"]="$(resolve_cmd "$cmd")"; fi
        if ! pkg_installed "$pkg"; then add_pkg "$pkg"; fi
    else
        local found
        found="$(detect_cmd "${lines[@]}")" || found=""
        if [[ -n "$found" ]]; then APPS["$(vars_key "$key")"]="$found"; fi
    fi
    local vk
    vk="$(vars_key "$key")"
    if [[ -n "${APPS[$vk]:-}" ]]; then
        log "choose   $vk = ${APPS[$vk]}"
    fi
    return 0
}

choose_extra() {
    local cat="$1" title="$2" def="$3"
    local -a lines=()
    mapfile -t lines < <(cat_items "$cat")
    ((${#lines[@]})) || return 0

    local -a pkgs=()
    local line pkg cmd label
    for line in "${lines[@]}"; do
        IFS='|' read -r pkg cmd label <<< "$line"
        pkgs+=("$pkg")
    done

    printf '\n── %s ──\n' "$title"
    printf '  %s\n' "${pkgs[*]}"

    local ans="$def"
    if ((DEFAULTS)); then
        printf '  Install? [%s] %s\n' "$def" "$def"
    else
        read -rp "  Install? [$def] " ans || ans="$def"
    fi
    ans="${ans:-$def}"

    if [[ "$ans" =~ ^[Yy] ]]; then
        for pkg in "${pkgs[@]}"; do
            add_pkg "$pkg"
        done
    fi
}

# ---------------------------------------------------------------- selection

if ((!NO_PKGS)); then
    if [[ "$DISTRO" == "unknown" ]]; then
        log "Unknown distro - skipping package selection (configs still install)."
    elif [[ ! -r "$DEPS_FILE" ]]; then
        log "No deps file for '$DISTRO' - skipping package selection."
    else
        log "Package selection for: $DISTRO  ($DEPS_FILE)"
        log "Enter keeps the default; 0 keeps what you already have."
        choose_one browser       "Browser"
        choose_one terminal      "Terminal"
        choose_one filemanager   "File manager"
        choose_one editor        "Text editor"
        choose_extra archive     "Archive tools (recommended)" y
        choose_extra base        "Base desktop packages" n
    fi
fi

if ((${#PKGS[@]})); then
    if ((DRY)); then
        log ""
        log "Would install: ${PKGS[*]}"
    else
        log ""
        for p in "${PKGS[@]}"; do
            install_pkg "$p"
        done
    fi
fi

# ---------------------------------------------------------------- configs

MODE=backup
has_existing() {
    local f
    while IFS= read -r -d '' f; do
        [[ -e "$HOME/${f#"$DOTFILES/home/"}" ]] && return 0
    done < <(find "$DOTFILES/home" -type f -print0)
    return 1
}

if ((KEEP_EXISTING)); then
    MODE=keep
elif has_existing; then
    if ((DEFAULTS)); then
        MODE=backup
    else
        printf '\nExisting config files found.\n'
        printf '  1) Backup and replace (default)\n'
        printf '  2) Keep mine, only add missing\n'
        printf '  3) Replace without backup\n'
        printf '  4) Ask for each file\n'
        read -rp 'Choose [1]: ' m || m=1
        case "${m:-1}" in
            2) MODE=keep ;;
            3) MODE=replace ;;
            4) MODE=ask ;;
            *) MODE=backup ;;
        esac
    fi
fi

copy_one() {
    local src="$1"
    local rel="${src#"$DOTFILES/home/"}"
    local dst="$HOME/$rel"

    mkdir -p "$(dirname "$dst")"

    if [[ -e "$dst" ]] && cmp -s "$src" "$dst"; then
        log "same     $rel"
        return 0
    fi

    local action=""
    if [[ -e "$dst" ]]; then
        case "$MODE" in
            keep)    log "keep     $rel"; return 0 ;;
            replace) action=replace ;;
            ask)
                local a
                read -rp "  $rel exists - [k]eep / [b]ackup+replace / [r]eplace? " a || a=b
                case "${a:-b}" in
                    k|K) log "keep     $rel"; return 0 ;;
                    r|R) action=replace ;;
                    *)   action=backup ;;
                esac
                ;;
            *)       action=backup ;;
        esac

        if [[ "$action" == backup ]]; then
            if ((DRY)); then
                log "would backup $rel"
            else
                mkdir -p "$BACKUP/$(dirname "$rel")"
                cp -a "$dst" "$BACKUP/$rel"
                log "backup   $rel"
            fi
        fi
    fi

    if ((DRY)); then
        log "would    $rel"
        return 0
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

patch_vars() {
    ((DRY)) && return 0
    local f="$HOME/.config/hypr/modules/vars.lua"
    [[ -f "$f" ]] || return 0
    local key val
    for key in browser terminal fileManager; do
        val="${APPS[$key]:-}"
        [[ -n "$val" ]] || continue
        sed -i -E "s|^([[:space:]]*$key[[:space:]]*=[[:space:]]*).*|\1\"$val\",|" "$f"
        log "set      $key = $val"
    done
}
patch_vars

if ((!DRY)); then
    find "$HOME/.config/hypr" "$HOME/.config/gtklock" "$HOME/.config/greetd" -name '*.sh' -exec chmod +x {} + 2>/dev/null || true

    # Lock screen avatar (hyprlock reads ~/.face.icon): seed a generic one.
    if [[ ! -f "$HOME/.face.icon" && -f "$HOME/.config/hypr/assets/avatar-default.png" ]]; then
        cp "$HOME/.config/hypr/assets/avatar-default.png" "$HOME/.face.icon"
        log "created  .face.icon (default avatar)"
    fi

    # Default wallpaper set (shipped in home/wallpaper): w1 is the default.
    if [[ ! -f "$HOME/wallpaper.jpg" && -f "$HOME/wallpaper/w1.jpg" ]]; then
        cp "$HOME/wallpaper/w1.jpg" "$HOME/wallpaper.jpg"
        log "created  wallpaper.jpg (default: wallpaper/w1.jpg)"
    fi
    if [[ -f "$HOME/wallpaper.jpg" && ! -f "$HOME/wallpaper-lock.jpg" ]]; then
        cp "$HOME/wallpaper.jpg" "$HOME/wallpaper-lock.jpg"
        log "created  wallpaper-lock.jpg"
    fi
    if [[ -f "$HOME/wallpaper-lock.jpg" ]] && command -v ffmpeg >/dev/null 2>&1; then
        ffmpeg -y -loglevel error -i "$HOME/wallpaper-lock.jpg" \
            -vf "gblur=sigma=30,eq=brightness=-0.12:saturation=0.85" \
            -q:v 3 "$HOME/.config/gtklock/background-blur.jpg" || true
        log "created  .config/gtklock/background-blur.jpg"
    fi
    if [[ -x "$HOME/.config/greetd/install.sh" && -d /etc/greetd ]]; then
        if ((DEFAULTS)); then
            log "greeter  run ~/.config/greetd/install.sh to apply the ReGreet theme"
        else
            greet_ans=""
            read -rp 'Apply the ReGreet theme to /etc/greetd now (needs sudo)? [y/N] ' greet_ans || greet_ans=""
            if [[ "$greet_ans" =~ ^[Yy] ]]; then
                "$HOME/.config/greetd/install.sh"
            else
                log "greeter  skipped - run ~/.config/greetd/install.sh later"
            fi
        fi
    fi
fi

if ((!DRY)); then
    cat <<EOF

Done.

  wallpaper   put one at ~/wallpaper.jpg
  greeter     ~/.config/greetd/install.sh applies the ReGreet theme to /etc/greetd
  lid switch  see system/logind-lid.conf (optional)
  backups     ${BACKUP}

EOF
fi
