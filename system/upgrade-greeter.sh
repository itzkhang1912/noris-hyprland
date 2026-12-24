#!/usr/bin/env bash
# Sync and optionally upgrade the active greetd greeter (hyprlogin or ReGreet).
# Run with sudo when ready:
#
#   sudo ./system/upgrade-greeter.sh                    # apply updated theme/alignment from repo
#   sudo ./system/upgrade-greeter.sh --upgrade          # also upgrade the greeter package via pacman
#   sudo ./system/upgrade-greeter.sh --prune-backups    # keep only the 2 newest .bak-* files in /etc/greetd
#   sudo ./system/upgrade-greeter.sh --from-home        # read from ~/.config instead of this repo's home/.config
set -euo pipefail

UPGRADE=0
PRUNE=0
FROM_HOME=0

for arg in "$@"; do
    case "$arg" in
        --upgrade)       UPGRADE=1 ;;
        --prune-backups) PRUNE=1 ;;
        --from-home)     FROM_HOME=1 ;;
        -h|--help)
            sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

[ "$(id -u)" -eq 0 ] || { echo "Run me with sudo." >&2; exit 1; }

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
user="${SUDO_USER:-$(id -un)}"
home="$(getent passwd "$user" | cut -d: -f6)"
stamp="$(date +%Y%m%d-%H%M%S)"

if ((FROM_HOME)); then
    src_cfg="$home/.config"
else
    src_cfg="$repo_dir/home/.config"
fi

# Detect active greeter from /etc/greetd/config.toml
active="unknown"
if [[ -r /etc/greetd/config.toml ]]; then
    if grep -q 'hyprlogin' /etc/greetd/config.toml; then
        active="hyprlogin"
    elif grep -q 'regreet' /etc/greetd/config.toml; then
        active="regreet"
    fi
fi

echo "Active greeter: $active"
echo "Source configs: $src_cfg"

if ((UPGRADE)); then
    echo
    echo "== Upgrading greeter package(s) =="
    pkgs=()
    pacman -Q hyprlogin >/dev/null 2>&1 && pkgs+=(hyprlogin)
    pacman -Q greetd-regreet >/dev/null 2>&1 && pkgs+=(greetd-regreet)
    if ((${#pkgs[@]})); then
        pacman -S --needed --noconfirm "${pkgs[@]}" || echo "Note: upgrade failed or AUR package requires yay/paru."
    else
        echo "No known greeter package found via pacman."
    fi
fi

if [[ "$active" == "hyprlogin" || -d /etc/hyprlogin ]]; then
    echo
    echo "== Updating hyprlogin config =="
    src="$src_cfg/hyprlogin/hyprlogin.conf"
    if [[ -f "$src" ]]; then
        if [[ -e /etc/hyprlogin/hyprlogin.conf ]]; then
            cp -a /etc/hyprlogin/hyprlogin.conf "/etc/hyprlogin/hyprlogin.conf.bak-$stamp"
            echo "backup: /etc/hyprlogin/hyprlogin.conf.bak-$stamp"
        fi
        install -Dm644 "$src" /etc/hyprlogin/hyprlogin.conf
        if [[ "$user" != "khang" ]]; then
            sed -i "s|sessions:default_user = khang|sessions:default_user = $user|g; s|GREETD_USER:-khang|GREETD_USER:-$user|g" /etc/hyprlogin/hyprlogin.conf
        fi
        echo "installed /etc/hyprlogin/hyprlogin.conf"
    else
        echo "missing $src (skipping hyprlogin)"
    fi
fi

if [[ "$active" == "regreet" || -f /etc/greetd/regreet.css ]]; then
    echo
    echo "== Updating ReGreet theme =="
    for f in regreet.css regreet.toml; do
        src="$src_cfg/greetd/$f"
        [[ -f "$src" ]] || continue
        if [[ -e "/etc/greetd/$f" ]]; then
            cp -a "/etc/greetd/$f" "/etc/greetd/$f.bak-$stamp"
            echo "backup: /etc/greetd/$f.bak-$stamp"
        fi
        install -Dm644 "$src" "/etc/greetd/$f"
        echo "installed /etc/greetd/$f"
    done
    if [[ -d "$src_cfg/greetd/icons" ]]; then
        for svg in "$src_cfg/greetd/icons/"*.svg; do
            [[ -f "$svg" ]] || continue
            install -Dm644 "$svg" "/etc/greetd/icons/$(basename "$svg")"
        done
        echo "synced /etc/greetd/icons/"
    fi
fi

# Sync current user wallpaper if present
if [[ -f "$home/wallpaper.jpg" ]]; then
    if [[ -e /etc/greetd/background.jpg ]]; then
        cp -a /etc/greetd/background.jpg "/etc/greetd/background.jpg.bak-$stamp"
    fi
    install -Dm644 "$home/wallpaper.jpg" /etc/greetd/background.jpg
    echo "synced /etc/greetd/background.jpg from $home/wallpaper.jpg"
fi

# Optionally keep only the 2 newest backups per base file in /etc/greetd
if ((PRUNE)); then
    echo
    echo "== Pruning old backups in /etc/greetd (keeping newest 2 each) =="
    for base in config.toml background.jpg regreet.css regreet.toml; do
        mapfile -t baks < <(find /etc/greetd -maxdepth 1 -name "${base}.bak*" -printf '%T@ %p\n' 2>/dev/null | sort -rn | awk '{print $2}')
        if ((${#baks[@]} > 2)); then
            for old in "${baks[@]:2}"; do
                rm -f "$old"
                echo "removed $old"
            done
        fi
    done
fi

echo
echo "Done. Log out or reboot to preview the updated login screen."
