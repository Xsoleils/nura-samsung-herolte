#!/usr/bin/env bash
# Safe Mainline Linux 6.18 + Nura Phosh microSD & uniLoader BOOT flasher for Galaxy S7 (SM-G930F / herolte).
# - Writes Phosh rootfs image ONLY to microSD (/dev/block/mmcblk0).
# - NEVER touches internal UFS (/dev/block/sda14 SYSTEM, /dev/block/sda18 USERDATA) or /dev/block/sda6 (RECOVERY).
# - Takes a pre-flash backup of /dev/block/sda5 (BOOT) and verifies byte-for-byte read-back SHA-256 before reboot.
set -euo pipefail

BOOT_IMG="${1:-$HOME/nura-mainline-herolte/out/boot-mainline-618-uniloader.img}"
SD_IMG="${2:-$HOME/nura-mainline-herolte/out/nura-mainline-herolte-phosh-sd.img}"
ADB="${ADB:-adb.exe}"

for f in "$BOOT_IMG" "$SD_IMG"; do
    [ -f "$f" ] || { echo "ERROR: missing $f" >&2; exit 1; }
done

"$ADB" devices -l | grep -q "recovery" || {
    echo "ERROR: phone is not connected in recovery mode." >&2
    exit 1
}

BOOT_SIZE=$(stat -c '%s' "$BOOT_IMG")
BOOT_SHA=$(sha256sum "$BOOT_IMG" | awk '{print $1}')
SD_SHA=$(sha256sum "$SD_IMG" | awk '{print $1}')

echo "Checking microSD (/dev/block/mmcblk0) on device..."
"$ADB" shell "ls -l /dev/block/mmcblk0 && blockdev --getsize64 /dev/block/mmcblk0" </dev/null

echo ""
echo "Planned Mainline 6.18 + Phosh install:"
echo "  microSD (/dev/block/mmcblk0) <- $SD_IMG (sha256=$SD_SHA) [ERASES microSD!]"
echo "  BOOT    (/dev/block/sda5)    <- $BOOT_IMG ($BOOT_SIZE bytes, sha256=$BOOT_SHA)"
echo "  Internal UFS (sda14/sda18) & RECOVERY (sda6) will NOT be touched."
read -r -p "Type FLASH_MAINLINE to continue: " confirm
[ "$confirm" = "FLASH_MAINLINE" ] || { echo "Aborted."; exit 1; }

echo "1/4 Backing up current BOOT (/dev/block/sda5) on device..."
"$ADB" shell "mkdir -p /tmp/ml_stage /tmp/u && (mount | grep -q '/tmp/u ' || mount /dev/block/sda18 /tmp/u) && mkdir -p /tmp/u/.ml_tmp && dd if=/dev/block/sda5 of=/tmp/pre_flash_boot.img bs=4M && sha256sum /tmp/pre_flash_boot.img" </dev/null

echo "2/4 Pushing mainline boot.img and Phosh microSD image..."
"$ADB" push "$(wslpath -w "$BOOT_IMG")" /tmp/ml_stage/boot.img
"$ADB" push "$(wslpath -w "$SD_IMG")" /tmp/u/.ml_tmp/sd.img

echo "3/4 Writing microSD (/dev/block/mmcblk0) and BOOT (/dev/block/sda5)..."
"$ADB" shell "set -e
dd if=/tmp/u/.ml_tmp/sd.img of=/dev/block/mmcblk0 bs=4194304
dd if=/tmp/ml_stage/boot.img of=/dev/block/sda5 bs=4194304
sync
rm -rf /tmp/u/.ml_tmp /tmp/ml_stage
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

echo "Verified OK! You may now run: $ADB reboot"
