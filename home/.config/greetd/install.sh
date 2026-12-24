#!/usr/bin/env bash
# Apply the staged ReGreet theme to /etc/greetd. This is the only part that
# needs sudo - run it yourself when you are ready.
set -euo pipefail

src="${1:-$HOME/.config/greetd}"
stamp="$(date +%Y%m%d-%H%M%S)"

# Follow the current wallpaper if theme.sh has set one, else the staged copy.
bg=""
if [ -f "$HOME/wallpaper.jpg" ]; then
    bg="$HOME/wallpaper.jpg"
elif [ -f "$src/background.jpg" ]; then
    bg="$src/background.jpg"
fi

sudo cp -a /etc/greetd "/etc/greetd.bak.$stamp"
sudo install -Dm644 "$src/regreet.toml"      /etc/greetd/regreet.toml
sudo install -Dm644 "$src/regreet.css"       /etc/greetd/regreet.css
if [ -n "$bg" ]; then
    sudo install -Dm644 "$bg"                /etc/greetd/background.jpg
else
    echo "No wallpaper.jpg or background.jpg - keeping the current background."
fi
sudo install -Dm644 "$src/icons/reboot.svg"  /etc/greetd/icons/reboot.svg
sudo install -Dm644 "$src/icons/poweroff.svg" /etc/greetd/icons/poweroff.svg

echo "Installed from $src"
echo "Backup: /etc/greetd.bak.$stamp"
