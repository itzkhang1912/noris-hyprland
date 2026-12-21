#!/usr/bin/env bash
# Install the matugen-generated ReGreet theme into /etc/greetd, so the login
# screen follows the wallpaper palette.
#
# Run as root:  sudo ./install-greeter-theme.sh
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run me with sudo." >&2; exit 1; }

user=${SUDO_USER:-$(id -un)}
home=$(getent passwd "$user" | cut -d: -f6)
src="$home/.config/greetd"
dst=/etc/greetd
stamp=$(date +%Y%m%d-%H%M%S)

[ -f "$src/regreet.css" ] || { echo "missing $src/regreet.css" >&2; exit 1; }

for f in regreet.css regreet.toml background.jpg; do
    if [ -e "$dst/$f" ]; then
        cp -a "$dst/$f" "$dst/$f.bak-$stamp"
        echo "backup: $dst/$f.bak-$stamp"
    fi
    install -Dm644 "$src/$f" "$dst/$f" 2>/dev/null || true
done

# background.jpg is optional
if [ ! -f "$src/background.jpg" ] && [ ! -f "$dst/background.jpg" ]; then
    echo "note: no background.jpg, the greeter will use its solid color"
fi

echo "Installed $src/regreet.{css,toml} -> $dst/"
echo "Log out (or reboot) to see it on the login screen."
