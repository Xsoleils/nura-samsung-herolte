# Mainline Linux 6.18 Research — Samsung Galaxy S7 (`herolte` / Exynos 8890)

Date: `2026-12-20`

## 1. Upstream Status in Nura (`gitlab.nura.eco/nura/pmaports`)

- `samsung-herolte` and `samsung-hero2lte` were archived in `device/archived/` due to relying on unmaintained downstream Linux `3.18`.
- Existing mainline Exynos kernels in `pmaports`:
  - `device/community/linux-postmarketos-exynos4`
  - `device/community/linux-postmarketos-exynos5`
  - `device/testing/linux-postmarketos-exynos7870`
  - `device/testing/linux-postmarketos-exynos850`
  - `device/testing/linux-postmarketos-exynos9820`
- **`linux-postmarketos-exynos8890` does not exist yet** and there are **0 open MRs** for `herolte`, `hero2lte`, or `exynos8890` on `gitlab.nura.eco/nura/pmaports`.

## 2. Mainline Kernel Source: `Exynos-Theseus/linux` (`theseus-6.18`)

- Repository: `https://github.com/Exynos-Theseus/linux` (branch: `theseus-6.18`, actively maintained as of `2026-12-20`).
- Bootloader helper: `https://github.com/Exynos-Theseus/theseus-uboot` (`exynos-mobile_defconfig`, branch: `theseus-v2026.07-rc4`).
- Reference device tree files in `arch/arm64/boot/dts/exynos/`:
  - `exynos8890.dtsi`
  - `exynos8890-pinctrl.dtsi`
  - `exynos8890-herolte.dts` (`model = "Samsung Galaxy S7 (SM-G930F)"`, `compatible = "samsung,herolte", "samsung,exynos8890"`)
  - `exynos8890-hero2lte.dts` + `-gpu.dts`, `-mngs.dts`, `-modem.dts`, `-wifi.dts`

## 3. Hardware Matrix (`exynos8890-herolte.dts` vs `exynos8890-hero2lte.dts`)

| Subsystem | `exynos8890-herolte.dts` | `exynos8890-hero2lte.dts` | Notes |
| :--- | :--- | :--- | :--- |
| Display (`simple-framebuffer`) | Present (`1440x2560`, `0xe2a00000`, `a8r8g8b8`) | Present | Keeps S-Boot panel active via `max77838` supplies |
| GPU (Mali-T880 / Panfrost) | Present (`455 MHz`, `s2mps16_buck6`) | Present (`-gpu.dts`) | Requires `clk_ignore_unused pd_ignore_unused regulator_ignore_unused` |
| Touchscreen (`samsung,s6sa552`) | Present (`&hsi2c_7`, `0x48`) | Present | Driver updated `2026-12-19` |
| PMIC (`s2mps16` + `max77838`) | Present | Present | Regulators & clocks wired |
| Buttons (`gpio-keys`) | Present (Power, VolUp, VolDown) | Present | `pinctrl_alive` |
| microSD (`dw_mmc@15740000`) | Present (`&mmc`, SDR104) | Present | Primary rootfs boot target on mainline |
| USB OTG / Peripheral (`dwc3`) | Present (`&usbdrd30`, high-speed peripheral) | Present | Enables USB networking / SSH (`172.16.42.1`) |
| Console / Debug | `ramoops@92000000`, `&serial_4` | Same | `console=tty0` for on-screen kernel logs |
| Wi-Fi / BT / Audio / Shannon 335 Modem | Not yet ported into `herolte.dts` | Present (`-wifi.dts`, `-modem.dts`, Madera audio) | Next high-value contribution: port board-verified nodes to `herolte.dts` |
| Internal UFS (`155a0000.ufs`) | Not yet enabled | Not yet enabled | Mainline boots from microSD until Exynos 8890 UFS PHY/controller is brought up |

## 4. Boot Chain Constraints on `SM-G930F` (S-Boot)

- Samsung S-Boot only boots Android boot image header v0 from `BOOT` (`/dev/block/sda5`, 40 MiB).
- `Exynos-Theseus` uses a secondary loader (`theseus-uboot` / Theseus packer) to pass the mainline DTB (`/chosen/bootargs`) and ARM64 `Image` cleanly without S-Boot clobbering the device tree.
- Required kernel cmdline flags on mainline bring-up:
  `console=tty0 clk_ignore_unused pd_ignore_unused regulator_ignore_unused cma=128M`

## 5. Next Steps for Track 2 (`device/testing/`)

1. Verify Track 1 (`3.18.140` downstream) boots to USB SSH (`172.16.42.1`) and console on `SM-G930F`.
2. Prepare a microSD card for mainline testing so internal UFS (Ubuntu Touch `24.04`) stays untouched or easily restorable.
3. Build `Exynos-Theseus/linux` (`theseus-6.18`) with `exynos8890-herolte.dtb` + `theseus-uboot` and package `device/testing/linux-postmarketos-exynos8890` + `device/testing/device-samsung-herolte` (modeled after `device/testing/linux-postmarketos-exynos9820`).
4. Fork `nura/pmaports` on `gitlab.nura.eco` and submit a clean, hardware-verified MR.
