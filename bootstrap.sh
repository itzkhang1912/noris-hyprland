#!/usr/bin/env bash
# Noris bootstrap - get a fresh Arch install ready for install.sh.
#
# Usage (fresh Arch base/live ISO):
#   ./bootstrap.sh [install.sh options]
#   curl -fsSL https://raw.githubusercontent.com/itzkhang1912/noris-hyprland/main/bootstrap.sh | bash -s -- [options]
#
# What it does:
#   1. verifies this is Arch (install.sh supports other distros manually)
#   2. installs git + base-devel (and sudo if missing) so AUR helpers can build
#   3. clones noris-hyprland to ~/dotfiles if it is not already checked out
#   4. runs ./install.sh with the arguments you passed
set -euo pipefail

REPO_URL="${NORIS_REPO_URL:-https://github.com/itzkhang1912/noris-hyprland.git}"
REPO_DIR="${NORIS_DIR:-$HOME/dotfiles}"

log() { printf '%s\n' "$*"; }
warn() { printf '! %s\n' "$*" >&2; }
die() { printf 'x %s\n' "$*" >&2; exit 1; }

if [[ "$(id -u)" -eq 0 ]]; then
    die "Run bootstrap as your normal user (it calls sudo/su only for pacman)."
fi

if [[ ! -r /etc/os-release ]]; then
    die "cannot read /etc/os-release"
fi
# shellcheck disable=SC1091
. /etc/os-release
if [[ "${ID:-}" != "arch" && "${ID_LIKE:-}" != *arch* ]]; then
    die "Noris bootstrap expects Arch Linux (detected: ${PRETTY_NAME:-unknown}). Run install.sh manually for other distros."
fi

if [[ -e /run/archiso ]]; then
    warn "live ISO detected - configure networking first (iwctl for Wi-Fi)."
    warn "install.sh installs into the running system; from the ISO, install Arch first."
fi

as_root() {
    if command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        # Minimal Arch base can lack sudo; fall back to su for pacman only.
        local cmd_q
        printf -v cmd_q '%q ' "$@"
        su -c "$cmd_q"
    fi
}

missing=0
command -v git >/dev/null 2>&1 || missing=1
pacman -Qq base-devel >/dev/null 2>&1 || missing=1
command -v sudo >/dev/null 2>&1 || missing=1

if ((missing)); then
    log "== installing prerequisites (git, base-devel, sudo) =="
    as_root pacman -S --needed --noconfirm git base-devel sudo
fi

if ! command -v sudo >/dev/null 2>&1; then
    die "sudo is still missing; install it and make sure your user can use it (wheel group)."
fi
if ! sudo -v; then
    warn "sudo asked for a password; if your user is not in wheel: su -c 'usermod -aG wheel $USER'"
    die "cannot use sudo non-interactively - fix sudoers for your user and rerun bootstrap."
fi

# Where is the repo? If this script is being run from a checkout, use it;
# when piped from curl, clone the repo.
script_dir=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [[ -n "$script_dir" && -f "$script_dir/install.sh" ]]; then
    repo="$script_dir"
    log "== using existing checkout: $repo =="
else
    repo="$REPO_DIR"
    if [[ -d "$repo/.git" ]]; then
        log "== updating existing checkout: $repo =="
        git -C "$repo" pull --ff-only || warn "git pull failed; using the checkout as-is"
    else
        log "== cloning $REPO_URL -> $repo =="
        mkdir -p "$(dirname "$repo")"
        git clone "$REPO_URL" "$repo"
    fi
fi

if [[ ! -x "$repo/install.sh" ]]; then
    log "== making installer executable =="
    chmod +x "$repo/install.sh" "$repo"/lib/*.sh "$repo"/system/*.sh 2>/dev/null || true
fi

log "== starting Noris installer =="
exec "$repo/install.sh" "$@"
