#!/usr/bin/env bash
# Silence uwsm's startup chatter on TTY1 between hyprlogin and Hyprland.
# Redirects uwsm stdout/stderr to ${XDG_RUNTIME_DIR:-/tmp}/uwsm-session.log.
#
# Run with: sudo ./system/install-uwsm-quiet.sh
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run me with sudo." >&2; exit 1; }

wrapper=/usr/local/bin/uwsm-quiet
cat > "$wrapper" <<'EOF'
#!/usr/bin/env bash
log="${XDG_RUNTIME_DIR:-/tmp}/uwsm-session.log"
exec /usr/bin/uwsm "$@" >>"$log" 2>&1
EOF
chmod 0755 "$wrapper"
echo "installed $wrapper"

desktop=/etc/hyprlogin/wayland-sessions/hyprland-uwsm.desktop
if [ -f "$desktop" ]; then
    sed -i 's|^Exec=uwsm |Exec=/usr/local/bin/uwsm-quiet |' "$desktop"
    echo "patched $desktop:"
    grep '^Exec=' "$desktop"
else
    echo "note: $desktop not found"
fi
