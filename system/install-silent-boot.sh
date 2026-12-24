#!/usr/bin/env bash
# Configure silent boot / login / shutdown for Arch + systemd-boot + greetd.
# Safe to preview first without sudo:
#
#   ./system/install-silent-boot.sh --dry-run
#   sudo ./system/install-silent-boot.sh
#
# What it changes (backing up existing files first):
#   1. systemd-boot non-fallback entries: adds rd.udev.log_level=3,
#      rd.systemd.show_status=false, nowatchdog (leaves fallback entries verbose).
#   2. /etc/mkinitcpio.conf: swaps udev/keymap/consolefont/fsck hooks for
#      systemd/sd-vconsole, then rebuilds with `mkinitcpio -P` if changed.
#   3. /etc/systemd/system/greetd.service.d/10-silent.conf: silences greetd stdout.
#   4. /etc/sysctl.d/99-silent-boot.conf: sets kernel.printk = 3 3 3 3.
set -euo pipefail

DRY=0
for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY=1 ;;
        -h|--help)
            sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

if ((DRY == 0)) && [[ "$(id -u)" -ne 0 ]]; then
    echo "Run with sudo (or pass --dry-run to preview)." >&2
    exit 1
fi

stamp="$(date +%Y%m%d-%H%M%S)"
backups=()
need_mkinitcpio=0
need_daemon_reload=0
need_sysctl=0

backup_file() {
    local f="$1"
    if [[ -e "$f" ]]; then
        if ((DRY)); then
            echo "  [dry-run] would back up $f -> $f.bak-$stamp"
        else
            cp -a "$f" "$f.bak-$stamp"
            backups+=("$f.bak-$stamp")
            echo "  backup: $f.bak-$stamp"
        fi
    fi
}

# ---------------------------------------------------------------------------
# 1. Kernel command line (UKI /etc/kernel/cmdline OR systemd-boot entries)
# ---------------------------------------------------------------------------
echo "== 1. Kernel command line =="
want_args=("rd.udev.log_level=3" "rd.systemd.show_status=false" "nowatchdog")

if [[ -f /etc/kernel/cmdline ]]; then
    echo "  detected UKI cmdline: /etc/kernel/cmdline"
    new_cmdline="$(python3 - /etc/kernel/cmdline "${want_args[@]}" <<'PY'
import sys

path = sys.argv[1]
want = sys.argv[2:]
text = open(path).read().strip()
tokens = text.split()
missing = [w for w in want if w not in tokens]
if missing:
    print(text + " " + " ".join(missing))
PY
)"
    if [[ -n "$new_cmdline" ]]; then
        need_mkinitcpio=1
        if ((DRY)); then
            echo "  [dry-run] would update /etc/kernel/cmdline and run: mkinitcpio -P"
            echo "  [dry-run] $new_cmdline"
        else
            backup_file /etc/kernel/cmdline
            printf '%s\n' "$new_cmdline" > /etc/kernel/cmdline
            echo "  updated: /etc/kernel/cmdline"
        fi
    else
        echo "  ok (already silent): /etc/kernel/cmdline"
    fi
fi

entries_dir=""
for candidate in \
    /boot/loader/entries \
    /efi/loader/entries \
    /boot/efi/loader/entries; do
    if [[ -d "$candidate" ]]; then
        entries_dir="$candidate"
        break
    fi
done

if [[ -z "$entries_dir" ]] && command -v bootctl >/dev/null 2>&1; then
    bp="$(bootctl --print-boot-path 2>/dev/null || true)"
    [[ -n "$bp" && -d "$bp/loader/entries" ]] && entries_dir="$bp/loader/entries"
fi

if [[ -z "$entries_dir" ]]; then
    if [[ ! -f /etc/kernel/cmdline ]]; then
        echo "  note: could not find /etc/kernel/cmdline or systemd-boot entries dir (is /boot mounted?)"
    fi
else
    shopt -s nullglob
    entries=("$entries_dir"/*.conf)
    shopt -u nullglob
    if ((${#entries[@]} == 0)); then
        if [[ ! -f /etc/kernel/cmdline ]]; then
            echo "  note: no .conf entries found in $entries_dir"
        fi
    else
        for entry in "${entries[@]}"; do
            base="$(basename "$entry")"
            if [[ "$base" == *fallback* ]]; then
                echo "  skip (fallback stays verbose): $entry"
                continue
            fi
            if ! grep -q '^options ' "$entry"; then
                echo "  skip (no options line): $entry"
                continue
            fi

            new_line="$(python3 - "$entry" "${want_args[@]}" <<'PY'
import sys

path = sys.argv[1]
want = sys.argv[2:]

with open(path) as f:
    lines = f.read().splitlines()

out = []
changed = False
for line in lines:
    if line.startswith("options "):
        tokens = line.split()
        missing = [w for w in want if w not in tokens]
        if missing:
            line = line + " " + " ".join(missing)
            changed = True
    out.append(line)

if changed:
    print("\n".join(out))
PY
)"
            if [[ -n "$new_line" ]]; then
                echo "  update: $entry"
                if ((DRY)); then
                    echo "  [dry-run] $(grep '^options ' <<< "$new_line")"
                else
                    backup_file "$entry"
                    printf '%s\n' "$new_line" > "$entry"
                fi
            else
                echo "  ok (already silent): $entry"
            fi
        done
    fi
fi

# ---------------------------------------------------------------------------
# 2. /etc/mkinitcpio.conf (switch udev/fsck -> systemd/sd-vconsole)
# ---------------------------------------------------------------------------
echo
echo "== 2. /etc/mkinitcpio.conf =="
mk=/etc/mkinitcpio.conf
if [[ ! -f "$mk" ]]; then
    echo "  note: $mk not found"
else
    new_hooks="$(python3 - "$mk" <<'PY'
import re, sys

with open(sys.argv[1]) as f:
    text = f.read()

m = re.search(r'^HOOKS=\(([^)]*)\)', text, re.M)
if not m:
    sys.exit(0)

hooks = m.group(1).split()
if "systemd" in hooks:
    # Already on systemd hook; just drop fsck if present.
    updated = [h for h in hooks if h != "fsck"]
else:
    updated = []
    for h in hooks:
        if h == "udev":
            updated.append("systemd")
        elif h in ("keymap", "consolefont"):
            if "sd-vconsole" not in updated:
                updated.append("sd-vconsole")
        elif h == "fsck":
            continue
        else:
            updated.append(h)

if updated != hooks:
    print("HOOKS=(" + " ".join(updated) + ")")
PY
)"
    if [[ -n "$new_hooks" ]]; then
        echo "  current: $(grep '^HOOKS=' "$mk")"
        echo "  new:     $new_hooks"
        need_mkinitcpio=1
        if ((DRY)); then
            echo "  [dry-run] would update $mk and run: mkinitcpio -P"
        else
            backup_file "$mk"
            python3 - "$mk" "$new_hooks" <<'PY'
import re, sys
path, repl = sys.argv[1], sys.argv[2]
text = open(path).read()
text = re.sub(r'^HOOKS=\([^)]*\)', repl, text, count=1, flags=re.M)
open(path, "w").write(text)
PY
            if [[ ! -f /etc/vconsole.conf ]]; then
                echo "  note: /etc/vconsole.conf missing (sd-vconsole uses it for keymap/font)"
            fi
        fi
    else
        echo "  ok (already using systemd hook without fsck)"
    fi
fi

# ---------------------------------------------------------------------------
# 3. greetd.service drop-in (silence stdout)
# ---------------------------------------------------------------------------
echo
echo "== 3. greetd.service drop-in =="
dropin_dir=/etc/systemd/system/greetd.service.d
dropin="$dropin_dir/10-silent.conf"
dropin_content="[Service]
StandardOutput=null
StandardError=journal
"
if [[ -f "$dropin" ]] && cmp -s <(printf '%s' "$dropin_content") "$dropin"; then
    echo "  ok (already configured): $dropin"
else
    need_daemon_reload=1
    if ((DRY)); then
        echo "  [dry-run] would write $dropin"
    else
        mkdir -p "$dropin_dir"
        backup_file "$dropin"
        printf '%s' "$dropin_content" > "$dropin"
        echo "  wrote: $dropin"
    fi
fi

# ---------------------------------------------------------------------------
# 4. /etc/sysctl.d/99-silent-boot.conf (quiet kernel shutdown messages)
# ---------------------------------------------------------------------------
echo
echo "== 4. /etc/sysctl.d/99-silent-boot.conf =="
sysctl_file=/etc/sysctl.d/99-silent-boot.conf
sysctl_content="kernel.printk = 3 3 3 3
"
if [[ -f "$sysctl_file" ]] && cmp -s <(printf '%s' "$sysctl_content") "$sysctl_file"; then
    echo "  ok (already configured): $sysctl_file"
else
    need_sysctl=1
    if ((DRY)); then
        echo "  [dry-run] would write $sysctl_file"
    else
        backup_file "$sysctl_file"
        printf '%s' "$sysctl_content" > "$sysctl_file"
        echo "  wrote: $sysctl_file"
    fi
fi

# ---------------------------------------------------------------------------
# Apply runtime steps
# ---------------------------------------------------------------------------
if ((DRY)); then
    echo
    echo "Dry run complete - nothing was changed."
    echo "Apply with: sudo $0"
    exit 0
fi

echo
if ((need_mkinitcpio)); then
    echo "== Rebuilding initramfs =="
    mkinitcpio -P
fi
if ((need_daemon_reload)); then
    echo "== Reloading systemd =="
    systemctl daemon-reload
fi
if ((need_sysctl)); then
    echo "== Applying sysctl =="
    sysctl --system >/dev/null
fi

echo
echo "Done. Reboot to test the silent boot, login, and shutdown."
if ((${#backups[@]})); then
    echo "Backups created:"
    for b in "${backups[@]}"; do
        echo "  $b"
    done
fi
