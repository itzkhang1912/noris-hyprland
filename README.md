# noris-hyprland

My Arch + Hyprland setup on an HP EliteBook 820 G3. The palette comes from
**matugen** (Material You, generated from the wallpaper) and drives every
themed app, the rofi sidebar launcher and the **hyprlogin** login screen.

<!-- Add screenshots to docs/ (e.g. docs/preview.png) and uncomment:
![Desktop preview](docs/preview.png)
-->

```
.
├── home/                  # everything that goes into $HOME
│   ├── .bashrc
│   ├── .config/
│   │   ├── hypr/          # Hyprland (Lua config), hypridle, hyprlock, theme.sh, wallpaper carousel, helpers
│   │   ├── matugen/       # wallpaper → palette templates for everything themed
│   │   ├── rofi/          # sidebar launcher, modes (apps/clipboard/emoji/keybinds/misc/power) + themes
│   │   ├── cmd-polkit/    # rofi polkit authentication prompt
│   │   ├── waybar/        # status bar
│   │   ├── mako/          # notifications
│   │   ├── foot/          # terminal
│   │   ├── hyprlogin/     # login-screen theme (Hyprland greeter)
│   │   ├── greetd/        # ReGreet config/theme + helper installer
│   │   ├── gtklock/       # alternative locker
│   │   ├── wlogout/       # power menu
│   │   ├── gtk-3.0/ gtk-4.0/ qt6ct/   # colour overrides for GTK/Qt apps
│   │   ├── fastfetch/
│   │   └── starship.toml
│   ├── .local/share/emoji.txt
│   ├── .local/share/fonts/   # Dancing Script (lock/greeter font)
│   └── wallpaper/         # default wallpaper set (w1 is the default)
├── docs/                  # preview screenshots for this README (*.png allowed by .gitignore)
├── system/                # root-only helpers (greeter install/upgrade, performance tweaks, ...)
├── deps/                  # package lists + component manifest for install.sh
│   ├── arch.txt           #   category|group|package|command|label
│   └── components.txt     #   key|label|paths|base-packages
└── install.sh
```

## Install

```bash
git clone https://github.com/itzkhang1912/noris-hyprland.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run   # see what it would do
./install.sh
```

`install.sh` is interactive and is **Arch-focused**: it ships an Arch package
list and only the Arch path is tested. It copies `home/` into `$HOME`, rewrites
the author's `/home/khang` paths to your own home, and optionally installs
packages first.

### Install modes

The first menu decides how much you take:

- **Full setup** - every component plus the base package list: the default
  setup.
- **Custom** - pick only the components you want (waybar without rofi, shell
  only, ...). You get a warning first: the configs are tuned to work as one
  setup, so cherry-picking them into an existing setup can break keybinds and
  theming - fork the repo and turn it into your own dotfiles instead.
- **Configs only** - copy files, install nothing (`--no-packages`).
- **Packages only** - install packages, touch no files (`--no-configs`).

Components live in `deps/components.txt` as `key|label|paths|base-packages`:
the paths say which files belong to the component, and the package list says
which base packages are only offered while that component is selected -
skipping `waybar` therefore skips the `waybar` package too. Non-interactive
runs use `--defaults` (full setup) or `--components=waybar,mako`.

### What you choose

- browser (grouped: Chromium-based / Firefox-based / DeGoogled & privacy /
  other engines), terminal, file manager (GUI or TUI), text editor (GUI or
  TUI) and task manager (GUI or TUI) - or keep what you have
- archive tools and the base desktop packages (yes/no)
- what to do with existing config files: backup+replace (default), keep yours,
  replace, or ask per file

Flags: `--dry-run`, `--components=A,B`, `--no-packages`, `--no-configs`,
`--keep-existing`, `--defaults`, `--distro=NAME`, `--help`.

Package lists live in `deps/arch.txt` as
`category|group|package|command|label`: `group` is the heading shown inside
a menu (Chromium-based, DeGoogled / privacy, GUI, TUI, ...), and `command`
is what gets launched for the browser/terminal/filemanager/editor/taskmanager
choices. The installer still understands other distro names if you add
`deps/<distro>.txt` yourself, but only Arch ships here.

## After installing

- A default wallpaper set ships in `wallpaper/` (w1 is the default and is
  seeded to `~/wallpaper.jpg`). `Super+Shift+T` picks another one.
- Fonts: JetBrains Mono Nerd Font is in the base package list; Dancing Script
  ships in `.local/share/fonts/` (used by the lock/greeter screens) and the
  installer refreshes the font cache for you.
- Login screen: `sudo system/install-hyprlogin.sh` switches greetd to
  hyprlogin and installs the generated theme (it backs up the old config).
  After pulling updates, `sudo system/upgrade-greeter.sh` syncs the active
  greeter's theme/alignment (add `--upgrade` to update packages or
  `--prune-backups` to keep only the 2 newest `.bak-*` files).
- Optional: `system/logind-lid.conf` if you don't want the laptop to suspend
  when the lid closes, and `sudo system/install-silent-boot.sh` for silent
  boot/login/shutdown on systemd-boot (supports `--dry-run`).
- If you remove Plasma: `qt6ct` is installed by the base package list and
  `QT_QPA_PLATFORMTHEME=qt6ct` is set in `env.lua`.
- Your app picks land in `~/.config/hypr/apps.conf` - edit it by hand any
  time; `modules/vars.lua`, the rofi misc menu and the cheatsheet all read
  that one file. `Super+Shift+E` opens the Hyprland config in your editor
  and `Ctrl+Shift+Esc` opens your task manager.

## Theming

`Super+Shift+T` opens the wallpaper carousel (`theme.sh --rofi` for a rofi grid),
regenerates the palette and reloads Hyprland and the wallpaper.

- Put images in `~/wallpapers` (also checks `~/Pictures` and `~/wallpaper.jpg`).
- The first entry, **Add wallpaper…**, opens a file chooser and copies the
  chosen image into `~/wallpapers`.
- With **matugen** installed (`sudo pacman -S matugen`), it uses the Material
  You templates in `.config/matugen/templates/` to recolor the whole desktop:
  Hyprland borders (`modules/colors.lua`), waybar, mako, foot, the rofi
  palette, hyprlock and wlogout.
- Otherwise it falls back to ImageMagick, which only recolors the Hyprland
  borders with a simpler palette.
- The chosen image is copied to `~/wallpaper.jpg`, so autostart and the
  greeter theme pick it up. The lock screen uses `~/wallpaper-lock.jpg` and only follows
  with `theme.sh --sync-lock`.

Hyprland reads its border colors from `modules/colors.lua`, so the switch is
live without restarting anything (theme.sh also reloads waybar and mako).
foot, rofi, hyprlock and wlogout pick the new palette up on their next launch.

## What is not included

Browser profiles, session data, caches, keyrings, SSH/GPG keys, logs and
backups. `.gitignore` blocks them (plus loose media/fonts outside the curated
directories).

Included curated assets:
- `home/wallpaper/w1.jpg`–`w5.jpg` (default wallpaper set)
- `home/.local/share/fonts/DancingScript.otf` (lock/greeter font)
- `home/.local/share/emoji.txt` (emoji picker list)
- `docs/*.png` (preview screenshots, if you add them)

## Key pieces

- **Hyprland** is configured in Lua (`hyprland.lua` + `modules/`), including
  matugen colors, animations, rules and scripts for OSD, screenshots and
  clipboard history.
- **rofi** is the launcher/picker (wofi is the fallback). `Super+A` - or tapping
  Super alone - opens a two-panel launcher with Apps / Clip / Emoji / Keybinds /
  Power modes in `themes/sidebar.rasi`; `Super+/`, `Super+V` and `Super+.` jump
  straight to a mode.
- **hyprlock** is the daily driver; **gtklock** is themed as an alternative.

## Credits

- [matugen](https://github.com/InioX/matugen) for the Material You palette
- [Dancing Script](https://fonts.google.com/specimen/Dancing+Script) (SIL OFL)
- [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts)
- The Hyprland, waybar, rofi and mako communities
