#!/usr/bin/env bash
# Switch the login manager from cage+ReGreet to hyprlogin (Hyprland greeter).
#
# Installs:
#   /etc/greetd/config.toml              (backed up first)
#   /etc/hyprlogin/hyprland-greeter.lua  (us keyboard, Bibata cursor)
#   /etc/hyprlogin/hyprlogin.conf       (matugen-generated theme)
#
# Run as root:  sudo ./install-hyprlogin.sh
# Fallback:     sudo cp /etc/greetd/config.toml.bak-<stamp> /etc/greetd/config.toml && reboot
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run me with sudo." >&2; exit 1; }

user=${SUDO_USER:-$(id -un)}
home=$(getent passwd "$user" | cut -d: -f6)
stamp=$(date +%Y%m%d-%H%M%S)

echo "== greetd =="
conf=/etc/greetd/config.toml
if [ -e "$conf" ]; then
    cp -a "$conf" "$conf.bak-$stamp"
    echo "backup: $conf.bak-$stamp"
else
    echo "no existing $conf to back up"
fi
cat > "$conf" <<'EOF'
[terminal]
vt = 1

[default_session]
# Output goes to a log instead of the console.
command = "sh -c 'exec start-hyprland -- --config /etc/hyprlogin/hyprland-greeter.lua >>/tmp/hyprlogin-greeter.log 2>&1'"
user = "greeter"
EOF

echo "== greeter Hyprland config =="
mkdir -p /etc/hyprlogin
lua=/etc/hyprlogin/hyprland-greeter.lua
if [ -e "$lua" ]; then
    cp -a "$lua" "$lua.bak-$stamp"
fi
cat > "$lua" <<'EOF'
-- Hyprland config for the hyprlogin greeter session.
hl.on("hyprland.start", function()
    hl.exec_cmd("hyprlogin")
end)

-- Same cursor as the desktop (Bibata is an Xcursor theme).
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")

hl.config({
    cursor = { enable_hyprcursor = false },
})

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

hl.config({
    input = {
        kb_layout = "us",
    },
})
EOF

echo "== session list =="
sessions=/etc/hyprlogin/wayland-sessions
mkdir -p "$sessions"
cp -f /usr/share/wayland-sessions/*.desktop "$sessions/" 2>/dev/null || true
if [ -f "$home/.local/share/wayland-sessions/hyprland.desktop" ]; then
    cp -f "$home/.local/share/wayland-sessions/hyprland.desktop" "$sessions/"
    echo "installed the quiet Hyprland session"
fi

echo "== greeter theme =="
theme="$home/.config/hyprlogin/hyprlogin.conf"
[ -f "$theme" ] || { echo "missing $theme (run matugen/theme.sh first)" >&2; exit 1; }
if [ -e /etc/hyprlogin/hyprlogin.conf ]; then
    cp -a /etc/hyprlogin/hyprlogin.conf "/etc/hyprlogin/hyprlogin.conf.bak-$stamp"
fi
install -Dm644 "$theme" /etc/hyprlogin/hyprlogin.conf
# Replace the repo's default user (and any placeholder) with the real one.
sed -i \
    -e "s|sessions:default_user = khang|sessions:default_user = $user|g" \
    -e "s|sessions:default_user = {{USER_NAME}}|sessions:default_user = $user|g" \
    -e "s|GREETD_USER:-khang|GREETD_USER:-$user|g" \
    -e "s|GREETD_USER:-{{USER_NAME}}|GREETD_USER:-$user|g" \
    /etc/hyprlogin/hyprlogin.conf

if [ -f "$home/.config/greetd/background.jpg" ]; then
    if [ -e /etc/greetd/background.jpg ]; then
        cp -a /etc/greetd/background.jpg "/etc/greetd/background.jpg.bak-$stamp"
    fi
    install -Dm644 "$home/.config/greetd/background.jpg" /etc/greetd/background.jpg
    echo "synced the login wallpaper"
fi

echo
echo "Done. Reboot to log in through hyprlogin."
echo "Fallback: sudo cp $conf.bak-$stamp $conf && reboot"
