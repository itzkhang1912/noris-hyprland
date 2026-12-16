# Own dotfiles

My Arch + Hyprland setup on an HP EliteBook 820 G3, themed around
**Catppuccin Mocha** with a custom **Own Greeter** for SDDM.

```
.
├── home/                  # everything that goes into $HOME
│   ├── .bashrc
│   ├── .config/
│   │   ├── hypr/          # Hyprland (Lua config), hypridle, hyprlock, theme.sh, helper scripts
│   │   ├── wallust/       # wallpaper → palette templates
│   │   ├── kitty/         # terminal
│   │   ├── fuzzel/        # launcher + dmenu pickers
│   │   ├── waybar/        # status bar
│   │   ├── mako/          # notifications
│   │   ├── wlogout/       # power menu
│   │   ├── gtklock/       # alternative locker (CSS + custom layout)
│   │   ├── sddm/themes/own-greeter/  # login theme (Qt6 QML)
│   │   ├── gtk-3.0/ gtk-4.0/
│   │   ├── fastfetch/
│   │   └── starship.toml
│   └── .local/share/emoji.txt
├── system/logind-lid.conf # optional: don't suspend on lid close
├── deps/                  # per-distro package lists for install.sh
│   ├── arch.txt
│   ├── debian.txt
│   ├── fedora.txt
│   └── void.txt
├── packages.txt           # static Arch reference list
└── install.sh
```

## Install

```bash
git clone https://github.com/itzkhang1912/hyprland-dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run   # see what it would do
./install.sh
```

`install.sh` is interactive and works on **Arch, Debian/Ubuntu/Kali, Fedora
and Void**. It copies `home/` into `$HOME`, rewrites the author's
`/home/khang` paths to your own home, and optionally installs packages first.

You choose:

- browser, terminal, file manager and text editor (or keep what you have)
- archive tools and the base desktop packages (yes/no)
- what to do with existing config files: backup+replace (default), keep yours,
  replace, or ask per file

Flags: `--dry-run`, `--no-packages`, `--keep-existing`, `--defaults`,
`--distro=NAME`, `--help`.

Package lists live in `deps/<distro>.txt` as
`category|package|command|label`. Arch is tested; Debian, Fedora and Void are
best effort, and packages that don't exist on your distro are skipped with a
warning. Hyprland itself may need a third-party repo on Debian/Ubuntu.

## After installing

- Put a wallpaper at `~/wallpaper.jpg` (used by Hyprland, hyprlock, gtklock and
  the SDDM theme). It is not included in the repo.
- Install the fonts if your distro doesn't have them: JetBrains Mono Nerd Font
  and Dancing Script.
- Install the SDDM theme (see the comment at the bottom of `install.sh`).
- Optional: `system/logind-lid.conf` if you don't want the laptop to suspend
  when the lid closes.
- If you remove Plasma: `qt6ct` is installed by the base package list and
  `QT_QPA_PLATFORMTHEME=qt6ct` is set in `env.lua`.

## Theming

`Super+Shift+T` picks a wallpaper with fuzzel, regenerates the palette and
reloads Hyprland, kitty and the wallpaper.

- Put images in `~/wallpapers` (also checks `~/Pictures` and `~/wallpaper.jpg`).
- The first entry, **Add wallpaper…**, opens a file chooser and copies the
  chosen image into `~/wallpapers`.
- With **wallust** installed (`yay -S wallust`), it uses the templates in
  `.config/wallust/` to write `.config/hypr/modules/colors.lua` and
  `.config/kitty/wallust-theme.conf`.
- If wallust isn't installed but **matugen** is (`sudo pacman -S matugen`), it
  uses the Material You templates in `.config/matugen/` for the same files.
- Otherwise it falls back to ImageMagick, which writes the same two files with
  a simpler palette.
- The chosen image is copied to `~/wallpaper.jpg`, so hyprlock, gtklock and the
  SDDM theme pick it up too.

Hyprland reads its border colors from `modules/colors.lua`, and kitty includes
`wallust-theme.conf`, so the switch is live without restarting anything.

## What is not included

Browser profiles, session data, caches, keyrings, SSH/GPG keys, the wallpaper,
the SDDM background, fonts and preview images. `.gitignore` blocks the common
ones anyway.

The only data file included is `.local/share/emoji.txt`, the emoji list used by
the fuzzel emoji picker.

## Key pieces

- **Hyprland** is configured in Lua (`hyprland.lua` + `modules/`), including
  Catppuccin colors, animations, rules and scripts for OSD, screenshots and
  clipboard history.
- **Own Greeter** (`own-greeter`) is a Qt6 SDDM theme with a script-font
  greeting, clock, session pills, power buttons and a show-password toggle.
- **fuzzel** handles the launcher, emoji picker, clipboard history and power
  profile menu; wofi is not used.
- **hyprlock** is the daily driver; **gtklock** is themed as an alternative.
- `Super+R` opens a rice menu (theme, screenshot, clipboard, emoji, lock, power,
  cheatsheet) and `Super+/` opens a searchable keybind cheatsheet.

## Credits

- [Catppuccin](https://github.com/catppuccin) for the palette
- [Dancing Script](https://fonts.google.com/specimen/Dancing+Script) (SIL OFL)
- [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts)
- The Hyprland, waybar, fuzzel, mako and SDDM communities
