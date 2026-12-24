#!/usr/bin/env bash
# Quick keybind reference. Open with SUPER + /.

set -uo pipefail
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$script_dir/ui.sh"

# App choices written by install.sh, so the sheet names what is really bound.
apps_conf="$script_dir/apps.conf"
[ -r "$apps_conf" ] && . "$apps_conf"
short() { basename "${1##* }"; }   # "foot -e nvim" -> nvim, "kitty" -> kitty

term=$(short "${terminal:-foot}")
brw=$(short "${browser:-helium-browser}")
fm=$(short "${fileManager:-thunar}")
ed=$(short "${editor:-nvim}")
tm=$(short "${taskManager:-resources}")

list=$(
    cat <<EOF
── Apps ─────────────────────────────
SUPER + T                Terminal ($term)
SUPER + B                Browser ($brw)
SUPER + E                File manager ($fm)
SUPER + SHIFT + E        Edit Hyprland config ($ed)
CTRL + SHIFT + ESC       Task manager ($tm)
SUPER + A                App launcher (sidebar)
TAP Super                Toggle the launcher
SUPER + /                This cheatsheet
── Windows ──────────────────────────
SUPER + Q                Close window
SUPER + F                Toggle floating
SUPER + J                Toggle split (dwindle)
SUPER + F11              Fullscreen
SUPER + ←/→/↑/↓          Focus, or snap a floating window
SUPER + ALT + ←/→/↑/↓    Resize window
SUPER + SHIFT + ALT + arrows   Swap window
SUPER + LMB / RMB drag   Move / resize
── Workspaces ───────────────────────
SUPER + 1..0             Go to workspace
SUPER + SHIFT + 1..0     Move window to workspace
SUPER + CTRL + ←/→       Previous / next workspace
SUPER + SHIFT + CTRL + ←/→    Move window to prev/next workspace
── Actions ──────────────────────────
SUPER + L                Lock (hyprlock)
SUPER + M                Power menu (wlogout)
SUPER + V                Clipboard history
SUPER + .                Emoji picker
SUPER + SHIFT + S        Screenshot region
SUPER + SHIFT + T        Wallpaper / theme picker
SUPER + SPACE            Toggle keyboard language (fcitx5)
── Media ────────────────────────────
XF86 volume / brightness keys
XF86 play / next / prev
EOF
)

if [ "${1:-}" = "--print" ]; then
    printf '%s\n' "$list"
    exit 0
fi

printf '%s\n' "$list" | ui_pick 'Keys' 20 60 1 'Filter keybinds…'
