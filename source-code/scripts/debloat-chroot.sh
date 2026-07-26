#!/usr/bin/env bash
# Scientia OS — chroot debloat script
# Run INSIDE the chroot or pass chroot path as $1 from host.
# Usage (host): sudo ./debloat-chroot.sh /path/to/chroot
set -euo pipefail

CHROOT="${1:-}"

if [[ -n "${CHROOT}" ]]; then
  exec sudo chroot "${CHROOT}" /bin/bash -c "$(sed '1,/^# CHROOT_CUTOFF$/d' "$0")"
fi

# CHROOT_CUTOFF — everything below executes inside the chroot.

export DEBIAN_FRONTEND=noninteractive

echo "[scientia-debloat] Purging indexers, snaps, and locale bloat..."

# --- Tracker / indexer daemons (major RAM consumers on GNOME) ---
apt-get purge -y \
  tracker \
  tracker-extract \
  tracker-miner-fs \
  tracker-miner-rss \
  tracker-miner-apps \
  zeitgeist-core \
  zeitgeist-datahub \
  localsearch \
  2>/dev/null || true

apt-get purge -y 'libtracker*' 2>/dev/null || true

# --- Snap subsystem (not used on Scientia — flat deb-only policy) ---
if command -v snap >/dev/null 2>&1; then
  snap list 2>/dev/null | awk 'NR>1 {print $1}' | while read -r pkg; do
    snap remove --purge "${pkg}" 2>/dev/null || true
  done
fi

apt-get purge -y \
  snapd \
  gnome-software-plugin-snap \
  2>/dev/null || true

apt-get autoremove -y --purge

# --- Remove orphaned recommends from minimal install ---
apt-get purge -y \
  apport \
  apport-symptoms \
  whoopsie \
  popularity-contest \
  ubuntu-report \
  ubuntu-advantage-tools \
  ubuntu-advantage-desktop-daemon \
  rhythmbox \
  totem \
  gnome-games \
  aisleriot \
  five-or-more \
  four-in-a-row \
  gnome-2048 \
  gnome-chess \
  gnome-mahjongg \
  gnome-mines \
  gnome-nibbles \
  gnome-robots \
  gnome-sudoku \
  gnome-taquin \
  gnome-tetravex \
  hitori \
  iagno \
  lightsoff \
  quadrapassel \
  swell-foop \
  tali \
  2>/dev/null || true

# --- Language packs: keep English only ---
apt-get purge -y 'language-pack-*' 2>/dev/null || true
apt-get install -y --no-install-recommends language-pack-en language-pack-gnome-en

# Re-run locale-gen with minimal set
sed -i '/^[^#]/d' /etc/locale.gen
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen

# --- Clean caches ---
apt-get clean
rm -rf /var/lib/apt/lists/*
rm -rf /tmp/* /var/tmp/*
rm -rf /var/cache/snapd 2>/dev/null || true
rm -rf /var/lib/snapd 2>/dev/null || true

# Mask tracker services if any remain
systemctl mask tracker-miner-fs-3.service 2>/dev/null || true
systemctl mask tracker-extract-3.service 2>/dev/null || true
systemctl mask tracker-writeback-3.service 2>/dev/null || true

echo "[scientia-debloat] Complete. Reclaimed space and reduced background RAM usage."
