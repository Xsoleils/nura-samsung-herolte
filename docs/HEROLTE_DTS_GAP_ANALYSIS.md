# Exynos 8890 Mainline DTS Gap Analysis: `herolte` (SM-G930F) vs `hero2lte` (SM-G935F)

Source tree: `Exynos-Theseus/linux` (branch `theseus-6.18`, snapshot `2026-12-20`)
Directory: `arch/arm64/boot/dts/exynos/`

## 1. Summary

Both **Galaxy S7 (`herolte` / `SM-G930F`)** and **Galaxy S7 edge (`hero2lte` / `SM-G935F`)** share the exact same **Exynos 8890** SoC, PMICs (`s2mps16`, `max77854`, `max77838`), Wi-Fi/BT (`BCM4359` on PCIe0 + UART1), audio (`cs47l91` Madera + `max98506`), modem (`Shannon 335`), and microSD (`dw_mmc@15740000`).

However, `Exynos-Theseus/linux` currently focuses active bring-up on `exynos8890-hero2lte.dts` (+ variant overlays `-wifi.dts`, `-gpu.dts`, `-mngs.dts`, `-modem.dts`), leaving **`exynos8890-herolte.dts` 18 peripherals behind**.

## 2. Detailed Node & Compatible Diff

| Subsystem | `herolte.dts` (`SM-G930F`) | `hero2lte.dts` (`SM-G935F`) | Shared Silicon? | Porting Effort to `herolte.dts` |
| :--- | :--- | :--- | :--- | :--- |
| **Display (SimpleFB)** | `simple-framebuffer` (`1440x2560`, `0xe2a00000`, `max77838`) | Same | Same base | Already working (needs `uniLoader` `DECON_F` `HW_TRIG_EN`) |
| **Display (Native DRM)** | Not yet enabled | `decon` + `dsi` + `samsung,s6e3hf4` (curved) | **Different panel** (`herolte` = `s6e3ha3` flat WQHD) | Medium — needs `s6e3ha3` panel driver/timings |
| **GPU (Mali-T880 / Panfrost)** | `&gpu` (`455 MHz`, `s2mps16_buck6`) | `&gpu` (`-gpu.dts`) | Identical | Already present in `herolte.dts`! |
| **Touchscreen** | `samsung,s6sa552` (`&hsi2c_7`, `0x48`) | `st,fts7ad56` / `s6sa552` | Flat uses `s6sa552` | Already present in `herolte.dts`! |
| **Main PMIC** | `samsung,s2mps16-pmic` (`&hsi2c_15`) | Same | Identical | Already present |
| **Sub-PMIC / Charging / MUIC / Haptic / RGB LED** | Missing | `maxim,max77854` (`battery`, `charger`, `haptic`, `muic`, `rgb`) | **Identical** | Low — verify I2C bus/IRQ from vendor DTB (`herolte_eur_open_09.dtb`) |
| **Wi-Fi (BCM4359 PCIe)** | Missing | `&pcie0` + `&wlan_reg_on` (`-wifi.dts`) | **Identical** | Low — port `&pcie0` + regulator GPIO |
| **Bluetooth (BCM4359 UART)** | Missing | `&serial_1` + `brcm,bcm4359-bt` (`-wifi.dts`) | **Identical** | Low — port `&serial_1` + BT GPIOs |
| **Audio** | Missing | `cirrus,cs47l91` (Madera) + `maxim,max98506` + `i2s0` + `lpass` | **Identical** | Medium — verify SPI/I2C & speaker amp routing |
| **4x Mongoose M1 Big Cores** | Missing (4x A53 only) | `exynos8890-hero2lte-mngs.dts` (`CONFIG_SAMSUNG_MONGOOSE_M1_ERRATUM`) | **Identical SoC** | Low — shared SoC cluster & OPP table |
| **4G/LTE Modem (Shannon 335)** | Missing | `samsung,exynos8890-shannon335` + `hsi2c_15` batcher (`-modem.dts`) | **Identical** | Medium — requires careful PMIC batcher testing |
| **Touchkeys** | Missing | `abov,mc96ft16xx` / `cypress,hero-touchkey` | Same family | Low — verify I2C bus on `SM-G930F` |
| **microSD Storage** | `&mmc` (`15740000.mmc`, SDR104) | Same | Identical | Already present — primary mainline rootfs target |
| **Internal UFS (`155a0000.ufs`)** | Not yet enabled | Not yet enabled | Identical | High — long-term Exynos 8890 UFS PHY bring-up |

## 3. High-Impact Upstream Contribution Roadmap for `SM-G930F` (`herolte`)

1. **Milestone 1 (Boot & Phosh Bring-up):** Boot `Exynos-Theseus/linux` (`theseus-6.18`) + `ivoszbg/uniLoader` (`herolte_defconfig`) + Nura `edge` Phosh on 128 GB microSD; verify `SimpleDRM` + `Panfrost` + `s6sa552` touchscreen + USB `RNDIS`/`NCM` SSH.
2. **Milestone 2 (Charging & Battery — `max77854`):** Verify `max77854` I2C bus/GPIOs against stock `herolte_eur_open_09.dtb`, port `maxim,max77854` node to `exynos8890-herolte.dts`, test live battery percentage & charging, submit PR to `Exynos-Theseus/linux`.
3. **Milestone 3 (Wi-Fi & Bluetooth — `BCM4359`):** Port `&pcie0`, `&wlan_reg_on`, and `&serial_1` (`brcm,bcm4359-bt`) to `herolte.dts`; verify live Wi-Fi & BT on `SM-G930F`.
4. **Milestone 4 (8-Core CPU — Mongoose M1):** Enable `cpu4..cpu7` with `CONFIG_SAMSUNG_MONGOOSE_M1_ERRATUM` (respecting KPTI constraint) and verify stability.
5. **Milestone 5 (Audio & Modem):** Port Madera `cs47l91` + `max98506` audio and Shannon 335 modem nodes; verify voice/data.
