#!/usr/bin/env bash
set -euo pipefail

PMAPORTS_DIR="${PMAPORTS_DIR:-$HOME/nura-work/pmaports}"
PMB="${PMB:-$HOME/.local/bin/pmbootstrap}"

if [ ! -d "$PMAPORTS_DIR" ]; then
    echo "ERROR: pmaports directory not found at $PMAPORTS_DIR" >&2
    exit 1
fi

cd "$PMAPORTS_DIR"
echo "=== [1/3] Building firmware, kernel, and device packages ==="
"$PMB" --details-to-stdout build \
    firmware-samsung-hero \
    linux-samsung-herolte \
    device-samsung-herolte

echo "=== [2/3] Generating rootfs and boot.img ==="
"$PMB" --details-to-stdout install

echo "=== [3/3] Output checksums ==="
BOOT_IMG="$HOME/.local/var/pmbootstrap/chroot_rootfs_samsung-herolte/boot/boot.img"
ROOTFS_IMG="$HOME/.local/var/pmbootstrap/chroot_native/home/pmos/rootfs/samsung-herolte.img"
ls -lh "$BOOT_IMG" "$ROOTFS_IMG"
sha256sum "$BOOT_IMG" "$ROOTFS_IMG"
