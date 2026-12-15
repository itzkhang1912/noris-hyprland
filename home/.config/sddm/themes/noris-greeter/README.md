# Noris Greeter

A clean, modern SDDM greeter theme built with plain Qt6 / QtQuick (no Kirigami,
no `SddmComponents`).

- Script greeting + clock + date
- Glass password field with a show/hide toggle
- Session pills and circled power buttons
- Keyboard-layout and caps-lock indicators (top right)
- All icons are drawn with Canvas, so they do not depend on a Nerd Font

## Install

```bash
sudo cp -r noris-greeter /usr/share/sddm/themes/
```

`/etc/sddm.conf.d/20-theme.conf`:

```ini
[Theme]
Current=noris-greeter
CursorTheme=breeze_cursors
CursorSize=24
Font=JetBrainsMono Nerd Font

[General]
Numlock=on
```

Preview without logging out:

```bash
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/noris-greeter
```

## Configuration

`theme.conf`:

| Key | Default | Meaning |
| --- | --- | --- |
| `background` | `background.jpg` | Background image, relative to the theme directory |
| `blur` | `true` | Blur the background |
| `dim` | `0.55` | Darkening overlay, `0` to `1` |

Colors, sizes and spacing live at the top of `Main.qml` and are relative to
screen height, so the theme scales across resolutions.

## Notes for sharing

- `fonts/DancingScript.ttf` is Dancing Script, licensed under the SIL Open Font
  License. Keep its license with it if you redistribute the theme.
- `background.jpg` is a placeholder wallpaper. Replace it with your own image
  before publishing.
