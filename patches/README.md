# Upstream Kernel & uniLoader Patches (`samsung-herolte` / `SM-G930F`)

These patches target **Mainline Linux `6.18.64` (`Exynos-Theseus/linux`, `theseus-6.18`)** and **`ivoszbg/uniLoader`** for Samsung Galaxy S7 Exynos (`SM-G930F` / `herolte`, hardware rev 9).

## Patch Inventory & Verification Status

1. **[0001-arm64-dts-exynos8890-herolte-s2mpb02-s6sa552-mmc.patch](0001-arm64-dts-exynos8890-herolte-s2mpb02-s6sa552-mmc.patch)**
   - Adds `s2mpb02@59` sub-PMIC on `&hsi2c_9` with `sub_pmic_irq` (`gpi2-6`) under `&pinctrl_fsys0` (`pinctrl@10e60000`) — provides `s2mpb02_ldo18` (`vmmc`, 2.8V), `s2mpb02_ldo16` (`TOUCH_VDD_3.3V`), `buck1`, and `buckboost`.
   - Adds `touchscreen-size-x = <4096>; touchscreen-size-y = <4096>;` to `s6sa552` (`touchscreen@48`), fixing `-EINVAL` probe failure.
   - Configures `&mmc` with `s2mpb02_ldo18`, `s2mps16_ldo2`, `tflash_en` (`gpa3-7` LOW), `no-1-8-v`, and `100 MHz` `ciu` (`25 MHz` bus speed, `div = 32` at 400 kHz init to avoid 8-bit `SDMMC_CLKDIV` overflow).
   - **Live Hardware Status:** Verified on `SM-G930F` (`s2mpb02@0x59 ID=0x08 L18CTRL=0x58`, `Samsung S6SA552 touchscreen as .../input1`, `Panfrost 1.4.0 Mali-T880`, `mmcblk0: mmc0:d555 SC128 119 GiB`).

2. **[0002-mmc-dw_mmc-exynos8890-fmp-smu-burst-hwacg.patch](0002-mmc-dw_mmc-exynos8890-fmp-smu-burst-hwacg.patch)**
   - Calls Exynos 8890 EL3 `SMC_CMD_FMP` (`0xC2001810, FMP_SECURITY=0x8, EMMC2_FMP=0x15741000, FMP_DESC_OFF=0x0`) and programs `MPSBEGIN0`/`MPSEND0`/`MPSCTRL0` (`DWMCI_MPSCTRL_BYPASS = 0xf1`) on `MMC_POWER_UP` (after `dw_mci_ctrl_reset`).
   - Adds `DW_MMC_QUIRK_EXTENDED_TMOUT`, `AXI_BURST_LEN` (`0x0b4`, `0x7 << 24`), and `FORCE_CLK_STOP` (`0x0b0 BIT(4)`) HWACG control matching the vendor `3.18` `dw_mmc-exynos.c` driver.
   - Caps `dw_mci_adjust_fifoth()` DMA burst size to `msize <= 3` (16-beat max burst on Exynos 8890 AHB/AXI master; mainline picked `msize = 4` / 32-beat burst for `blksz = 512`, stalling DMA with `RINTSTS=0x200` `SDMMC_INT_DRTO` and `IDSTS64=0`).
   - Forces `DMA_BIT_MASK(32)` (SWIOTLB in Bank 0 RAM) to avoid 36-bit Bank 1 (`0x8_80000000`) DMA addressing issues.
   - **Live Hardware Status:** `SMC_CMD_FMP ret=0` and `mpsctrl0=0xf1` verified live; `msize <= 3` burst cap built (`SHA-256: 40adfbe47bd3067f295374ced7f277950b5790c8781c3af3d5cd40075942b22d`) and pending live boot test on hardware.

3. **[0003-uniloader-herolte-payload-entry-0x94000000.patch](0003-uniloader-herolte-payload-entry-0x94000000.patch)**
   - Moves `CONFIG_PAYLOAD_ENTRY` from `0x90000000` to `0x94000000` in `configs/herolte_defconfig`.
   - **Root Cause:** On `SM-G930F`, `ramoops@92000000` sits at `0x90000000 + 32 MiB` (alongside S-Boot `sec_tima_log@92e02000`, `sec_avc_log@93004000`). Any uncompressed ARM64 `Image` > 32 MiB loaded at `0x90000000` had its live `.data`/tracepoint memory overwritten by `ramoops`, causing a `0.224s` kernel Oops and `fb_set_par -16`. Moving to `0x94000000` clears all S-Boot reserved regions cleanly.
   - **Live Hardware Status:** Verified on `SM-G930F` (zero Oops, clean 4-Tux `simpledrm` console + `Panfrost` + `s6sa552` + BusyBox initramfs).
