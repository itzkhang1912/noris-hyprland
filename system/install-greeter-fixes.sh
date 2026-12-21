#!/usr/bin/env bash
# Fix the oversized cursor on the greetd/ReGreet login screen.
#
# Why: the greeter runs as the `greeter` user (home: /), so it has no GTK
# settings, and nothing in its environment sets XCURSOR_SIZE. ReGreet only
# sets the cursor *theme name*, and GTK's cursor size default is
# "0 = use default", which ends up oversized under cage.
#
# Run as root:  sudo ./install-greeter-fixes.sh
# Undo:         restore the .bak-<timestamp> files listed at the end.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run me with sudo." >&2; exit 1; }
stamp=$(date +%Y%m%d-%H%M%S)

# 1) GTK4 defaults for every user without their own settings (the greeter).
gtk=/etc/gtk-4.0/settings.ini
mkdir -p /etc/gtk-4.0
if [ -e "$gtk" ]; then
    cp -a "$gtk" "$gtk.bak-$stamp"
    echo "backup: $gtk.bak-$stamp"
fi
cat > "$gtk" <<'EOF'
[Settings]
gtk-cursor-theme-name=Adwaita
gtk-cursor-theme-size=24
EOF
echo "wrote $gtk"

# 2) cage itself should use the same cursor theme and size.
conf=/etc/greetd/config.toml
cp -a "$conf" "$conf.bak-$stamp"
echo "backup: $conf.bak-$stamp"

python3 - "$conf" <<'PY'
import sys

path = sys.argv[1]
text = open(path).read()

old = 'command = "cage -s -- regreet"'
new = 'command = "sh -c \'XCURSOR_THEME=Adwaita XCURSOR_SIZE=24 exec cage -s -- regreet\'"'

if new in text:
    print("already patched")
elif old in text:
    open(path, "w").write(text.replace(old, new))
    print("patched", path)
else:
    sys.exit("unexpected command line in %s - edit it manually: %s" % (path, new))
PY

echo
echo "Done. Reboot (or log out) and the login cursor should be normal sized."
echo "Restore with: sudo cp -a <file>.bak-$stamp <file>"
