#!/usr/bin/env bash
# Scientia OS — TLP laptop power optimization (compile-friendly profile)
# Usage: sudo ./tlp-setup.sh /path/to/chroot
set -euo pipefail

CHROOT="${1:-./chroot}"

if [[ ! -d "${CHROOT}/usr" ]]; then
  echo "Usage: $0 /path/to/chroot" >&2
  exit 1
fi

sudo chroot "${CHROOT}" /bin/bash <<'EOF'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y --no-install-recommends tlp tlp-rdw

cat >/etc/tlp.conf <<'TLP'
# Scientia OS — balanced battery profile with compile headroom
TLP_ENABLE=1
TLP_DEFAULT_MODE=balanced
TLP_PERSISTENT_DEFAULT=1

# Allow turbo during short parallel builds, throttle on sustained load
CPU_SCALING_GOVERNOR_ON_AC=performance
CPU_SCALING_GOVERNOR_ON_BAT=schedutil
CPU_MIN_PERF_ON_AC=40
CPU_MAX_PERF_ON_AC=100
CPU_MIN_PERF_ON_BAT=15
CPU_MAX_PERF_ON_BAT=70

# Platform profile (Intel/AMD modern laptops)
PLATFORM_PROFILE_ON_AC=performance
PLATFORM_PROFILE_ON_BAT=balanced

# Disk & SATA
DISK_IDLE_SECS_ON_AC=0
DISK_IDLE_SECS_ON_BAT=2
SATA_LINKPWR_ON_AC=max_performance
SATA_LINKPWR_ON_BAT=med_power_with_DIPM

# Runtime PM for PCIe/NVMe
RUNTIME_PM_ON_AC=on
RUNTIME_PM_ON_BAT=auto

# Wi-Fi powersave — off on AC for dev, on on battery
WIFI_PWR_ON_AC=off
WIFI_PWR_ON_BAT=on

# Prevent USB autosuspend from killing live-USB installs
USB_AUTOSUSPEND=0

TLP

systemctl enable tlp.service
EOF

echo "[scientia-tlp] TLP installed and enabled."
