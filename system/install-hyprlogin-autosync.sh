#!/usr/bin/env bash
# Allow passwordless syncing of ~/.config/hyprlogin/hyprlogin.conf and
# ~/wallpaper.jpg into /etc/hyprlogin and /etc/greetd when theme.sh runs.
#
# Run once with: sudo ./system/install-hyprlogin-autosync.sh
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run me with sudo." >&2; exit 1; }

user="${SUDO_USER:-$(id -un)}"
home="$(getent passwd "$user" | cut -d: -f6)"

helper=/usr/local/bin/sync-hyprlogin-theme
cat > "$helper" <<EOF
#!/usr/bin/env bash
set -euo pipefail
src="$home/.config/hyprlogin/hyprlogin.conf"
bg="$home/wallpaper.jpg"
[ -f "\$src" ] && install -Dm644 "\$src" /etc/hyprlogin/hyprlogin.conf
[ -f "\$bg" ] && install -Dm644 "\$bg" /etc/greetd/background.jpg
EOF
chown root:root "$helper"
chmod 0755 "$helper"
echo "installed $helper"

sudoers=/etc/sudoers.d/99-hyprlogin-sync
printf '%s ALL=(root) NOPASSWD: %s\n' "$user" "$helper" > "$sudoers"
chmod 0440 "$sudoers"
visudo -cf "$sudoers"
echo "installed $sudoers"
