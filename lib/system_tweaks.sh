#!/usr/bin/env bash
# shellcheck disable=SC2154  # globals are provided by install.sh
# Optional post-install system tweaks menu (sourced by install.sh).

system_tweaks_menu() {
    ((DRY)) && return 0
    ((DEFAULTS)) && return 0
    [[ -t 0 ]] || return 0

    banner "System tweaks (optional)"
    printf 'These are root-level helpers in system/. Nothing runs unless you pick one.\n'
    local -a labels=(
        "Silent boot/login/shutdown (systemd-boot + greetd)"
        "Apply performance tweaks (low-RAM tuning)"
        "Install hyprlogin greeter config/theme"
        "Install ReGreet theme"
        "Install greeter cursor/GTK fixes"
        "Enable hyprlogin theme auto-sync"
        "Install quiet uwsm wrapper"
        "Upgrade/sync active greeter"
    )
    local -a scripts=(
        "system/install-silent-boot.sh"
        "system/apply-performance-tweaks.sh"
        "system/install-hyprlogin.sh"
        "system/install-greeter-theme.sh"
        "system/install-greeter-fixes.sh"
        "system/install-hyprlogin-autosync.sh"
        "system/install-uwsm-quiet.sh"
        "system/upgrade-greeter.sh"
    )
    local -a notes=(
        "supports --dry-run preview"
        "supports --with-boot"
        "needs sudo; backs up /etc/greetd config"
        "needs sudo"
        "needs sudo"
        "needs sudo"
        "needs sudo"
        "supports --upgrade/--prune-backups/--from-home"
    )

    while true; do
        local i
        for i in "${!labels[@]}"; do
            printf '  %d) %s\n' "$((i+1))" "${labels[$i]}"
            printf '     %s%s%s\n' "$C_DIM" "${notes[$i]}  (${scripts[$i]})" "$C_RST"
        done
        printf '  0) Done\n'
        local pick=""
        read -rp 'Pick a tweak [0]: ' pick || pick=0
        pick="${pick:-0}"
        [[ "$pick" == "0" ]] && break
        if [[ "$pick" =~ ^[0-9]+$ ]] && ((pick >= 1 && pick <= ${#scripts[@]})); then
            local s="$DOTFILES/${scripts[$((pick-1))]}"
            if [[ ! -x "$s" ]]; then
                warn "not found or not executable: $s"
                continue
            fi
            local action=""
            read -rp '  [r]un / [p]review --dry-run (if supported) / [c]ancel? [c]: ' action || action=c
            case "${action:-c}" in
                p|P)
                    if "$s" --help 2>&1 | grep -q -- '--dry-run'; then
                        sudo "$s" --dry-run || warn "preview failed: $s"
                    else
                        warn "this script does not advertise --dry-run; showing help instead"
                        "$s" --help 2>&1 || true
                    fi
                    ;;
                r|R)
                    sudo "$s" || warn "script failed: $s"
                    ;;
                *) ;;
            esac
        else
            warn "unknown choice: $pick"
        fi
    done
}

