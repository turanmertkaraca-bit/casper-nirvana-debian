# 01 — Hardware & Device Inventory + Firmware
_Generated 2026-12-29 by subagent 01. Read-only analysis._

## Scope & method
Read-only inspection of live system on `casper-n220` (kernel `6.12.122+deb13-amd64`):
- SMBIOS/DMI: `/sys/class/dmi/id/*`, `sudo -n dmidecode -t system,bios,baseboard,chassis,memory,processor,22` (serials/UUIDs/asset tags redacted).
- CPU/memory: `lscpu`, `/proc/cpuinfo`, `/sys/devices/system/cpu/vulnerabilities/*`, `/sys/devices/system/cpu/cpu0/cpufreq/*`, `free`, `/proc/meminfo`, `iucode_tool -l /lib/firmware/intel-ucode/06-37-08`.
- Buses/devices: `lspci -nnk`, `lsusb -t`, `lsusb`, `/sys/bus/{pci,platform,i2c,iio,sdio,serial}/devices`, `/sys/class/input/*`.
- Storage: `lsblk`, `/sys/block/mmcblk1/device/*`, `/dev/disk/by-id`, `mount`, `df -hT`.
- Sensors/power: `/sys/class/{thermal,hwmon,power_supply,leds,backlight,mmc_host}`, `/sys/class/watchdog`, `/sys/class/tpm`, `/sys/class/drm`.
- Firmware: `/sys/firmware/acpi/tables*`, `/sys/firmware/efi/*`, `efivars` listing, `efibootmgr -v`, `sudo -n dmesg`, `sudo -n journalctl -b -k`, `lsmod`, `dpkg-query`, `systemctl status`.

## Current state (verified)
**System identity (DMI):** CASPER BILGISAYAR SISTEMLERI A.S, product `CASPER NIRVANA N220`, board `CASPER NIRVANA N220` rev 1.2, chassis Notebook, BIOS vendor CASPER / Insyde, version `CB1015.1.03.017` (BIOS revision 8.28), date `09/11/2015`, SMBIOS 2.8. DMI Type 41 claims onboard IGD "Status: Disabled" while i915 actively drives the panel (cosmetic firmware bug). CPU serial/UUID/board serial redacted.

**CPU:** Intel Atom Z3735F (family 6, model 55 / 0x37, stepping 8, sig 0x30678), 4C/4T @ 1.33 GHz (max 1.33 GHz, min 500 MHz), VT-x present, 64-bit capable. Microcode: current `0x838`, updated early at boot from `0x832`; `iucode_tool` shows package `intel-microcode 3.20260925.1~deb13u1` contains rev `0x0838` (2019-04-22) as latest for 0x30678. CPUfreq driver `intel_cpufreq`, governor `schedutil`, all 4 cores at 1333 MHz at sample time. Kernel mitigation status (with `mitigations=off` on cmdline): **Vulnerable** to Meltdown, MDS (SMT vulnerable), Spectre v1, Spectre v2; Mmio stale data "Unknown: No mitigations"; all other CVEs "Not affected".

**Memory:** 2 GB DDR3-1333 SODIMM in DIMM0 (32-bit total/data width per DMI), DIMM1 empty, max 4 GB. `MemTotal 1,957,664 kB` (1.9 GiB), ~998 MiB used, ~913 MiB available; swap is zram0 2 GiB, ~541 MiB used. No swap file/partition.

**PCI (5 functions, all bound):**
| Dev | ID | Class | Driver |
|---|---|---|---|
| 0000:00:00.0 | 8086:0f00 | Host bridge | iosf_mbi_pci |
| 0000:00:02.0 | 8086:0f31 | VGA (Valleyview, DSI panel 800x1280) | i915 |
| 0000:00:14.0 | 8086:0f35 | USB xHCI 1.0 (6 ports) | xhci_hcd |
| 0000:00:1a.0 | 8086:0f18 | Trusted Execution Engine | mei_txe |
| 0000:00:1f.0 | 8086:0f1c | ISA/LPC bridge | lpc_ich |

**USB (lsusb -t):** Bus 001 (480M) → Genesys Logic 05e3:0608 hub (4 ports) → SINO WEALTH 258a:6a88 USB keyboard (HID keyboard + mouse, `usbhid`/`itetech`). Bus 002 (5G, root only). No internal USB devices; the external keyboard appears needed for input (tablet has no built-in keyboard).

**Block storage:**
| Device | Size | Type | FS/mount | Notes |
|---|---|---|---|---|
| mmcblk1 (032GE4) | 29.1 GiB | eMMC HS200 | — | fwrev 06/2015, life_time=0x01 (0–10% used), pre_eol_info=0x01 (normal); RPMB chardev present |
| mmcblk1p1 | 512 MiB | part | vfat, mounted `/efi` (automount), fmask 0077 | FAT dirty (see #5) |
| mmcblk1p2 | 28.6 GiB | part | ext4 `/`, 67% used (18G/29G) | root device |
| mmcblk1boot0/boot1 | 4 MiB each | eMMC boot | — | unused/not mounted |
| zram0 | 2 GiB | swap | active | |

Three SDHCI hosts: mmc0 = SDIO Wi-Fi (RTL8723BS, SDIO `mmc0:0001:1`), mmc1 = eMMC, mmc2 = microSD slot (empty).

**I2C / platform devices:**
| ACPI/I2C device | Driver | State |
|---|---|---|
| i2c-FTSC1000:00 (touchscreen, FocalTech) | i2c_hid_acpi + hid-multitouch | bound; input7 (touch) + input9 "UNKNOWN" (secondary node) |
| i2c-MMA8653:00 (accelerometer) | mma8653_accel (out-of-tree, unsigned) | bound; iio:device0 `mma8653`, buffer enabled, trigger `mma8653-dev0`, iio-sensor-proxy running |
| i2c-INT33F4:00 (AXP288 PMIC) | axp20x-i2c | bound; fuel gauge, charger, ADC, PEK, extcon |
| i2c-10EC5640:00 (RT5640 codec) | rt5640 (bytcr_rt5640) | bound (audio domain) |
| i2c-OVTI2680:00 and :01 (OV2680 camera) | ov2680 module loaded, **no driver bound** | deferred probe pending: "waiting for fwnode graph endpoint"; no `/dev/video*` or `/dev/media*` |

Platform: `80860F28:00` (SST audio), `INT33BB:00` (SDIO), `80860F14:00/02` (SDHCI), `INT33FC:00-02` (byt_gpio), `INTCFD9:00` (gpio-keys 0/1), `wdat_wdt`, `INT3400/3403/3406` thermal, `MSFT0101:00`/TPM2 table → tpm_crb (TPM 2.0, `/dev/tpm0`, `/dev/tpmrm0`), `mei_txe` (`/dev/mei0`, fw_ver 0:0.0.0.0), `WMI`/`video`. Unbound platform nodes are mostly absent-SKU ACPI stubs (INT33BD MBID, INT33FE BMDR, PNP0C0A BMBT, INT3396 PEPD, INT3407 TPWR, hdmi-lpe-audio, intel-spi, ACPI0003 ADP1); coretemp exposes 4 core temps via hwmon, lid switch works, PNP0C0A:01 status not present.

**Input devices:** FTSC1000 touchscreen (input7 touchscreen + input9 UNKNOWN), gpio-keys x2 (volume/power?), axp20x-pek (power key), Lid Switch, Video Bus, PC Speaker, bytcr-rt5640 Headset jack, SINO WEALTH USB keyboard+mouse, `casper-enter-unlock` virtual input.

**Sensors / power / LEDs / backlight:**
- Thermal zones: acpitz 45.1 °C (no trip points), INT3400 20 °C (disabled), STI1 45.15 °C, SXP1 45.15 °C, STR2 **-273.15 °C** (bogus/absent), TCPU 57 °C (policy user_space, passive trip 85.05 °C), soc_dts0 55 °C, soc_dts1 55 °C (critical 85 °C, passive trip at 0 °C, policy step_wise). coretemp 57 °C on all 4 cores; axp288 ADC present. Cooling devices: Processor x4 state 0/10, intel_powerclamp 0/100; **TCHG 3/3, TCH1 1/1, TCH2 3/3, TDSP 8/8** (all at max_state).
- Battery: `axp288_fuel_gauge`, Li-ion, status Charging, capacity 98 %, voltage 4.188 V (design 4.2 V), `charge_full=7,099,456` µAh, `charge_now=7,098,000` µAh, `current_now=0`, health Good. No `charge_full_design` and no cycle count exposed.
- Charger/AC: `axp288_charger`, type USB, online=1, present=1, health Good, input current limit 2 A. No dedicated AC power_supply; ACPI `ADP1` (ACPI0003:00) unbound/empty.
- Backlight: single `intel_backlight` (max 100, was 0 because display idle/DPMS Off); LEDs only USB keyboard capslock/numlock/scrolllock. No ambient-light sensor instantiated.
- Watchdog: `wdat_wdt` active, timeout 60 s, pretimeout 0, nowayout 0, min 1/max 409 s; systemd uses /dev/watchdog0 with 1 min timeout.
- DRM: card0, DSI-1 800x1280 connected (currently DPMS Off/disabled due to idle), plus unused DP-1/DP-2/HDMI-A-1/HDMI-A-2 connectors.

**Firmware / ACPI / EFI:**
- ACPI tables present: APIC, BGRT, CSRT, DBG2, DSDT (63 kB), FACP, FACS, FPDT, HPET, LPIT, MCFG, MSDM, OEM0, SLIC, SSDT1–8, TCPA, TPM2, UEFI1–2, WDAT; dynamic SSDT9/SSDT10; no data tables. `MSDM`/`SLIC`/`OEM0` present (OEM Windows licence markers; values not inspected).
- EFI: 32-bit UEFI (`fw_platform_size=32`), fw_vendor binary blob, `intel-microcode` early load works. efivars count 81, efivarfs mounted rw. `SecureBoot` and `SetupMode` vars exist but are **zero-length** (attrs 0x6, no payload) → state unreadable; no `mokutil`; kernel lockdown `[none] integrity confidentiality`. `SecureBootEnforce`, `SecureFlashInfo` OEM vars exist. BootOrder `0003 (CasperOS), 0002 (EFI Embedded MMC), 0001 (Windows Recovery), 2001-2003`; BootCurrent 0003, timeout 2 s.
- ESRT: 1 resource (`fw_class ffd4675e-ff47-46d9-ac24-8b331f937737`), `fw_version=0x54480058` (1414004824 — does not correspond to BIOS ver 8.28), `last_attempt_version=0`, `last_attempt_status=0`. No `/sys/class/firmware-attributes`, no `fwupd`/`fwupdmgr` or `flashrom` installed.
- Dmesg firmware bugs/warnings: `acpi PNP0A08:00: fail to add MMCONFIG information, can't access extended configuration space under this bridge` + `_OSC: platform retains control of PCIe features (AE_ERROR)`; `PCI: [Firmware Info]: ECAM [mem 0xe0000000-0xe3ffffff] not reserved in ACPI motherboard resources`; `byt_gpio INT33FC:00: [Firmware Bug]: Pin 92/93: DIRECT_IRQ_EN set but no IRQ assigned, clearing`; `ACPI: thermal: [Firmware Bug]: No valid trip points!`; `hpet: number irqs doesn't agree with number of timers`; `msr: Write to unrecognized MSR 0x1a0 by casper-eist`; `mma8653_accel: loading out-of-tree module taints kernel` / `module verification failed`; `r8723bs: module is from the staging directory`; `FAT-fs (mmcblk1p1): Volume was not properly unmounted` (twice). Kernel tainted value 13380 (0x3444). Dmesg `i915`: Valleyview display v7, HDaudio not detected → LPE audio, fbcon i915drmfb; dangerous i915 options enable_psr/enable_dc/enable_fbc taint kernel.

## Problems found
| # | Severity | Status | Problem | Evidence | Recommended fix |
|---|----------|--------|---------|----------|-----------------|
| 1 | High | Open | Kernel CPU mitigations disabled (`mitigations=off`, also `init_on_alloc=0`, `init_on_free=0`, `page_poison=0`, `slub_debug=-`, `randomize_kstack_offset=0`, `apparmor=0`) while CPU reports **Vulnerable** to Meltdown, MDS, Spectre v1/v2. Microcode 0x838 is already the latest available for sig 0x30678, so no firmware update can clear these; PTI/other kernel mitigations are the only defense and are turned off. Deliberate per history docs (performance on Atom). | `/proc/cmdline`; `/sys/devices/system/cpu/vulnerabilities/*`; `iucode_tool -l .../06-37-08` (rev 0x0838, 2019-04-22); dmesg `microcode: Updated early from 0x00000832` | Re-enable `mitigations=auto` (at minimum PTI for Meltdown, Spectre v2 mitigations) or explicitly record accepted risk for this offline tablet; measure boot/runtime cost. Also re-enable `randomize_kstack_offset`/`init_on_alloc` if cost is acceptable. |
| 2 | Medium | Open | Built-in OV2680 camera non-functional: two ACPI I2C nodes `OVTI2680:00` and `OVTI2680:01` stay unbound, `ov2680` driver deferred-probes forever ("waiting for fwnode graph endpoint"), no `/dev/video*` or `/dev/media*`. Present in hardware/ACPI but unusable; docs describe camera as "unsupported by design". | dmesg `i2c i2c-OVTI2680:00/:01: deferred probe pending: ov2680: waiting for fwnode graph endpoint`; `/sys/bus/i2c/devices/i2c-OVTI2680:00/driver` absent; `ls /dev/video*` none; `lsmod` shows `ov2680` loaded unused | Add ACPI/software-node graph endpoint wiring for OVTI2680 (e.g. patched ov2680 + software_node/fwnode links to ISL/CCI or CSI receiver) if camera is required; otherwise document as unsupported and optionally stop loading `ov2680` to avoid deferred-probe noise. |
| 3 | Low | Open | ACPI firmware defects (Insyde 2015): MMCONFIG/ECAM not usable (extended PCIe config space inaccessible, `pci=hpiosize=0` workaround in cmdline), byt_gpio pins 92/93 have DIRECT_IRQ_EN with no IRQ (cleared by kernel), acpitz has no trip points, HPET IRQ count mismatch. | dmesg lines at 0.50–2.24 s (see Current state); `/proc/cmdline` `pci=hpiosize=0` | No BIOS update exists; retain kernel workarounds (`pci=hpiosize=0`). Could mask/fix ACPI tables via initrd SSDT overlay if desired, but low impact. |
| 4 | Low | Open | Thermal management gaps: two ACPI zones report -273.15 °C (STI1/STR2 sensor absent), soc_dts0/1 passive trip point is 0 °C (meaningless), TCPU policy is `user_space` yet `thermald` is inactive, and TCHG/TCH1/TCH2/TDSP cooling devices are pinned at max_state. Effective CPU throttling relies only on critical trip at 85 °C; no passive governor for TCPU. Actual temps are healthy now (acpitz 45 °C, TCPU/coretemp 57 °C, soc_dts 55 °C). | `/sys/class/thermal/thermal_zone*` (temp, policy, trip_point_*); `/sys/class/thermal/cooling_device*` (cur_state/max_state); `systemctl is-active thermald` → inactive | Either start/configure `thermald` (or a small n220 thermal monitor that writes cooling states) to actively throttle before 85 °C, or create a patched SSDT with sane passive trip points (e.g. 75 °C) for TCPU; ignore STI1/STR2 dummy zones. |
| 5 | Low | Open | `/efi` ESP (mmcblk1p1, FAT) is marked dirty: "Volume was not properly unmounted. Some data may be corrupt." Warned twice this boot. | dmesg `FAT-fs (mmcblk1p1): Volume was not properly unmounted...`; `mount` shows `/efi` automount vfat rw | Schedule a one-time offline `fsck.vfat -a /dev/mmcblk1p1` (boot live/umount `/efi`), verify grub files still intact; avoid unclean shutdowns. |
| 6 | Low | Open | Firmware update/verification gaps: no `fwupd` and no `/sys/class/firmware-attributes` (no BIOS/firmware update path); ESRT advertises 1 resource with meaningless `fw_version 0x54480058` (not BIOS 8.28) and no update attempted; `SecureBoot`/`SetupMode` efivars exist but are zero-length, so Secure Boot state cannot be read; 32-bit UEFI restricts bootloader/OS options. BIOS is from 2015-09-11 (likely final for N220). | `ls /sys/class/firmware-attributes` → No such file; `dpkg-query` no `fwupd`; `sudo cat /sys/firmware/efi/esrt/entries/entry0/*`; `sudo od SecureBoot-...` → `06 00 00 00 00`; `fw_platform_size=32`; `/sys/class/dmi/id/bios_*` | Accept firmware as frozen/unsupported; document that Secure Boot is unsupported/unreadable and no firmware updates exist. Do not rely on ESRT. |
| 7 | Low | Open | Kernel is tainted by out-of-tree unsigned `mma8653_accel` (custom accelerometer driver; missing vdd/vddio supplies → dummy regulators) and staging `r8723bs` Wi-Fi driver; also dangerous i915 module options taint kernel. No functional failure observed. | dmesg `mma8653_accel: loading out-of-tree module taints kernel`, `module verification failed`, `supply vdd/vddio not found`; `r8723bs: module is from the staging directory`; `/proc/sys/kernel/tainted` = 13380; `modinfo -n mma8653_accel` → `/lib/modules/6.12.122+deb13-amd64/updates/mma8653_accel.ko` | Sign `mma8653_accel` with a local MOK/module key (or rebuild in-tree) and add regulator supplies in DT/ACPI if available; accept staging r8723bs (no mainline alternative for RTL8723BS SDIO). Remove redundant i915 psr/dc/fbc parameters if defaults already off on Bay Trail to reduce taint noise. |
| 8 | Low | Open | Bluetooth is persistently soft-blocked in systemd-rfkill state (`/var/lib/systemd/rfkill/platform-80860F0A:00:bluetooth` = 1) while `bluetoothd` is running; logs `Failed to set mode: Blocked through rfkill (0x12)`. Firmware loads fine (hci0, fw 0x365d462e), so BT hardware is healthy but unusable by policy/state. Wi-Fi (wlan0) unblocked and up. | `rfkill -o ID,TYPE,SOFT,HARD`; `/var/lib/systemd/rfkill/*`; journalctl `bluetoothd[770]: Failed to set mode: Blocked through rfkill`; dmesg hci0 RTL fw version 0x365d462e | If Bluetooth is meant to be off for power saving, document it and consider disabling `bluetooth.service` to avoid the error; otherwise clear the soft block (`rfkill unblock bluetooth`) and persist `0` in systemd-rfkill state. |
| 9 | Info | Open | Battery/fuel-gauge telemetry is incomplete: no `charge_full_design`, `power_now`, or `cycle_count`; `current_now` reads 0 while `status=Charging` at 98 %; AC adapter is exposed as `axp288_charger` type USB (ACPI `ADP1` unbound). Health reports "Good", voltage 4.188 V. | `cat /sys/class/power_supply/axp288_fuel_gauge/*` and `uevent`; `/sys/class/power_supply/` only 2 entries | Known AXP288 driver limitation; do not rely on `current_now` for charge-rate UI. Use voltage/capacity. Optionally bind ACPI AC adapter (ACPI0003) via ac adapter driver if usable; not required. |
| 10 | Info | Open | Touchscreen exposes a duplicate second input node named `FTSC1000:00 2808:1015 UNKNOWN` (input9, ABS-only, registered as mouse2) besides the hid-multitouch input7; historical `i2c_hid_get_input: incomplete report` issue is mitigated by `casper-touchscreen-watchdog.service` (active, tailing kernel log for i2c_hid errors). No i2c_hid errors in current boot. | `/sys/class/input/input9/{name,uevent,capabilities/abs}`; `systemctl status casper-touchscreen-watchdog.service`; dmesg input7/input9 registration lines | Cosmetic HID report descriptor quirk; leave watchdog in place, optionally add udev rule to ignore input9 if duplicate events cause issues. |

## Fixes already applied (verified active)
- **Intel microcode early load:** current 0x838, updated early from 0x832 despite `/etc/modprobe.d/intel-microcode-blacklist.conf` (`blacklist microcode`), which only blocks late reload. Package `intel-microcode 3.20260925.1~deb13u1` installed; 0x838 is the latest revision in the package for sig 0x30678.
- **Accelerometer:** out-of-tree `mma8653_accel.ko` built for 6.12 in `/lib/modules/6.12.122+deb13-amd64/updates/`, auto-loaded via `/etc/modules-load.d/casper-accel.conf`, binds `i2c-MMA8653:00`; IIO device `mma8653`, trigger `mma8653-dev0`, buffer enabled, `iio-sensor-proxy.service` active with mount matrix in `/etc/udev/rules.d/70-casper-accel.rules`.
- **Audio:** `bytcr_rt5640` bound to `80860F28:00` and codec `10EC5640:00`; headset jack input present (audio quality/fixes are covered by another domain).
- **Wi-Fi/BT:** `r8723bs` loaded from `/etc/modules-load.d/casper-wifi.conf`, SDIO card at mmc0 enumerated, `wlan0` operstate `up`; BT firmware `rtl_bt/rtl8723bs_fw.bin` + `rtl8723bs_config-OBDA8723.bin` loaded, hci0 created (intentionally rfkill-blocked, see #8).
- **Touchscreen:** FTSC1000 bound via `i2c_hid_acpi` + `hid-multitouch`; touchscreen watchdog service active as mitigation.
- **Watchdog:** `wdat_wdt` loaded via `/etc/modules-load.d/n220-wdt.conf`, active 60 s, systemd hardware watchdog in use (`nowayout=0`).
- **TPM:** TPM 2.0 via `tpm_crb` bound on MSFT0101 (ACPI TPM2 table), `/dev/tpm0` and `/dev/tpmrm0` present.
- **Storage:** eMMC `032GE4` HS200 healthy (life_time 0x01, pre_eol 0x01), root mounted ext4; ESP automounted at `/efi` on demand.
- **Zram:** 2 GiB zram swap active, functioning.

## Recommendations (prioritized)
1. Reconsider `mitigations=off` (at least keep PTI enabled) or formally document the accepted CPU vulnerability risk; no microcode update beyond 0x838 exists.
2. Document the OV2680 camera as unsupported (or invest in ACPI fwnode graph wiring if camera is needed); optionally blacklist `ov2680` to silence deferred-probe warnings.
3. Add active thermal throttling before the 85 °C critical trip (start/configure thermald or add sane passive trip points for TCPU in an SSDT override), given thermald is installed but inactive and TCPU policy is `user_space`.
4. Run an offline `fsck.vfat -a /dev/mmcblk1p1` to clear the dirty ESP flag and verify the 512 MiB ESP contents.
5. Decide Bluetooth policy: keep soft-blocked for power saving and disable bluetoothd to remove errors, or unblock it.
6. Sign the out-of-tree `mma8653_accel` module (local key) to remove unsigned-module taint; accept staging `r8723bs` and lack of firmware update path as hardware age limitations.

## Gaps / not checked
- No hardware teardown/photo verification of eMMC vendor/part, battery design capacity, or physical camera sensor count (DMI/ACPI names only; ACPI has two OVTI2680 nodes).
- Full DSDT/SSDT decompilation (iasl) not performed; ACPI table presence and runtime sysfs only.
- No full `extcsd` dump (`mmc` tool absent), no SMART (eMMC has none), no fsck on ext4/FAT (read-only audit; FAT dirty warning observed only from dmesg).
- Secure Boot state could not be read (zero-length firmware variables); did not attempt any writes or mokutil (not installed).
- Runtime display/panel quirk testing not done (display was DPMS Off at sample time); panel/backlight behavior covered by display/audio subagents.
- Suspend/hibernate/resume hardware behavior not tested (read-only audit).
- Serial numbers, UUIDs, MAC addresses, asset tags intentionally omitted/redacted.
