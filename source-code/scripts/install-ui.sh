#!/usr/bin/env bash
# Scientia OS — install premium UI stack inside chroot
set -euo pipefail

CHROOT="${1:-./chroot}"

if [[ ! -d "${CHROOT}/usr" ]]; then
  echo "Usage: $0 /path/to/chroot" >&2
  exit 1
fi

run_chroot() {
  sudo chroot "${CHROOT}" /bin/bash -c "$*"
}

echo "[scientia-ui] Installing themes, extensions, and CSS overrides..."

run_chroot "export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends \
  gnome-shell-extension-manager \
  gnome-tweaks \
  dconf-cli \
  fonts-inter \
  fonts-jetbrains-mono"

# Orchis GTK theme + Tela icons (PPA on Ubuntu host — run before chroot copy if offline)
run_chroot "apt-get install -y --no-install-recommends \
  orchis-gtk-theme \
  tela-icon-theme \
  bibata-cursor-theme || true"

# Deploy Scientia CSS
sudo install -Dm644 source-code/ui/gtk/scientia-overrides.css \
  "${CHROOT}/usr/share/themes/Scientia-Dark/gtk-4.0/gtk.css"
sudo install -Dm644 source-code/ui/gnome/gnome-shell.css \
  "${CHROOT}/usr/share/scientia-ui/gnome-shell.css"
sudo mkdir -p "${CHROOT}/etc/gnome-shell/gnome-shell.css.d"
sudo ln -sf /usr/share/scientia-ui/gnome-shell.css \
  "${CHROOT}/etc/gnome-shell/gnome-shell.css.d/01-scientia.css"

# Install Burn-My-Windows + Blur-My-Shell via Extension Manager CLI (GNOME 46+)
run_chroot "gext install burn-my-windows@schneegans.github.com || true
gext install blur-my-shell@aunetx || true"

# Apply dconf defaults for new users
sudo mkdir -p "${CHROOT}/etc/dconf/db/local.d"
sudo cp source-code/ui/gnome/scientia-shell.conf \
  "${CHROOT}/etc/dconf/db/local.d/00-scientia-shell"
run_chroot "dconf update"

echo "[scientia-ui] Done."
