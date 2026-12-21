# Own dotfiles

My Arch + Hyprland setup on an HP EliteBook 820 G3, themed around
**Catppuccin Mocha** with a custom **Own Greeter** for SDDM.

```
.
├── home/                  # everything that goes into $HOME
│   ├── .bashrc
│   ├── .config/
│   │   ├── hypr/          # Hyprland (Lua config), hypridle, hyprlock, theme.sh, helper scripts
│   │   ├── matugen/       # wallpaper → palette templates (Hyprland, waybar, mako, foot, rofi, hyprlock, wlogout)
│   │   ├── cmd-polkit/    # rofi polkit authentication prompt
│   │   ├── foot/          # terminal
│   │   ├── rofi/          # launcher + dmenu pickers
│   │   ├── waybar/        # status bar
│   │   ├── ironbar/       # alternative bar
│   │   ├── mako/          # notifications
│   │   ├── wlogout/       # power menu
│   │   ├── gtklock/       # alternative locker (CSS + custom layout)
│   │   ├── greetd/        # ReGreet login theme (Catppuccin, script clock)
│   │   ├── sddm/themes/own-greeter/  # login theme (Qt6 QML)
│   │   ├── gtk-3.0/ gtk-4.0/
│   │   ├── fastfetch/
│   │   └── starship.toml
│   └── .local/share/emoji.txt
├── system/logind-lid.conf # optional: don't suspend on lid close
├── deps/                  # per-distro package lists for install.sh
│   └── arch.txt
└── install.sh
```

## Install

```bash
git clone https://github.com/itzkhang1912/hyprland-dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run   # see what it would do
./install.sh
```

`install.sh` is interactive and is **Arch-focused**: it ships an Arch package
list and only the Arch path is tested. It copies `home/` into `$HOME`, rewrites
the author's `/home/khang` paths to your own home, and optionally installs
packages first.

You choose:

- browser, terminal, file manager and text editor (or keep what you have)
- archive tools and the base desktop packages (yes/no)
- what to do with existing config files: backup+replace (default), keep yours,
  replace, or ask per file

Flags: `--dry-run`, `--no-packages`, `--keep-existing`, `--defaults`,
`--distro=NAME`, `--help`.

Package lists live in `deps/arch.txt` as `category|package|command|label`.
The installer still understands other distro names if you add
`deps/<distro>.txt` yourself, but only Arch ships here.

## After installing

- Put a wallpaper at `~/wallpaper.jpg` (used by Hyprland, hyprlock, gtklock and
  the SDDM theme). It is not included in the repo.
- Install the fonts if your distro doesn't have them: JetBrains Mono Nerd Font
  and Dancing Script.
- Install the SDDM theme (see the comment at the bottom of `install.sh`).
- If you use greetd + ReGreet, run `~/.config/greetd/install.sh` to copy the
  themed config into `/etc/greetd` (it backs up the old one first).
- Optional: `system/logind-lid.conf` if you don't want the laptop to suspend
  when the lid closes.
- If you remove Plasma: `qt6ct` is installed by the base package list and
  `QT_QPA_PLATFORMTHEME=qt6ct` is set in `env.lua`.

## Theming

`Super+Shift+T` picks a wallpaper with rofi, regenerates the palette and
reloads Hyprland and the wallpaper.

- Put images in `~/wallpapers` (also checks `~/Pictures` and `~/wallpaper.jpg`).
- The first entry, **Add wallpaper…**, opens a file chooser and copies the
  chosen image into `~/wallpapers`.
- With **matugen** installed (`sudo pacman -S matugen`), it uses the Material
  You templates in `.config/matugen/templates/` to recolor the whole desktop:
  Hyprland borders (`modules/colors.lua`), waybar, mako, foot, the rofi
  palette, hyprlock and wlogout.
- Otherwise it falls back to ImageMagick, which only recolors the Hyprland
  borders with a simpler palette.
- The chosen image is copied to `~/wallpaper.jpg`, so autostart and the SDDM
  theme pick it up. The lock screen uses `~/wallpaper-lock.jpg` and only follows
  with `theme.sh --sync-lock`.

Hyprland reads its border colors from `modules/colors.lua`, so the switch is
live without restarting anything (theme.sh also reloads waybar and mako).
foot, rofi, hyprlock and wlogout pick the new palette up on their next launch.

## What is not included

Browser profiles, session data, caches, keyrings, SSH/GPG keys, the wallpaper,
the SDDM background, fonts and preview images. `.gitignore` blocks the common
ones anyway.

The only data file included is `.local/share/emoji.txt`, the emoji list used by
the rofi emoji picker.

## Key pieces

- **Hyprland** is configured in Lua (`hyprland.lua` + `modules/`), including
  Catppuccin colors, animations, rules and scripts for OSD, screenshots and
  clipboard history.
- **Own Greeter** (`own-greeter`) is a Qt6 SDDM theme with a script-font
  greeting, clock, session pills, power buttons and a show-password toggle.
- **rofi** is the launcher/picker (wofi is the fallback). `Super+A` - or tapping
  Super alone - opens a two-panel launcher with Apps / Clip / Emoji / Keybinds /
  Power modes in `themes/sidebar.rasi`; `Super+/`, `Super+V` and `Super+.` jump
  straight to a mode.
- **hyprlock** is the daily driver; **gtklock** is themed as an alternative.

## Credits

- [Catppuccin](https://github.com/catppuccin) for the palette
- [Dancing Script](https://fonts.google.com/specimen/Dancing+Script) (SIL OFL)
- [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts)
- The Hyprland, waybar, rofi, mako and SDDM communities
