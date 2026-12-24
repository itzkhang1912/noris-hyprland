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

# Install everything that was queued in one batched run: a single sudo
# prompt, one pacman transaction and one AUR transaction instead of a
# prompt and a transaction per package.
install_packages() {
    local p helper=""
    local -a repo=() aur=() other=()

    for p in "${PKGS[@]}"; do
        if pkg_installed "$p"; then
            log "have     $p"
            continue
        fi
        case "$DISTRO" in
            arch)
                if pacman -Si "$p" >/dev/null 2>&1; then
                    repo+=("$p")
                elif command -v yay >/dev/null 2>&1 && yay -Si "$p" >/dev/null 2>&1; then
                    aur+=("$p")
                elif command -v paru >/dev/null 2>&1 && paru -Si "$p" >/dev/null 2>&1; then
                    aur+=("$p")
                else
                    log "skip     $p (not in repo or AUR)"
                fi
                ;;
            debian|fedora|void)
                other+=("$p")
                ;;
            *)
                log "skip     $p (unsupported distro)"
                ;;
        esac
    done

    ((${#repo[@]} + ${#aur[@]} + ${#other[@]})) || return 0

    log ""
    if ((${#repo[@]})) || ((${#other[@]})); then
        log "sudo     one prompt covers everything below"
        sudo -v
    fi
    if ((${#repo[@]})); then
        log "install  ${#repo[@]} package(s), one pacman transaction"
        sudo pacman -S --needed "${repo[@]}"
    fi
    if ((${#aur[@]})); then
        if command -v yay >/dev/null 2>&1; then
            helper=yay
        elif command -v paru >/dev/null 2>&1; then
            helper=paru
        fi
        log "install  ${#aur[@]} AUR package(s) with $helper"
        "$helper" -S --needed "${aur[@]}"
    fi
    if ((${#other[@]})); then
        case "$DISTRO" in
            debian) log "install  ${#other[@]} package(s) with apt";  sudo apt-get install "${other[@]}" ;;
            fedora) log "install  ${#other[@]} package(s) with dnf";  sudo dnf install "${other[@]}" ;;
            void)   log "install  ${#other[@]} package(s) with xbps"; sudo xbps-install "${other[@]}" ;;
        esac
    fi
}

cat_items() {
    local cat="$1"
    [[ -r "$DEPS_FILE" ]] || return 0
    awk -F'|' -v c="$cat" '!/^#/ && NF >= 5 && $1 == c { print $2"|"$3"|"$4"|"$5 }' "$DEPS_FILE"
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
    local line group pkg cmd label first
    for line in "$@"; do
        IFS='|' read -r group pkg cmd label <<< "$line"
        # Entries like the editors ship no command field - fall back to the
        # package name so `command -v` can still find them.
        [[ -n "$cmd" ]] || cmd="$pkg"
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
        taskmanager) printf 'taskManager' ;;
        *)           printf '%s' "$1" ;;
    esac
}

choose_one() {
    local key="$1" title="$2"
    local -a lines=()
    mapfile -t lines < <(cat_items "$key")
    ((${#lines[@]})) || return 0

    printf '\n── %s ──\n' "$title"
    local i=1 line group pkg cmd label mark last_group=""
    for line in "${lines[@]}"; do
        IFS='|' read -r group pkg cmd label <<< "$line"
        # Headings come from the group column (Chromium-based, GUI, TUI, ...).
        if [[ -n "$group" && "$group" != "$last_group" ]]; then
            printf '    %s\n' "$group"
            last_group="$group"
        fi
        mark=""
        pkg_installed "$pkg" && mark="  [installed]"
        printf '  %2d) %-26s %s%s\n' "$i" "$label" "$pkg" "$mark"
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
        IFS='|' read -r group pkg cmd label <<< "${lines[$((ans - 1))]}"
        [[ -n "$cmd" ]] || cmd="$pkg"
        APPS["$(vars_key "$key")"]="$(resolve_cmd "$cmd")"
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
    local line group pkg cmd label
    for line in "${lines[@]}"; do
        IFS='|' read -r group pkg cmd label <<< "$line"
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
        choose_one taskmanager   "Task manager"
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
        install_packages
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

# Escape a string used on the right-hand side of a sed s/// replacement, so a
# $HOME containing &, \ or the | delimiter cannot corrupt the rewrite.
sed_repl_escape() {
    printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

# Print a source file as it would be installed: text files get the author's
# /home/khang path rewritten to this machine's $HOME, everything else is
# copied byte for byte.
render_src() {
    if grep -Iq '^' "$1" && grep -q '/home/khang' "$1"; then
        sed "s|/home/khang|$(sed_repl_escape "$HOME")|g" "$1"
    else
        cat "$1"
    fi
}

# A staged file left behind by an interrupted run is cleaned up on exit.
STAGED=""
cleanup_staged() {
    if [[ -n "$STAGED" && -e "$STAGED" ]]; then
        rm -f "$STAGED"
    fi
}
trap cleanup_staged EXIT

copy_one() {
    local src="$1"
    local rel="${src#"$DOTFILES/home/"}"
    local dst="$HOME/$rel"

    # Compare against the content we would actually write, so the path
    # rewrite does not make the same file look changed on every re-run.
    if [[ -e "$dst" ]] && cmp -s <(render_src "$src") "$dst"; then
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
                if ((DRY)); then
                    # A dry run must not block on a question about a change
                    # it is not going to make - report and use the default.
                    log "would ask $rel (default: backup+replace)"
                    a=""
                else
                    read -rp "  $rel exists - [k]eep / [b]ackup+replace / [r]eplace? " a || a=b
                fi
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

    mkdir -p "$(dirname "$dst")"

    # Stage next to the target and move it into place: a crash mid-write must
    # never leave a truncated config, and chmod --reference keeps the
    # executable bit (a bare `sed > dst` recreates every script as 0644,
    # which broke ~/.local/bin and the rofi/cmd-polkit scripts on fresh
    # installs).
    STAGED="${dst}.tmp.$$"
    if ! render_src "$src" > "$STAGED"; then
        log "error    $rel (could not be written)"
        return 1
    fi
    chmod --reference="$src" "$STAGED"
    mv -f "$STAGED" "$dst"
    STAGED=""
    log "install  $rel"
}

while IFS= read -r -d '' file; do
    copy_one "$file"
done < <(find "$DOTFILES/home" -type f -print0 | sort -z)

# Write the chosen apps to ~/.config/hypr/apps.conf: one small file that is
# shell-sourceable (rofi misc menu, cheatsheet) and is read by
# modules/vars.lua, so every consumer sees the same choices. Keys nobody
# picked this run keep the value already in the file.
patch_apps() {
    ((DRY)) && return 0
    local f="$HOME/.config/hypr/apps.conf"
    local -a order=(terminal browser fileManager editor taskManager)
    local -A cur=()
    local line k v

    if [[ -r "$f" ]]; then
        while IFS= read -r line; do
            [[ "$line" =~ ^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]] || continue
            k="${BASH_REMATCH[1]}"
            v="${BASH_REMATCH[2]}"
            v="${v#\"}"; v="${v%\"}"
            v="${v#\'}"; v="${v%\'}"
            cur["$k"]="$v"
        done < "$f"
    fi

    for k in "${order[@]}"; do
        if [[ -n "${APPS[$k]:-}" ]]; then
            cur["$k"]="${APPS[$k]}"
        fi
    done

    ((${#cur[@]})) || return 0

    {
        printf '# App choices - written by install.sh, safe to edit by hand.\n'
        printf '# Read by modules/vars.lua (Hyprland) and by the shell scripts.\n'
        for k in "${order[@]}"; do
            if [[ -n "${cur[$k]:-}" ]]; then
                printf '%s="%s"\n' "$k" "${cur[$k]}"
            fi
        done
    } > "$f"
    log "apps     $f"
}
patch_apps

if ((!DRY)); then
    find "$HOME/.config/hypr" "$HOME/.config/gtklock" "$HOME/.config/greetd" -name '*.sh' -exec chmod +x {} + 2>/dev/null || true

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
