# Nura (postmarketOS) — Samsung Galaxy S7 (`herolte` / `SM-G930F`)

Open-source port workspace for running **Nura** (formerly **postmarketOS**) on the **Samsung Galaxy S7 Exynos** (`SM-G930F` / `herolte`, Exynos 8890).

## Two-Track Porting Status

| Track | Kernel | Storage | Target Nura Tier | Verified Status |
| :--- | :--- | :--- | :--- | :--- |
| **Track 1 — Downstream Bring-up** | Linux `3.18.140` (`8890q/android_kernel_samsung_universal8890`) | Internal UFS (`sda14`, 4096B sectors) | `device/downstream/` | **Booted live on `SM-G930F`!** `Nura edge` + `X.Org` + `LightDM` + `Xfce4` desktop + `dropbear` SSH + `wlan0` detected |
| **Track 2 — Mainline Bring-up** | Linux `6.18.64` (`Exynos-Theseus/linux`, `theseus-6.18`) + `ivoszbg/uniLoader` | microSD (`mmcblk0`, 512B sectors) | `device/testing/` (`linux-postmarketos-exynos8890`) | **Built & verified on PC:** `Image` (32 MB) + `exynos8890-herolte.dtb` (35 KB) + `uniLoader` `boot.img` (31.78 MiB ≤ 40 MiB) + `pmbootstrap kconfig check` **PASS (0 errors)** + `Phosh` + `Panfrost` SD image ready |

## Track 1 Root-Cause Fixes (Hardware-Verified on `SM-G930F`)

1. **4096-byte UFS Sector Size (`device-samsung-herolte/deviceinfo`):** Added `deviceinfo_rootfs_image_sector_size="4096"` so `pmbootstrap` generates a 4K-sector GPT matching Exynos 8890 UFS (`logical_block_size=4096`).
2. **Legacy Linux `3.18` Subpartition Mapping (`main/postmarketos-initramfs`):** Linux `3.18` lacks `LOOP_SET_DIRECT_IO` (4.4+) and `LOOP_SET_BLOCK_SIZE` (4.14+), BusyBox `fdisk` fails on 4K GPT, and Alpine `kpartx` blocks waiting for `udevd` in stage-1 `mdev`. Added a clean `losetup -f -o` fallback in `mount_subpartitions()` ([0001-initramfs-losetup-offset-fallback-for-legacy-4k-ufs.patch](pmaports-overlay/main/postmarketos-initramfs/0001-initramfs-losetup-offset-fallback-for-legacy-4k-ufs.patch)).
3. **USB Networking (`rndis0` vs `usb0`):** Exynos `3.18` `android_usb` names the RNDIS interface `rndis0`, whereas Nura OpenRC only enables `unudhcpd.usb0`. Added `10-herolte-rndis.start` + `unudhcpd.rndis0`.
4. **Display Manager Conflict:** Removed conflicting `tinydm` and blanking hook so `LightDM` + `X.Org` (`fbdev`) + `msm-fb-refresher` render `Xfce4` cleanly.

## Documentation & Overlay Layout

- [docs/MAINLINE_618_RESEARCH.md](docs/MAINLINE_618_RESEARCH.md) — Exynos 8890 mainline `6.18` architecture, `uniLoader` `DECON_F` `HW_TRIG_EN`, and boot chain.
- [docs/HEROLTE_DTS_GAP_ANALYSIS.md](docs/HEROLTE_DTS_GAP_ANALYSIS.md) — Complete peripheral-by-peripheral diff of `exynos8890-herolte.dts` vs `exynos8890-hero2lte.dts` (Wi-Fi/BT, `max77854` battery/charging, Madera audio, Mongoose M1, Shannon 335 modem).
- `pmaports-overlay/device/downstream/` — Verified Track 1 (`3.18`) packages.
- `pmaports-overlay/device/testing/` — Draft Nura `testing`-tier `linux-postmarketos-exynos8890` (`LLVM=1`, `kconfig check` PASS) and `device-samsung-herolte` packages.
- `scripts/build-nura-herolte.sh` & `scripts/flash-via-recovery.sh` — Reproducible build and safe Recovery `adb` flashing helper (auto-unsparses with `simg2img`, pre-flash `BOOT` backup, byte-for-byte `SHA-256` verification, never touches `RECOVERY` `/dev/block/sda6`).
