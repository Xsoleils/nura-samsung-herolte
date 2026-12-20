#!/usr/bin/env bash
# Safe Recovery ADB flasher for Samsung Galaxy S7 (herolte / SM-G930F).
# NEVER writes to /dev/block/sda6 (RECOVERY).
# Requires explicit interactive confirmation before touching /dev/block/sda5 or /dev/block/sda14.
set -euo pipefail

BOOT_IMG="${1:-$HOME/.local/var/pmbootstrap/chroot_rootfs_samsung-herolte/boot/boot.img}"
ROOTFS_IMG="${2:-$HOME/.local/var/pmbootstrap/chroot_native/home/pmos/rootfs/samsung-herolte.img}"
ADB="${ADB:-adb.exe}"

for f in "$BOOT_IMG" "$ROOTFS_IMG"; do
    if [ ! -f "$f" ]; then
        echo "ERROR: missing image: $f" >&2
        exit 1
    fi
done

if file "$ROOTFS_IMG" | grep -qi "Android sparse image"; then
    echo "Detected Android sparse rootfs image; converting via simg2img..."
    RAW_TMP="${ROOTFS_IMG%.img}.raw.img"
    simg2img "$ROOTFS_IMG" "$RAW_TMP"
    ROOTFS_IMG="$RAW_TMP"
fi

echo "Checking Recovery ADB connection..."
"$ADB" devices -l | grep -q "recovery" || {
    echo "ERROR: phone is not detected in recovery mode." >&2
    exit 1
}

BOOT_SIZE=$(stat -c '%s' "$BOOT_IMG")
BOOT_SHA=$(sha256sum "$BOOT_IMG" | awk '{print $1}')
ROOTFS_SHA=$(sha256sum "$ROOTFS_IMG" | awk '{print $1}')

echo "Planned flash:"
echo "  BOOT   (/dev/block/sda5)  <- $BOOT_IMG ($BOOT_SIZE bytes, sha256=$BOOT_SHA)"
echo "  SYSTEM (/dev/block/sda14) <- $ROOTFS_IMG (sha256=$ROOTFS_SHA)"
echo "  RECOVERY (/dev/block/sda6) will NOT be touched."
read -r -p "Type FLASH to continue: " confirm
if [ "$confirm" != "FLASH" ]; then
    echo "Aborted."
    exit 1
fi

echo "1/4 Backing up current BOOT (/dev/block/sda5) on device..."
"$ADB" shell "mkdir -p /tmp/nura_stage /tmp/u && (mount | grep -q '/tmp/u ' || mount /dev/block/sda18 /tmp/u) && mkdir -p /tmp/u/.nura_tmp && dd if=/dev/block/sda5 of=/tmp/pre_flash_boot.img bs=4M && sha256sum /tmp/pre_flash_boot.img" </dev/null

echo "2/4 Pushing images..."
"$ADB" push "$(wslpath -w "$BOOT_IMG")" /tmp/nura_stage/boot.img
"$ADB" push "$(wslpath -w "$ROOTFS_IMG")" /tmp/u/.nura_tmp/rootfs.img

echo "3/4 Writing sda14 and sda5..."
"$ADB" shell "set -e
dd if=/tmp/u/.nura_tmp/rootfs.img of=/dev/block/sda14 bs=4194304
dd if=/tmp/nura_stage/boot.img of=/dev/block/sda5 bs=4194304
sync
rm -rf /tmp/u/.nura_tmp /tmp/nura_stage
umount /tmp/u
" </dev/null

echo "4/4 Verifying BOOT read-back SHA-256 (first $BOOT_SIZE bytes)..."
READBACK_SHA=$("$ADB" shell "head -c $BOOT_SIZE /dev/block/sda5 | sha256sum" </dev/null | awk '{print $1}')
echo "  Expected: $BOOT_SHA"
echo "  Readback: $READBACK_SHA"
if [ "$READBACK_SHA" != "$BOOT_SHA" ]; then
    echo "ERROR: BOOT SHA-256 mismatch! Do NOT reboot; restore /tmp/pre_flash_boot.img!" >&2
    exit 1
fi

echo "Verified OK. You may now run: $ADB reboot"
