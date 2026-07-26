#!/usr/bin/env bash
# Scientia OS — foolproof ISO build pipeline
# Run on Ubuntu 24.04+ host with: live-build OR manual chroot workflow below.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CHROOT="${ROOT}/build/chroot"
IMAGE="${ROOT}/build/image"
ISO_OUT="${ROOT}/build/scientia-os-1.0-amd64.iso"
LIVE_USER="ubuntu"

echo "=== Scientia OS ISO Builder ==="
echo "Root: ${ROOT}"

# ---------------------------------------------------------------------------
# 1. Inject Scientia source into chroot (run before unmounting in dev loop)
# ---------------------------------------------------------------------------
inject_sources() {
  echo "[1/6] Injecting Scientia sources into chroot..."

  sudo install -Dm755 "${ROOT}/source-code/scientia-hub/scientia-hub" \
    "${CHROOT}/usr/local/bin/scientia-hub"
  sudo install -Dm644 "${ROOT}/source-code/scientia-hub/main.py" \
    "${CHROOT}/usr/local/lib/scientia-hub/main.py"

  sudo install -Dm644 "${ROOT}/source-code/scientia-hub/autostart/scientia-hub.desktop" \
    "${CHROOT}/etc/skel/.config/autostart/scientia-hub.desktop"
  sudo install -Dm644 "${ROOT}/source-code/scientia-hub/scientia-hub.desktop" \
    "${CHROOT}/usr/share/applications/scientia-hub.desktop"

  sudo install -Dm644 "${ROOT}/source-code/calamares/modules/netinstall.yaml" \
    "${CHROOT}/etc/calamares/modules/netinstall.conf"
  sudo cp -a "${ROOT}/source-code/calamares/branding/scientia" \
    "${CHROOT}/etc/calamares/branding/"
  sudo install -Dm644 "${ROOT}/source-code/calamares/settings.conf" \
    "${CHROOT}/etc/calamares/settings.conf"
  sudo install -Dm440 "${ROOT}/source-code/calamares/sudoers-calamares" \
    "${CHROOT}/etc/sudoers.d/calamares"

  sudo install -Dm644 "${ROOT}/source-code/plymouth/scientia/scientia.plymouth" \
    "${CHROOT}/usr/share/plymouth/themes/scientia/scientia.plymouth"
  sudo install -Dm644 "${ROOT}/source-code/plymouth/scientia/scientia.script" \
    "${CHROOT}/usr/share/plymouth/themes/scientia/scientia.script"
  # Place logo.png and optional paper.png / glow.png alongside script before build.

  sudo install -Dm644 "${ROOT}/source-code/ui/gtk/scientia-overrides.css" \
    "${CHROOT}/usr/share/themes/Scientia-Dark/gtk-4.0/gtk.css"
  sudo install -Dm644 "${ROOT}/source-code/ui/gnome/gnome-shell.css" \
    "${CHROOT}/usr/share/scientia-ui/gnome-shell.css"

  sudo mkdir -p "${CHROOT}/usr/share/scientia-hub/docs"
  sudo bash "${ROOT}/source-code/scripts/debloat-chroot.sh" "${CHROOT}"
  sudo bash "${ROOT}/source-code/scripts/tlp-setup.sh" "${CHROOT}"
}

# ---------------------------------------------------------------------------
# 2. Exit chroot cleanly (manual step guard)
# ---------------------------------------------------------------------------
exit_chroot() {
  echo "[2/6] Ensure you have exited any chroot shell (Ctrl-D) before continuing."
}

# ---------------------------------------------------------------------------
# 3. Unmount virtual filesystems
# ---------------------------------------------------------------------------
unmount_chroot() {
  echo "[3/6] Unmounting bind mounts..."
  sudo umount -lf "${CHROOT}/dev/pts"  2>/dev/null || true
  sudo umount -lf "${CHROOT}/dev"      2>/dev/null || true
  sudo umount -lf "${CHROOT}/proc"     2>/dev/null || true
  sudo umount -lf "${CHROOT}/sys"      2>/dev/null || true
  sudo umount -lf "${CHROOT}/run"      2>/dev/null || true
}

# ---------------------------------------------------------------------------
# 4. mksquashfs — maximum xz compression
# ---------------------------------------------------------------------------
make_squashfs() {
  echo "[4/6] Creating compressed squashfs..."
  sudo mkdir -p "${IMAGE}/casper"
  sudo rm -f "${IMAGE}/casper/filesystem.squashfs"

  sudo mksquashfs "${CHROOT}" "${IMAGE}/casper/filesystem.squashfs" \
    -comp xz -Xbcj x86 -b 1M -Xdict-size 100% -noappend -e boot

  printf "%s" "$(sudo du -sx --block-size=1 "${CHROOT}" | cut -f1)" \
    | sudo tee "${IMAGE}/casper/filesystem.size" >/dev/null
}

# ---------------------------------------------------------------------------
# 5. Prepare GRUB / casper layout
# ---------------------------------------------------------------------------
prepare_boot() {
  echo "[5/6] Preparing boot layout..."
  sudo mkdir -p "${IMAGE}/boot/grub"
  sudo cp "${CHROOT}/boot/vmlinuz-"* "${IMAGE}/casper/vmlinuz"
  sudo cp "${CHROOT}/boot/initrd.img-"* "${IMAGE}/casper/initrd"

  sudo tee "${IMAGE}/boot/grub/grub.cfg" >/dev/null <<GRUB
set default=0
set timeout=5

menuentry "Try Scientia OS (Live)" {
  linux /casper/vmlinuz boot=casper quiet splash ---
  initrd /casper/initrd
}

menuentry "Install Scientia OS" {
  linux /casper/vmlinuz boot=casper only-ubiquity quiet splash ---
  initrd /casper/initrd
}
GRUB
}

# ---------------------------------------------------------------------------
# 6. grub-mkrescue — final bootable ISO
# ---------------------------------------------------------------------------
make_iso() {
  echo "[6/6] Generating bootable ISO..."
  sudo grub-mkrescue \
    -o "${ISO_OUT}" \
    --compress=xz \
    "${IMAGE}" \
    -volid "SCIENTIA_OS_1_0"

  echo "=== Build complete: ${ISO_OUT} ==="
  ls -lh "${ISO_OUT}"
}

case "${1:-all}" in
  inject)   inject_sources ;;
  unmount)  unmount_chroot ;;
  squash)   make_squashfs ;;
  boot)     prepare_boot ;;
  iso)      make_iso ;;
  all)
    inject_sources
    exit_chroot
    unmount_chroot
    make_squashfs
    prepare_boot
    make_iso
    ;;
  *)
    echo "Usage: $0 {inject|unmount|squash|boot|iso|all}" >&2
    exit 1
    ;;
esac
