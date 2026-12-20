# Nura (postmarketOS) — Samsung Galaxy S7 (`herolte` / `SM-G930F`)

Open-source port workspace for running **Nura** (formerly **postmarketOS**) on the **Samsung Galaxy S7 Exynos** (`SM-G930F` / `herolte`, Exynos 8890).

## Two-Track Porting Plan

| Track | Kernel | Storage | Target Nura Tier | Status |
| :--- | :--- | :--- | :--- | :--- |
| **Track 1 — Downstream Revive** | Linux `3.18.140` (`8890q/android_kernel_samsung_universal8890`) | Internal UFS (`sda14`) | `device/downstream/` | Packages built (`boot.img` + `samsung-herolte.img` 713 MB), ready for hardware boot test |
| **Track 2 — Mainline Bring-up** | Linux `6.18` (`Exynos-Theseus/linux`, `theseus-6.18`) | microSD (`dw_mmc@15740000`, UFS WIP) | `device/testing/` (`linux-postmarketos-exynos8890`) | Research complete; `exynos8890-herolte.dts` present upstream, `APKBUILD` + `theseus-uboot` integration next |

See [docs/MAINLINE_618_RESEARCH.md](docs/MAINLINE_618_RESEARCH.md) for the full technical breakdown of `Exynos-Theseus/linux` (`theseus-6.18`) and how `herolte` maps to Nura `device/testing/`.

## Repository Layout

- `pmaports-overlay/device/downstream/` — Revived `device-samsung-herolte`, `linux-samsung-herolte` (including `03-fix-syncookies-mptcp.patch`), and `firmware-samsung-hero` packages for `gitlab.nura.eco/nura/pmaports`.
- `docs/MAINLINE_618_RESEARCH.md` — Exynos 8890 mainline Linux `6.18` hardware matrix, boot chain, and upstreaming checklist.
- `scripts/build-nura-herolte.sh` — Reproducible WSL2/Linux build script using `pmbootstrap`.
- `scripts/flash-via-recovery.sh` — Safe Recovery `adb` flashing helper with pre-flash `BOOT` backup and read-back `SHA-256` verification.

## Quick Build (WSL2 / Linux)

```bash
# Assumes ~/nura-work/pmaports and ~/nura-work/pmbootstrap are cloned from gitlab.nura.eco/nura/
./scripts/build-nura-herolte.sh
```

Outputs:
- Boot image: `~/.local/var/pmbootstrap/chroot_rootfs_samsung-herolte/boot/boot.img`
- Rootfs image: `~/.local/var/pmbootstrap/chroot_native/home/pmos/rootfs/samsung-herolte.img`

## Safety Notes

- Never write to `/dev/block/sda6` (`RECOVERY`).
- Always keep a verified backup of `/dev/block/sda5` (`BOOT`) and `/dev/block/sda14` (`SYSTEM`) before testing.
- On Windows, flashing via **Recovery `adb`** avoids `usbipd` / Download Mode `Code 43` port reset issues.
