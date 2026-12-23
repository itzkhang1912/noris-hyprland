#!/usr/bin/env bash
# Low-RAM laptop tuning for Arch + Hyprland.
# Every file that changes is backed up first as <file>.bak-<timestamp>.
#
# Usage:
#   sudo ./apply-performance-tweaks.sh              # memory tuning only
#   sudo ./apply-performance-tweaks.sh --with-boot  # also drop the plymouth splash
#
# Restore a file:  sudo cp -a /etc/xxx.bak-<timestamp> /etc/xxx
# then:            sudo sysctl --system && sudo systemctl restart earlyoom

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "Run me with sudo." >&2
    exit 1
fi

# ---- tweakables (defaults suit a 4 GB laptop) ---------------------------
ZRAM_PERCENT=75        # % of RAM used as compressed swap
ZRAM_MAX_MB=4096       # hard cap regardless of RAM
EARLYOOM_MIN_AVAIL=10  # act when less than this % of memory is available
EARLYOOM_MIN_SWAP=10   # ...or less than this % of swap
# On a 16 GB+ machine you can skip this script entirely, or lower
# ZRAM_PERCENT (e.g. 50) and raise the earlyoom thresholds.

stamp=$(date +%Y%m%d-%H%M%S)
with_boot=0
[ "${1:-}" = "--with-boot" ] && with_boot=1

backup() {
    if [ -e "$1" ]; then
        cp -a "$1" "$1.bak-$stamp"
        echo "  backup: $1.bak-$stamp"
    fi
}

echo "== 1. zram: ${ZRAM_PERCENT}% of RAM (max ${ZRAM_MAX_MB} MiB), zstd =="
conf=/etc/systemd/zram-generator.conf
backup "$conf"
mkdir -p "$(dirname "$conf")"
cat > "$conf" <<EOF
[zram0]
compression-algorithm = zstd
zram-size = min(ram * $ZRAM_PERCENT / 100, $ZRAM_MAX_MB)
EOF
swap_used_kb=$(awk '/^SwapTotal:/{t=$2} /^SwapFree:/{f=$2} END{print t-f}' /proc/meminfo)
if [ "${swap_used_kb:-0}" -gt 200000 ]; then
    echo "  zram has $((swap_used_kb / 1024)) MiB in use - skipping the live resize (applies on next boot)."
else
    swapoff /dev/zram0 2>/dev/null || true
    systemctl daemon-reload
    systemctl restart systemd-zram-setup@zram0.service || true
    swapon /dev/zram0 2>/dev/null || true
    zramctl || true
    swapon --show || true
fi

echo "== 2. reclaim tuning for compressed swap =="
sysctl_file=/etc/sysctl.d/99-zram-tuning.conf
backup "$sysctl_file"
cat > "$sysctl_file" <<'EOF'
# zram tuning: smoother reclaim with compressed swap
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
EOF
sysctl --system >/dev/null
echo "  $(sysctl -n vm.watermark_boost_factor) / $(sysctl -n vm.watermark_scale_factor)"

echo "== 3. earlyoom: never kill the session, prefer the biggest hog =="
earlyoom_file=/etc/default/earlyoom
backup "$earlyoom_file"
sed -i 's/^EARLYOOM_ARGS=/# EARLYOOM_ARGS=/' "$earlyoom_file"
avoid="(^|/)(init|systemd|Xorg|sshd|Hyprland|fcitx5)\$"
cat >> "$earlyoom_file" <<EOF
EARLYOOM_ARGS="-r 3600 -n -m $EARLYOOM_MIN_AVAIL -s $EARLYOOM_MIN_SWAP --avoid '$avoid'"
EOF
systemctl restart earlyoom
systemctl is-active earlyoom

if [ "$with_boot" -eq 1 ]; then
    echo "== 4. boot: remove the plymouth splash =="
    cmdline=/etc/kernel/cmdline
    backup "$cmdline"
    sed -i 's/ *splash//' "$cmdline"
    echo "  new cmdline: $(cat "$cmdline")"
    mkinitcpio -P
else
    echo "== 4. boot splash left alone (use --with-boot to remove it) =="
fi

cat <<'EOF'

Done. Optional manual cleanups (each one saves a few MiB):
  sudo pacman -Rns polkit-gnome      # hyprpolkitagent is the active agent now
  sudo pacman -Rns thermald         # kernel thermal management is enough on Skylake
  sudo systemctl disable --now bluetooth   # if you rarely use it

Undo:
  sudo cp -a /etc/systemd/zram-generator.conf.bak-<stamp> /etc/systemd/zram-generator.conf
  sudo cp -a /etc/sysctl.d/99-zram-tuning.conf.bak-<stamp> /etc/sysctl.d/99-zram-tuning.conf
  sudo cp -a /etc/default/earlyoom.bak-<stamp> /etc/default/earlyoom
  sudo sysctl --system && sudo systemctl restart earlyoom
EOF
