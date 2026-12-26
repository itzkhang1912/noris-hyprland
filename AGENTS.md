# Noris Hyprland — Agent Handoff / Project Status

> **Purpose of this file:** permanent handoff so another AI / later session can continue work without re-running the full laptop audit or guessing decisions. Read this first, then inspect `git status` / `git diff`.

_Last updated: 2026-12-26 (Asia/Ho_Chi_Minh)_

---

## 1. Snapshot

- **Repo:** `/home/khang/dotfiles` (remote: `git@github.com:itzkhang1912/noris-hyprland.git`, branch `main`)
- **HEAD:** `3f0473b Improve installer flow and sync lockscreen/config tweaks`
- **Owner / user:** `khang` (uid 1000, groups: `wheel` only), hostname `archlinux`
- **Project name:** Noris (`noris-hyprland`) — Arch + Hyprland dotfiles/installer.
- **Current state:** Upgrade work was intentionally paused by the user to write this handoff. **No live system files were modified.** Only two WIP repo changes exist (see §5).

### User intent for the paused upgrade
Make Noris a real installer that:
1. Auto-checks whether the rig is a **brand-new/fresh Arch install, partial setup, or existing Hyprland setup** (and existing other DE).
2. Detects **hardware** (CPU/microcode, GPU vendor, RAM/low-RAM, laptop/battery, boot mode) and auto-selects the right packages/tweaks.
3. Installs **all Hyprland + desktop dependencies** and configs from the repo, enables services, sets up greeter/theme, and works non-interactively (`--defaults`) and interactively.
4. Checks/reports machine state (`--check`/doctor mode).

The user originally said:
> "check everything (except user data, but except some important ones that may be needed) on my laptop and then.. upgrade my dotfiles repo. i wanna make my project(Noris) as an installation that installs all stuffs for the hyprland (and it auto checks if the rig user uses is brand new fresh or whatsoever) then installs the hyprland and some stuffs"

Then paused implementation and asked for this handoff file. **Do not continue implementing until asked.**

---

## 2. Hard constraints / preferences

- **Never copy or commit user data/secrets** (docx, personal files, browser profiles, SSH/GPG keys, caches, backups, logs). `.gitignore` already blocks media/secrets/caches.
- Config repo `home/` is a curated deploy tree copied to `$HOME` by `install.sh`. It uses placeholders `{{USER_HOME}}` and `{{USER_NAME}}` rendered on install.
- Do **not** commit `~/.config/fcitx5/conf/cached_layouts` (85 KB generated cache). fcitx5 configs are small/clean except that.
- Previous commit `fb71da8` deliberately removed personal/hardware-specific bits from the generalized repo:
  - HP EliteBook touchpad disable, fixed `eDP-1` monitor, Sober/VinegarHQ tearing rule
  - fcitx5 env/bind/autostart + personal `.bashrc` aliases/functions
  - fastfetch `profile.png` logo source
  - Keep repo generalized; preserve per-machine quirks via an optional local override mechanism (planned) and make fcitx5 an optional component if re-added.
- Live system was audited **read-only**. Any changes to live `$HOME` configs require user confirmation; prefer testing installer via `--dry-run` or fake `HOME=/tmp/...`.
- Shell scripts use `set -euo pipefail`; keep ShellCheck-clean (CI runs `shellcheck -x -S warning install.sh` and `shellcheck -S warning system/*.sh home/.config/**/*.sh home/.local/bin/*`). ShellCheck is **not installed** on the laptop right now.
- Existing repo code style: plain bash, colored box/status log helpers, comment-heavy, no external dependencies for installer beyond coreutils/sed/awk/python? (installer uses sed/awk; root scripts use python3 in a few helpers).

---

## 3. Laptop audit findings (2026-12-26)

### Hardware / OS
- **Model:** HP EliteBook 820 G3 (`L4Q21AV`), UEFI, systemd-boot (`/efi`, root `/dev/sda3` ext4 111G, 77G free).
- **CPU:** Intel Core i5-6200U (2c/4t, Skylake), `intel-ucode` installed.
- **GPU:** Intel Skylake-U GT2 [HD Graphics 520], `i915` driver; `intel-media-driver`, `vulkan-intel` installed.
- **RAM:** 3.7 GiB total, 2.8 GiB zram swap (`zram-generator`, zstd, `min(ram * 3 / 4, 4096)`), swap in use; **low-RAM machine**.
- **Laptop:** battery `BAT0`; backlight `intel_backlight`; Wi-Fi Intel Wireless 8260 (`iwlwifi`); touchpad SynPS/2 Synaptics.
- **Kernel cmdline:** `root=PARTUUID=... zswap.enabled=0 rw rootfstype=ext4 quiet loglevel=3 udev.log_level=3 systemd.show_status=false ... splash i915.enable_psr=2 i915.enable_fbc=1 i915.enable_dc=4 i915.enable_guc=3 rd.udev.log_level=3 rd.systemd.show_status=false nowatchdog`.
- Both `linux` (7.3.10) and `linux-lts` (6.18.71) + `linux-lts-headers` installed. Non-blocking i915 `skl_get_cdclk` trace on resume in journal.
- Audio: Intel Sunrise Point-LP HD Audio; `sof-firmware` is **not** installed.
- `ufw`, `thermald`, `earlyoom`, `fstrim.timer`, `NetworkManager`, `bluetooth`, `power-profiles-daemon`, `greetd`, `systemd-timesyncd` are enabled. `zram-generator` config active at `/etc/systemd/zram-generator.conf`; sysctl tuning in `/etc/sysctl.d/99-zram-tuning.conf`, silent boot config in `99-silent-boot.conf`.
- No failed systemd units. `zramctl` shows zram0 swap.

### Installed packages / AUR
- ~125 explicit packages, 20 foreign/AUR packages.
- **AUR/foreign:** `antigravity-cli`, `bibata-cursor-theme-bin`, `cmd-polkit-git` (+debug), `fcitx5-lotus`, `helium-browser-bin`, `hyprlogin`, `nmsurf`, `onlyoffice-bin`, `ookla-speedtest-bin`, `orchis-theme-git`, `plymouth-theme-arch-logo-symbol`, `ps_mem`, `rofi-polkit-agent-git`, `smem` (+debug), `wlogout`, `yay-bin` (+debug), `zalo-for-linux-bin`.
- AUR helper: `/usr/bin/yay` (`yay-bin`).
- Installed but **not** in `deps/arch.txt` (relevant ones): `gtk3`, `gtk4`, `gtk-layer-shell`, `qt6-wayland`, `xwayland-satellite`, `xdg-desktop-portal-gtk`, `gvfs`, `tumbler`, `thunar-archive-plugin`, `thunar-volman`, `vulkan-intel`, `hyprcursor`, `hyprland-guiutils`, `noto-fonts`, `noto-fonts-emoji`, `jq`, `mkdir` no; also `earlyoom`, `zram-generator`, `intel-ucode`, `linux-lts`, `linux-lts-headers`, `thermald`, `ufw`, `plymouth`, `plymouth-theme-arch-logo-symbol`, `fcitx5*`, `yt-dlp`, `onlyoffice-bin`, `flatpak`, `cage`, `greetd-regreet`, `gtklock-*-module`, `swayimg`, plus personal apps.
- Note: `wlogout`, `hyprlogin`, `rofi-polkit-agent-git` are AUR packages listed in `deps/arch.txt` base category; a fresh install **needs AUR helper bootstrap**.
- `pacman -Si` check showed `nvidia-dkms` absent; `nvidia-open-dkms`, `nvidia-utils`, `libva-nvidia-driver`, `vulkan-radeon`, `vulkan-intel`, `intel-media-driver`, `mesa`, `sof-firmware`, `earlyoom`, `zram-generator`, `gtk-layer-shell`, `gtk3`, `gtk4`, `xwayland-satellite`, `xdg-desktop-portal-gtk`, `qt6-wayland`, `noto-fonts-emoji` are available in repos. `libva-mesa-driver` was installed locally as non-repo (do not rely on it in manifest; for AMD use `mesa` + `vulkan-radeon`, maybe verify VA-API package name).

### Login / services / session state
- `greetd` active/enabled with `/etc/greetd/config.toml` → `start-hyprland -- --config /etc/hyprlogin/hyprland-greeter.lua`.
- `/etc/hyprlogin/` has `hyprland-greeter.lua`, `hyprlogin.conf`, `wayland-sessions/`, and many `.bak-*` files. `/etc/greetd/` has `background.jpg`, `regreet.css/toml`, backups, `icons/`.
- `sddm` installed with `/etc/sddm.conf.d/20-theme.conf` (leftover; not active).
- Hyprland running under UWSM. `waybar`, `mako`, `wl-paste` cliphist watchers, `cmd-polkit-agent`, `battery-guard.sh`, `xdg-desktop-portal-hyprland` running.
- **User units `battery-guard.service`, `hypridle.service`, `polkit-agent.service` are DISABLED** (`systemctl --user list-unit-files`), although `autostart.lua` starts them at Hyprland start. Likely installer should enable them (or report as issue).
- `/tmp/hyprlogin-greeter.log` has noisy DEBUG/dconf warnings about `/.cache` / `/.config` path for greeter user (home `/`), non-blocking.

### Live `$HOME` vs repo drift (important)
Read-only comparison using placeholder rendering (`render_src`) found **34 differing files + 1 missing**:
- **Missing in home:** `.local/share/fonts/DancingScript.otf` (font cache has no Dancing Script; repo has OTF). Lock/greeter would fall back.
- **Repo newer / not deployed on live machine:**
  - `.config/hypr/modules/vars.lua` repo reads `~/.config/hypr/apps.conf` for app choices; **home's vars.lua does NOT** (hardcoded foot/thunar/helium and no editor/taskManager reading). So apps.conf selection system not active live.
  - `.config/hypr/cheatsheet.sh` repo reads apps.conf/dynamic app names; home is older hardcoded version.
  - `.config/rofi/modes/misc.sh` repo reads apps.conf and uses `${taskManager:-resources}`; home hardcoded `resources`.
  - `.config/hypr/modules/binds.lua`: repo has `Super+Shift+E` editor bind and uses `vars.taskManager`; home has fcitx5 `Super+Space` bind and hardcoded `resources` (date Dec 25 09:59, newer mtime but based on old structure).
  - `.config/hypr/theme.sh` repo newer (sync via `/usr/local/bin/sync-hyprlogin-theme` + fallback) than home.
  - `.config/hyprlogin/hyprlogin.conf` repo uses `{{USER_NAME}}`/new alignment; home older generated version with `khang` and old panel sizes.
  - `.config/hypr/wallpaper-carousel.py` repo scans `~/wallpapers` too; home doesn't.
  - `.config/greetd/regreet.toml` label width 260 vs 220 etc.
- **Home newer / personal (not in repo):**
  - `.config/hypr/modules/env.lua`: fcitx5 env vars (`GTK_IM_MODULE`, `QT_IM_MODULE`, `XMODIFIERS`, `SDL_IM_MODULE`).
  - `.config/hypr/modules/autostart.lua`: `hl.exec_cmd("fcitx5 -d")`.
  - `.config/hypr/modules/input.lua`: disables broken Synaptics touchpad (`hl.device({ name = "synps/2-synaptics-touchpad", enabled = false })`).
  - `.config/hypr/modules/monitors.lua`: explicit `output = "eDP-1"`.
  - `.config/hypr/modules/rules.lua`: Sober tearing rule (`class = "^(org\\.vinegarhq\\.Sober)$"`, `immediate = true`).
  - `.config/hypr/modules/appearance.lua`: comment says Intel HD 520 performance (otherwise same).
  - `.config/rofi/config.rasi`: home has `modi: "drun,run,window"`; repo `drun,run`.
  - `.config/fastfetch/config.jsonc`: home uses `/home/khang/profile.png` logo (personal; repo intentionally removed).
  - `.bashrc`: home has Antigravity PATH comment, command aliases (`update`, `install`, `remove`, `uninstall`, `list-package`), touchpad functions, `getmp3`/yt-dlp function, `sleeplidoff/on`, `memusage`, `pacclean/yayclean/cleanclean`, `smem`; repo is trimmed general version. `.bash_profile` home adds env source line. `.profile`/`.zshrc` source `~/.local/bin/env` (repo doesn't include these; home has uv/env files).
  - `.config/fcitx5/`: fcitx5 + Lotus Vietnamese IME configs (`config`, `profile`, `conf/{bamboo,lotus,notifications,clipboard,quickphrase}.conf`, `conf/cached_layouts` 85 KB generated). `profile` has `DefaultIM=lotus`, layout `us`; `config` hotkey `Super+space`; lotus config Telex-ish, spellcheck/macro off; clipboard/quickphrase triggers disabled.
- **Color/theme generated drift:** `.config/foot/foot.ini`, `gtk-3.0/gtk.css`, `gtk-4.0/gtk.css`, `hypr/hyprlock.conf`, `hyprlogin/hyprlogin.conf`, `matugen/templates/*`, `qt6ct/colors/matugen.conf`, `rofi/themes/palette.rasi`, `starship.toml`, `waybar/*`, `wlogout/style.css` differ because live machine regenerated palette from newer black/white wallpaper (`#131313` base, `#e2e2e2` text, `#ffffff` accent) vs repo's older blue-ish matugen palette (`#121318` etc). Generated, not necessarily manual edits; do not blindly overwrite live with old palette.

### Existing repo installer audit / known bugs
Architecture today:
- `install.sh` (~857 lines) — interactive installer, modes: `full` (1), `custom` (2, pick components), `configs` (3, `--no-packages`), `packages` (4, `--no-configs`). Flags: `--dry-run`, `--diff`, `--components=A,B` / `--components=help`, `--no-packages`, `--no-configs`, `--keep-existing`, `--defaults`, `--distro=NAME`, `-h/--help`.
- `home/` — deploy tree copied to `$HOME` with `{{USER_HOME}}` / `{{USER_NAME}}` placeholder rewriting (`render_src` in install.sh; bash only). Exec bits preserved via `chmod --reference`.
- `lib/packages.sh` — source manifest reading, package selection (`choose_one` for browser/terminal/filemanager/editor/taskmanager, `choose_extra` for archive/base), `install_packages` (one sudo prompt; repo pkgs via pacman, AUR via yay/paru with on-demand bootstrap of paru-bin/yay-bin, other distros apt/dnf/xbps).
- `lib/system_tweaks.sh` — post-install optional root helper menu (silent boot, performance tweaks, hyprlogin install, ReGreet theme, greeter fixes, autosync, uwsm quiet, upgrade-greeter).
- `lib/scripts.sh` — was 4-line placeholder; see §5 WIP.
- `deps/arch.txt` — `category|group|package|command|label`; categories browser/terminal/filemanager/editor/taskmanager/archive/base. `base` currently misses runtime deps noted in §3 and has optional low-RAM/intel lines commented out at bottom.
- `deps/components.txt` — `key|label|paths|base-packages`, 11 components: `hypr`, `waybar`, `rofi`, `mako`, `foot`, `gtklock`, `wlogout`, `greeter`, `theming`, `shell`, `helpers`, `wallpapers`, `extras`. Paths must cover every file under `home/`. `PKG_OWNER` maps base packages to owning component.
- `system/*.sh` — root helpers; `install-hyprlogin.sh` writes `/etc/greetd/config.toml`, `/etc/hyprlogin/hyprland-greeter.lua`, session list, `hyprlogin.conf`, background; doesn't enable greetd / disable sddm. `apply-performance-tweaks.sh` writes zram/sysctl/earlyoom config (defaults for 4 GB laptop, `--with-boot` removes plymouth splash). `install-silent-boot.sh` touches systemd-boot entries/mkinitcpio/greetd drop-in/sysctl with `--dry-run`. `install-hyprlogin-autosync.sh` adds sudoers NOPASSWD helper `/usr/local/bin/sync-hyprlogin-theme`. `upgrade-greeter.sh` syncs active theme from repo or `--from-home` with `--upgrade`/`--prune-backups`.
- `.github/workflows/lint.yml` — ShellCheck (`-x -S warning install.sh`, `-S warning system/*.sh home/.config/**/*.sh home/.local/bin/*`).

**Bugs/gaps found:**
1. **Critical:** `choose_extra base "Base desktop packages" n` defaults to **n**; pressing Enter / using `--defaults` skips the entire base package list (including `hyprland`, waybar, rofi, etc.) — contradicts README "Full setup — every component plus base package list: the default setup." Should default `y` (especially full/defaults).
2. `install.sh --defaults` uses `choose_one` default 0 (keep current) and chooses nothing for a fresh box; `choose_extra archive` default y; base n. Need fresh-aware behavior / `--defaults` non-interactive full package set.
3. `install_packages` AUR bootstrap: in `DEFAULTS` branch when no yay/paru it logs "skip N AUR packages" instead of bootstrapping; on fresh Arch, AUR packages (hyprlogin, rofi-polkit-agent-git, wlogout) would be skipped. Needs auto-bootstrap (paru-bin) in `--defaults`/fresh mode. Interactive prompt exists (paru-bin/yay-bin/0). Also `pacman -S --needed` lacks `--noconfirm` in `--defaults` (blocks); `makepkg -si --noconfirm` ok; bootstrap installs `base-devel git` first.
4. Preflight `check_requirements` requires `git` and `sudo`, checks internet via curl/ping; no check for `pacman` on Arch; no fresh bootstrap flow inside repo (planned `bootstrap.sh`, see §5).
5. No machine/profile detection, no hardware detection, no service enablement, no `--check`/doctor mode; packages manifest missing runtime deps; no auto low-RAM/Intel package selection.
6. `install.sh` post-config greeter block (around lines 802–814): interactive asks to run `sudo system/install-hyprlogin.sh`; `--defaults` just logs "run sudo ..." and does not set up greeter. Need integrated system setup / fresh handling.
7. Duplicated/placeholder `lib/scripts.sh` (render helpers were inline in install.sh).
8. README has two `Troubleshooting` sections and documents old flags; will need updates after implementation.

### Useful audit commands (read-only)
```bash
cd /home/khang/dotfiles
git status --short && git log --oneline -5
./install.sh --help
./install.sh --check            # planned command, not implemented yet
./install.sh --dry-run --defaults
bash -n install.sh lib/*.sh bootstrap.sh system/*.sh
luac -p home/.config/hypr/hyprland.lua home/.config/hypr/modules/*.lua
```
Hardware: `lspci -nnk`, `lspci | grep -iE 'vga|3d|display'`, `free -h`, `awk '/MemTotal/' /proc/meminfo`, `ls /sys/class/power_supply`, `bootctl status`, `cat /proc/cmdline`.
Packages: `pacman -Qqe`, `pacman -Qqm`, `pacman -Q <pkg>`, `pacman -Si <pkg>`.
Config drift check used earlier: loop over `find home -type f`, compare `render_src` output to `$HOME/$rel` with `cmp -s`.
System: `systemctl list-unit-files --state=enabled`, `systemctl --user list-unit-files`, `cat /etc/greetd/config.toml`, `ls /etc/hyprlogin /etc/greetd`.

---

## 4. Planned upgrade design (not implemented)

Keep this section as the working blueprint; revise if better ideas emerge.

### A. New `lib/detect.sh`
- `detect_machine_profile()` → global `PROFILE` = `fresh | partial | existing | other-de` and `PROFILE_REASON`:
  - `existing`: Hyprland binary (`command -v Hyprland`/`hyprctl`? use `Hyprland` or package) **and** `~/.config/hypr/hyprland.lua`/`~/.config/hypr` present.
  - `partial`: only one of Hyprland package or config present.
  - `other-de`: no Hyprland but another desktop/window manager detected (`gnome-shell`, `plasmashell`, `xfce4-session`, `sway`, `i3`, etc. binaries/configs) → existing rig with other DE.
  - `fresh`: none of the above (also consider package count via `pacman -Qqe | wc -l` informational).
  - Report used for defaults/messaging (fresh → full recommended).
- `detect_hardware()`:
  - CPU vendor from `/proc/cpuinfo` `vendor_id` → `intel`/`amd`/`other`, model name.
  - GPU vendors from `lspci -nn | grep -E 'VGA|3D|Display'` (fallback `/sys/class/drm/card*/device/vendor`: 0x8086 Intel, 0x1002 AMD, 0x10de NVIDIA, virtio/VM); multi-GPU = add all.
  - RAM total MiB from `/proc/meminfo`; `HW_LOWRAM=1` when `<= 8000` (README says low-RAM extras for 8 GB or less; live machine 3.7 GiB).
  - Laptop flag from `/sys/class/power_supply/BAT*`; UEFI `/sys/firmware/efi`; bootloader detection (`/boot/loader/entries`, `/efi/loader/entries`, `bootctl`).
  - Compute `HW_PKGS` from package names in `deps/arch.txt` new categories (preferred source of truth) or hardcoded fallback:
    - Intel CPU → `intel-ucode`; AMD CPU → `amd-ucode`.
    - Intel GPU → `intel-media-driver`, `vulkan-intel`; AMD GPU → `vulkan-radeon` (+ `mesa` base); NVIDIA → `nvidia-open-dkms`, `nvidia-utils`, `libva-nvidia-driver`, `linux-headers` (note open driver is Turing+; `nvidia-dkms` not in sync DB; warn for older cards if needed).
    - Low RAM → `earlyoom`, `zram-generator`.
    - Maybe add `sof-firmware` globally in base (currently not installed on laptop, Intel audio).
  - Print hardware auto-selection lines (what got added / already installed).
- `show_machine_report()` — compact colored report: host/model, distro/kernel, profile + reason, CPU, GPU, RAM/low-RAM tag, power/laptop, boot mode, package count/AUR helper, maybe `~/.config` legacy state. Called after logo/before mode menu (also in `--check`).
- `--check` / `--status` (`CHECK=1`): doctor report with issues, no modifications, no fatal preflight; exit 0 if ok else 1. Check:
  - distro/DEPS_FILE; git/sudo/pacman/network/AUR helper
  - missing packages for selected components (default all) + `HW_PKGS` (classify repo vs AUR/unknown; count/list)
  - config files: compare rendered repo `home/` vs `$HOME` → counts ok/outdated/missing + list first ~15; check exec bit mismatch (`src -x && dst ! -x`)
  - fonts: `DancingScript.otf` exists + `fc-list` contains `Dancing Script`
  - services: system (`NetworkManager`, `bluetooth`, `power-profiles-daemon`, `greetd`, `earlyoom` if low-RAM); user (`hypridle`, `battery-guard`, `polkit-agent`) enabled (note autostart starts them but check should flag disabled)
  - greeter: active from `/etc/greetd/config.toml` (`hyprlogin`/`regreet`/unknown), `/etc/hyprlogin` files, hyprlogin conf exists/possibly compare repo rendered vs /etc; sddm left enabled?
  - hardware tweaks: zram active/shown on low-RAM, microcode/gpu pkgs, current wallpaper/font
  - exit 1 if issues.
  - Need `render_src` available → moved to `lib/scripts.sh` (see §5) and `in_selected`/selection handling before check.

### B. `install.sh` integration
- New flags: `--check` / `--status`, `--no-system` (skip services/greeter/low-RAM setup). Keep all old flags. Update `usage()`.
- Source order: after `DISTRO`/`DEPS_FILE` set → source `lib/scripts.sh`, `lib/detect.sh`; keep logo; load components; source `lib/packages.sh`; detect machine/hardware; show report; if `CHECK` run doctor and exit; mode resolution; preflight; component selection; package selection; install; config copy; post-config actions; system setup; summary; tweaks menu.
- **Remove duplicate `sed_repl_escape`/`render_src` from install.sh** (moved to `lib/scripts.sh` WIP) so check mode can use them.
- Fix `choose_extra base` default to `y`; track whether base was accepted (`BASE_CHOSEN=1/0` in `lib/packages.sh::choose_extra` only for `cat=base`). If base accepted and packages enabled → queue `HW_PKGS` via `add_pkg` and log. `--defaults` should really install all base + hardware + full components; `choose_one` defaults should detect installed commands (`detect_cmd`) and also maybe pick defaults when fresh? At least base+hw fixed.
- Preflight: if arch and packages not skipped, check `pacman` exists; keep git/sudo/internet checks; `--no-packages` skips sudo requirement as now. Consider auto-install prerequisites via `bootstrap.sh` not inside install (bootstrap separate).
- Package selection: `choose_extra base "Base desktop packages" y`; archive y. Maybe add hardware section print before choices or after base accepted.
- Post-config: remove old greeter prompt block; leave wallpaper seeding, gtklock blur, font cache; then call `system_setup_prompt` (new `lib/system_setup.sh`, source near top or before use).
- Summary: include system setup outcome if useful.
- In `check_requirements`, update error hints if fresh: mention `./bootstrap.sh` or run as user with sudo.

### C. Package manifest (`deps/arch.txt`, `deps/components.txt`)
Add to `base` category (global unless component-owned):
- `gtk3` (GTK3 carousel / apps), `gtk4` (GTK4 colors), `gtk-layer-shell` (carousel uses GtkLayerShell), `mesa`, `vulkan` drivers handled by hardware categories, `xdg-desktop-portal-gtk`, `xdg-utils`? (already installed as dep), `qt6-wayland`, `xwayland-satellite`, `noto-fonts-emoji`, `noto-fonts` maybe, `sof-firmware` (Intel audio firmware), `libva-utils`? optional.
- Hardware categories at bottom (new, read by detect.sh):
  ```
  microcode|intel|intel-ucode||Intel microcode
  microcode|amd|amd-ucode||AMD microcode
  gpu|intel|intel-media-driver||Intel VA-API driver
  gpu|intel|vulkan-intel||Intel Vulkan driver
  gpu|amd|vulkan-radeon||AMD Vulkan driver
  gpu|nvidia|nvidia-open-dkms||NVIDIA open driver (Turing+)
  gpu|nvidia|nvidia-utils||NVIDIA userspace
  gpu|nvidia|libva-nvidia-driver||NVIDIA VA-API driver
  gpu|nvidia|linux-headers||Kernel headers (DKMS)
  lowram||earlyoom||Early OOM killer
  lowram||zram-generator||zram swap
  ```
  (keep old commented notes or replace with these; ensure `cat_items`/parse functions ignore new categories unless queried).
- Components (`deps/components.txt`):
  - Consider adding optional component `inputmethod|Vietnamese input (fcitx5 + Lotus)|.config/fcitx5 .config/hypr/modules/inputmethod.lua|fcitx5 fcitx5-configtool fcitx5-gtk fcitx5-qt fcitx5-lotus` (AUR `fcitx5-lotus`). If adding configs from live `~/.config/fcitx5`, copy only clean configs (not `cached_layouts`; update `.gitignore` for `cached_layouts`).
  - Ensure every file under `home/` covered (new `inputmethod.lua` is also under `.config/hypr` so covered by hypr; add to inputmethod paths too if desired).
  - Maybe update `hypr`/`theming` base-package lists for new deps or leave global in `base` (global = no owner mapping in components → always offered if base chosen).
- `README.md`: update features/flags/tree/bootstrap/fresh detection/check mode/local override/inputmethod; merge duplicate Troubleshooting.

### D. Hyprland config additions
- Add `home/.config/hypr/modules/inputmethod.lua`:
  - detect `/usr/bin/fcitx5` via `io.open`; if absent return (so safe even if fcitx not installed).
  - set env vars `GTK_IM_MODULE=fcitx`, `QT_IM_MODULE=fcitx`, `XMODIFIERS=@im=fcitx`, `SDL_IM_MODULE=fcitx`; bind `meta + space` → `fcitx5-remote -t`; on `hyprland.start` exec `fcitx5 -d`.
  - Use `require("modules.vars")` for mainMod or `hl.bind("META + space", ...)`; module loaded from `hyprland.lua`.
- In `home/.config/hypr/hyprland.lua`: add `pcall(require, "modules.inputmethod")` and `pcall(require, "modules.local")` (optional untracked per-machine overrides; add `home/.config/hypr/modules/local.lua` to `.gitignore`; document).
  - Live machine personal bits (touchpad disable, eDP-1, Sober rule) can be migrated into `~/.config/hypr/modules/local.lua` later (not yet done; user config untouched). Repo base stays generic.
- Copy fcitx5 configs from live `~/.config/fcitx5` into `home/.config/fcitx5` only if adding component: `config`, `profile`, `conf/{bamboo,lotus,notifications,clipboard,quickphrase}.conf`; skip `cached_layouts`. These contain no user data (no personal text); profile has `lotus` default and Super+space hotkey.

### E. `lib/packages.sh` changes
- Add `BASE_CHOSEN=0`; in `choose_extra`, for `cat == base` set based on answer; default `y` from caller.
- `install_packages`:
  - Use `--noconfirm` for pacman/yay/paru when `DEFAULTS=1` (otherwise pacman asks confirmation even in non-interactive mode); keep prompts interactive otherwise.
  - When AUR helper missing and AUR packages queued: if `DEFAULTS` auto-bootstrap `paru-bin` (log clearly); else existing prompt (paru-bin/yay-bin/0). After `sudo pacman -S --needed [--noconfirm] base-devel git`, clone AUR repo into temp dir, `makepkg -si --noconfirm`, set `helper`; clean temp dir; warnings on failure.
  - Queue hardware packages helper (`queue_hardware_packages`) when `BASE_CHOSEN` and packages enabled: loops `HW_PKGS`, logs preinstalled, `add_pkg` missing.

### F. New `lib/system_setup.sh` (or extend `system_tweaks.sh`)
- `system_setup_prompt()`:
  - returns if `DRY` or `NO_SYSTEM` or non-tty? (in `--defaults` run without prompt; interactive ask `[Y/n]` default y; if `NO_CONFIGS` still allow core services but skip greeter/theme that needs home configs).
  - Use `sudo -v` once (if needed) and print clear actions.
- Steps:
  1. **System services:** for installed units (`NetworkManager`, `bluetooth`, `power-profiles-daemon`, `greetd` if greeter selected, `earlyoom` if low-RAM/installed, `thermald` maybe if installed, `fstrim.timer`, `systemd-timesyncd` maybe) `sudo systemctl enable` (maybe `--now` for earlyoom/NetworkManager? prefer enable; for earlyoom after tweaks use restart). Skip with clear log if unit missing. Do not auto-enable `ufw`.
  2. **User units:** `hypridle.service`, `battery-guard.service` (only if laptop? autostart runs it anyway; maybe enable if battery), `polkit-agent.service`; try `systemctl --user daemon-reload; systemctl --user enable ...`; fallback symlink `~/.config/systemd/user/default.target.wants/<unit> -> ../<unit>` if user bus unavailable; ignore failures with warn.
  3. **Greeter:** if `has_comp greeter` (or no filter/full), not `NO_CONFIGS`, `greetd` + `hyprlogin` installed, and `$DOTFILES/system/install-hyprlogin.sh` executable → run `sudo "$DOTFILES/system/install-hyprlogin.sh"`. Update `system/install-hyprlogin.sh` to `systemctl enable greetd.service` and disable conflicting DMs (`sddm`, `gdm`, `gdm3`, `lightdm`, `lxdm`, `ly`) when enabled (with `|| true`).
  4. **Low-RAM tweaks:** if `HW_LOWRAM=1` and `pkg_installed earlyoom` + `system/apply-performance-tweaks.sh` executable → run `sudo "$DOTFILES/system/apply-performance-tweaks.sh"` (backs up files; no `--with-boot`). In interactive maybe mention/offer; `--defaults` auto. If skipped, log hint.
  5. Optional: theme autosync (`install-hyprlogin-autosync.sh`) is in tweaks menu; don't force sudoers NOPASSWD unless asked. Silent boot / greeter fixes / uwsm quiet stay in interactive tweaks menu.
- Call this before summary; make sure `NO_CONFIGS` packages-only doesn't run greeter install from missing configs; if packs-only but greeter pkg installed maybe skip with note.
- Could add a `system/enable-services.sh` helper if useful; not required.

### G. `bootstrap.sh` (WIP file already exists untracked)
- Current draft (created, needs review + `chmod +x`):
  - checks non-root, Arch `/etc/os-release`, live ISO warning `/run/archiso`
  - installs `git base-devel sudo` via sudo or `su -c` fallback if sudo missing
  - requires sudo works (`sudo -v`)
  - if run from checkout uses it, otherwise clones/updates `~/dotfiles` (`NORIS_REPO_URL` / `NORIS_DIR` overridable)
  - `exec "$repo/install.sh" "$@"`
- README should document `./bootstrap.sh [options]` and optional curl one-liner:
  `curl -fsSL https://raw.githubusercontent.com/itzkhang1912/noris-hyprland/main/bootstrap.sh | bash -s -- --defaults`
- Make executable (`chmod +x bootstrap.sh`) before commit.

### H. Testing checklist (when resuming)
- `bash -n install.sh lib/*.sh bootstrap.sh system/*.sh`
- `luac -p home/.config/hypr/hyprland.lua home/.config/hypr/modules/*.lua`
- `./install.sh --help`, `./install.sh --components=help`
- `./install.sh --check` (expect report; exit 1 while live drift/missing pkg exists; verify no writes)
- `HOME=/tmp/noris-fake ./install.sh --check` / `--dry-run --defaults` (fresh profile test; `--dry-run` must not write; verify dry run doesn't call system setup)
- `./install.sh --dry-run --defaults` on real home (inspect that base packages + HW_PKGS are queued; no changes; check `git status` still only expected edits)
- test `--no-packages --defaults --dry-run` (configs-only mode doesn't queue packages)
- test `--components=hypr,waybar --no-configs --dry-run` scope filtering; `--no-system` skip system step
- run `git diff`; only commit when user asks/appropriate. Do not modify live home/system without user OK. If ShellCheck unavailable, consider `yay -S shellcheck` only with user approval; otherwise careful manual review + mirrored CI files.

---

## 5. Current uncommitted WIP state (as of handoff)

`git status --short` in `/home/khang/dotfiles`:
```
 M lib/scripts.sh
?? bootstrap.sh
?? AGENTS.md   (this file)
```
- `lib/scripts.sh`: placeholder replaced with `sed_repl_escape()` and `render_src()` moved out of `install.sh`. **Not yet wired into `install.sh`**; install.sh still defines its own copies (no behavior change yet). Needs `shellcheck` source-compat / install.sh dedupe when continuing.
- `bootstrap.sh`: draft created (currently mode 0644 — **needs `chmod +x`**); not referenced in README yet.
- No other repo modifications; no commits made for the upgrade. No live system files changed; laptop audit was read-only.

Everything else in the repo is at commit `3f0473b` (clean before WIP).

---

## 6. Next steps (ordered)

1. Read this file + `git diff`; resume ONLY when user says continue.
2. Implement `lib/detect.sh` + `--check` mode first (read-only, easy to test) and wire `lib/scripts.sh` into install.sh (remove duplicate render funcs).
3. Add hardware categories + missing base deps to `deps/arch.txt`; fix `choose_extra base` default to y + `BASE_CHOSEN` + queue `HW_PKGS`; fix `--defaults` AUR bootstrap/`--noconfirm`.
4. Add `lib/system_setup.sh`, integrate into install flow/summary; update `system/install-hyprlogin.sh` enable greetd/disable DMs.
5. Add optional fcitx5 component (`inputmethod`), copy clean configs from live `~/.config/fcitx5` into `home/.config/fcitx5`, add `inputmethod.lua`, `pcall(require, "modules.inputmethod")` + `local.lua` support in hyprland.lua, `.gitignore` updates.
6. Finish/review `bootstrap.sh`, update README (quickstart, fresh detection, hardware, `--check`, `--no-system`, components, bootstrap, local.lua), make executable.
7. Run test checklist in §4H; fix ShellCheck warnings; commit (and ask about push — remote is SSH GitHub; prior commits exist on origin, check `git status -sb`).
8. Optionally tell user live laptop issues to fix by running updated installer: missing `DancingScript.otf` in `~/.local/share/fonts`, live home configs behind repo (vars.lua/apps.conf, cheatsheet, misc, theme.sh, hyprlogin, carousel), user services disabled, manifest deps missing. Personal hardware quirks can be moved to `~/.config/hypr/modules/local.lua` before syncing.
