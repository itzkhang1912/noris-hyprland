#!/usr/bin/env bash
# shellcheck disable=SC2154  # globals are provided by install.sh
# Package selection and installation helpers (sourced by install.sh).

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
        sudo -v || { warn "sudo authentication failed - skipping package installation"; return 1; }
    fi
    if ((${#repo[@]})); then
        log "install  ${#repo[@]} package(s), one pacman transaction"
        sudo pacman -S --needed "${repo[@]}" || { warn "pacman failed"; return 1; }
    fi
    if ((${#aur[@]})); then
        # Resolve an AUR helper; offer to bootstrap one if missing.
        if command -v yay >/dev/null 2>&1; then
            helper=yay
        elif command -v paru >/dev/null 2>&1; then
            helper=paru
        else
            helper=""
            if ((DEFAULTS)); then
                log "skip     ${#aur[@]} AUR package(s) (no yay/paru; pass --defaults with a helper installed)"
            else
                printf '\nAUR packages need an AUR helper. Bootstrap one now?\n'
                printf '  1) paru-bin (recommended, prebuilt)\n'
                printf '  2) yay-bin  (prebuilt)\n'
                printf '  0) Skip AUR packages\n'
                local aur_ans=""
                read -rp 'Choose [1]: ' aur_ans || aur_ans=0
                aur_ans="${aur_ans:-1}"
                local bootstrap=""
                case "$aur_ans" in
                    1) bootstrap=paru-bin ;;
                    2) bootstrap=yay-bin ;;
                    *) bootstrap="" ;;
                esac
                if [[ -n "$bootstrap" ]]; then
                    log "bootstrap $bootstrap (needs base-devel, git)"
                    sudo pacman -S --needed --noconfirm base-devel git || { warn "failed to install bootstrap prerequisites"; bootstrap=""; }
                    if [[ -n "$bootstrap" ]]; then
                        local tmpdir
                        tmpdir="$(mktemp -d)"
                        if git clone "https://aur.archlinux.org/${bootstrap}.git" "$tmpdir/$bootstrap"; then
                            if (cd "$tmpdir/$bootstrap" && makepkg -si --noconfirm); then
                                if command -v "${bootstrap%-bin}" >/dev/null 2>&1; then
                                    helper="${bootstrap%-bin}"
                                    ok "installed $helper"
                                fi
                            else
                                warn "failed to build $bootstrap"
                            fi
                        else
                            warn "failed to clone $bootstrap from AUR"
                        fi
                        rm -rf "$tmpdir"
                    fi
                fi
            fi
        fi

        if [[ -n "$helper" ]]; then
            log "install  ${#aur[@]} AUR package(s) with $helper"
            "$helper" -S --needed "${aur[@]}" || { warn "$helper failed"; return 1; }
        else
            warn "Skipping ${#aur[@]} AUR package(s) (no AUR helper): ${aur[*]}"
        fi
    fi
    if ((${#other[@]})); then
        case "$DISTRO" in
            debian) log "install  ${#other[@]} package(s) with apt";  sudo apt-get install "${other[@]}" || { warn "apt-get failed"; return 1; } ;;
            fedora) log "install  ${#other[@]} package(s) with dnf";  sudo dnf install "${other[@]}"    || { warn "dnf failed"; return 1; } ;;
            void)   log "install  ${#other[@]} package(s) with xbps"; sudo xbps-install "${other[@]}"  || { warn "xbps-install failed"; return 1; } ;;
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
        owner_ok "$pkg" || continue      # package belongs to a component you skipped
        pkgs+=("$pkg")
    done
    ((${#pkgs[@]})) || return 0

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

