# CasperOS — Debian 13 for the Casper Nirvana N220 / N240

A tuned Debian 13 (trixie) system for the **Casper Nirvana N220 / N240**
Bay Trail tablet (Intel Atom Z3735F, 2 GB RAM, 32-bit UEFI, 29 GB eMMC):
**GNOME 48 on Wayland**, dual kernel (6.12 default + 5.15.165 fallback),
working RT5640 audio, hardware video decode, zram, and a live-tested
set of hardware fixes.

> **Status (2026-12-30):** the project has moved from "flashable image
> only" to a **live, audited tablet**. The running N220 has been fully
> audited (218 findings across 20 domains), cleaned up, switched to
> **GNOME 48 via greetd (no GDM, no Phosh)**, and documented in
> [`docs/LIVE-SYSTEM.md`](docs/LIVE-SYSTEM.md). The original image-build
> pipeline is still in `build/` but is **historical / currently not
> release-ready** — see [Image build pipeline](#image-build-pipeline-historical).

---

## Current live system at a glance

| | |
|---|---|
| **Hardware** | Casper Nirvana N220 — Intel Atom Z3735F (4C/4T, 1.33 GHz), 2 GB RAM, 29 GB eMMC, 8″ 800×1280 DSI panel (landscape via rotation), FTSC1000 touchscreen, RT5640 audio, RTL8723BS Wi-Fi/BT, MMA8653 accelerometer, dual OV2680 camera (unbound), 32-bit UEFI |
| **OS** | Casper Nirvana OS 1.0 (`ID=casperos`), Debian 13 trixie base, 1037 packages |
| **Kernel** | `6.12.122+deb13-amd64` default · Ubuntu `5.15.165` immutable `golden` fallback |
| **Desktop** | **GNOME Shell 48.7 on Wayland** (`gnome-session 48.0`, `gnome-control-center 48.4`, `xdg-desktop-portal-gnome`), launched directly by **greetd** — no GDM, no Phosh |
| **Audio** | PulseAudio 17 (PipeWire masked) · RT5640 UCM · SST `dsp_driver=2` · 800 Hz 3-stage LADSPA basscut · Speaker hw 35 (+6 dB) · DAC 0 dB |
| **Video** | Mesa i965 VA-API H.264 decode verified · `GSK_RENDERER=ngl` · i915 PSR/DC/FBC off for stability |
| **Performance** | EIST unlocked → 1.333 GHz on all 4 cores · schedutil · burst/turbo disabled · `intel_idle.max_cstate=1` · zram 2 GB lz4 · `swappiness=60` · earlyoom · BBR + fq · THP never |
| **Boot** | Hidden GRUB → Plymouth splash → greetd → GNOME · 27.0 s cold boot · `wdat_wdt` 60 s watchdog · `panic=10` · cold poweroff (hibernate/Fast Boot **removed**) |
| **Storage** | 29 G eMMC, ~14 G used / 14 G free · weekly TRIM · `noatime, commit=60, errors=remount-ro` · eMMC health OK (life_time 0x01, pre-EOL 0x01) |
| **Backup** | `casper-backup.timer` nightly → `/var/backups/casper-backup` (4.4 G, local only; see Known issues) |
| **Android apps** | Android Translation Layer inside Flatpak **APK Starter** (WhatsApp, YouTube ReVanced, microG) |
| **Assistant** | `opencode-service` enabled at boot (user service, linger on) |
| **Health** | 0 failed systemd units · no kernel errors this boot · ~1 GB RAM available at idle |

Full inventory, service map and file paths: **[`docs/LIVE-SYSTEM.md`](docs/LIVE-SYSTEM.md)**.

---

## What was done (Dec 2026)

- **2026-12-16 — base build:** dual kernel, GRUB hidden menu + 5.15 golden
  watchdog harness, EIST unlock (500 MHz → 1.33 GHz), ownership/sudo fixes,
  root partition grown, RT5640 audio bring-up, zram, earlyoom.
- **2026-12-17…24 — tablet fixes:** direct splash → desktop, OSK dock/auto
  toggle, touchscreen watchdog, PulseAudio switch + 800 Hz basscut, Fast Boot
  trial (later found broken), 6.12 verification, harness health checks.
- **2026-12-25…27 — Android/ATL:** Waydroid/native Android tested then
  retired; APK Starter (ATL + microG) became the Android path.
- **2026-12-29 — full audit:** 20 parallel read-only subagents, 218 findings
  (19 High / 62 Medium / 98 Low / 39 Info), deduplicated into 25 tracked
  issues. See [`docs/audit/2026-12-29/README.md`](docs/audit/2026-12-29/README.md).
- **2026-12-30 — cleanup:** hibernate/Fast Boot removed (straight cold boots),
  stuck `plymouthd` fixed, both initrds rebuilt without the resume hook,
  backup shrunk 7.4 G → 4.4 G, ~0.8 G caches pruned, 5 pending security
  updates applied, `SWITCH_TOKEN` redacted locally, Waydroid leftovers
  purged, journald cap 16 M → 64 M.
  See [`docs/audit/2026-12-30-cleanup.md`](docs/audit/2026-12-30-cleanup.md).
- **2026-12-30 — GNOME 48:** installed GNOME core with no GDM, greetd →
  `casper-start-gnome`, live boot verified (27.0 s, 0 failed units, ~1 GB
  available); OpenCode autostart restored.
  See [`docs/audit/2026-12-30-gnome-trial.md`](docs/audit/2026-12-30-gnome-trial.md).
- **2026-12-30 — Phosh removed:** phosh/phoc/squeekboard/portal-phosh +
  feedbackd/libgmobile purged, Phosh scripts/services/config/dconf removed;
  GNOME is the only session.
  See [`docs/audit/2026-12-30-phosh-removed.md`](docs/audit/2026-12-30-phosh-removed.md).

---

## The desktop: GNOME 48 on Wayland (no GDM)

- **Boot path:** `greetd` (`initial_session` = `/usr/local/bin/casper-start-gnome`)
  → `gnome-session --session=gnome`. No GDM, no Phosh, no greeter compositor.
  Fallback if the session exits is `agreety` on VT1.
- **`casper-start-gnome`:** sets GNOME/Wayland env, updates user-manager +
  D-Bus activation env (`XDG_CURRENT_DESKTOP=GNOME`), waits for DRM, quits the
  initrd Plymouth splash with `sudo -n plymouth quit --retain-splash`, enables
  animations and 1.25 text scaling, then starts GNOME.
- **Display:** panel is physically 800×1280 portrait; `~/.config/monitors.xml`
  sets landscape-right, **native 1280×800 at scale 1** (Mutter rejects 1.5 as
  fractional; 1.25 would double-render on Gen7). Text scaling 1.25 keeps the
  8″ panel readable; touch-friendly GNOME/libadwaita apps throughout.
- **On-screen keyboard:** `ibus` + GNOME IBus session service; the existing
  `casper-osk-autotoggle` udev helper toggles
  `org.gnome.desktop.a11y.applications screen-keyboard-enabled` (true in
  tablet mode, false while a USB keyboard/pointer is attached).
- **Rotation:** accelerometer + `iio-sensor-proxy`; locked landscape start via
  `monitors.xml`.
- **Look:** Adwaita dark, animations **on**, hot corners off, edge tiling off,
  draggable border 24 px for touch; Turkish `tr` keyboard/locale (`tr_TR.UTF-8`,
  Europe/Istanbul); favorites include CasperTube, CasperBrowse, Settings,
  Firefox ESR, Epiphany, Nautilus, foot, Text Editor, mpv, System Monitor,
  Disks, Disk Usage.
- **Shared / power helpers kept for GNOME:** `casper-volume-guard`,
  `casper-power-idle-timeout` (blank 15 min AC / 60 s battery; no idle
  suspend), `casper-wait-drm`, `casper-osk-autotoggle`.
- **Android apps:** *APK Starter* Flatpak (`io.github.Jimbambuli.ApkStarter`)
  runs Android Translation Layer apps (WhatsApp, YouTube ReVanced, microG) in
  the GNOME session; Waydroid/native Android are retired.

---

## Audio: RT5640 through PulseAudio 17

- **Active stack:** PulseAudio 17 (`pulseaudio.service`, waits for
  `bytcrrt5640`), PipeWire/WirePlumber masked per-user. SST DSP `dsp_driver=2`,
  UCM profile `HiFi (Mic, Speaker)`, DAC1/DAC2 at 0 dB.
- **Gain staging (2026-12-26):** default sink `basscut` =
  `highpass_iir_1890` (800 Hz, 3 stages) → real RT5640 Speaker sink;
  `casper-volume-guard` raises low restores to 80 %, balances L/R and resets
  the internal mic; ALSA Speaker Playback ~`35,35` (+6 dB, up to 39/+12 dB).
- **Why the 800 Hz high-pass:** measured on the internal mic — the 2 W speaker
  physically rattles in the low-mids when loud (550 Hz H2 = 62 % at +3 dB);
  everything ≥ 800 Hz is clean up to +12 dB. The filter only attenuates below
  800 Hz.
- **Known defect (open issue #1):** the LADSPA sink's software volume is
  **not** linked to the hardware Speaker volume, so the documented +6/+12 dB
  mapping is not what actually happens (≈ +0.2 dB net at 80 %, cap ≈ +6 dB at
  100 %; guard never sets master). Tracked in
  [issue #1](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/1).
- **No hibernate audio code remains:** `casper-hibernate-wifi`, Fast Boot
  app-closer and related hooks were removed with hibernate on 2026-12-30.

---

## Boot, kernels & recovery

- **32-bit UEFI GRUB** (`i386-efi`, `BOOTIA32.EFI`) — the firmware only boots
  IA32 EFI. Hidden menu (`GRUB_TIMEOUT=0`), saved default = 6.12 entry.
  Hold **Shift/Esc** at boot for the menu.
- **Dual kernel:** Debian `6.12.122+deb13-amd64` (default) and Ubuntu mainline
  `5.15.165` immutable **golden** fallback (`/boot/vmlinuz-golden` +
  `initrd.img-golden`, SHA-pinned). Both initrds were rebuilt 2026-12-30
  without hibernate hooks; `5.15`/golden remain the recovery path.
- **Plymouth:** CasperOS spinner theme; GNOME start script quits it via
  `sudo -n plymouth quit --retain-splash` before Mutter opens DRM.
- **Watchdog:** `wdat_wdt` hardware watchdog, 60 s; `panic=10`,
  `fsck.repair=yes`.
- **Hibernate / Fast Boot removed (2026-12-30):** straight cold boots. Vendor
  `systemd-poweroff.service` restored; no image, no `casper-hibernate*`
  scripts/config/hooks in either initrd; hibernate key ignored.
- **Suspend:** lid close → `s2idle` (logind `HandleLidSwitch=suspend`,
  `casper-suspend-tweaks`); idle auto-suspend disabled. s2idle resume is
  **not yet re-verified** on 6.12 (open issue #17).
- **Text fallback:** `greetd` drops to `agreety` on VT1 if the GNOME session
  exits; `getty@tty1` is masked (greetd owns VT1).

---

## Performance, memory & storage

- **CPU:** firmware left EIST off (500 MHz); `casper-cpu-eist.service` sets
  `IA32_MISC_ENABLE` bit 16 on all cores (1.333 GHz verified). Microcode 0x838.
  schedutil governor. 1.83 GHz burst is **disabled** (`no_turbo=1`, bit 38) —
  see [issue #11](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/11).
- **Memory:** 2 GB RAM + 2 GB zram lz4 swap (`swappiness=60`,
  `page-cluster=0`, watermark 75), THP never, KSM off, no disk swap; earlyoom
  prefers browsers and avoids `gnome-shell/mutter/gnome-session/...`.
  OpenCode service runs in its own user cgroup (`MemoryHigh=512M`,
  `Nice=5`, `CPUWeight=50`) with `BUF_JSC_forceRAMSize=512M`.
- **Storage:** single 29 GB eMMC (`mmcblk2`/`mmcblk1` depending on probe
  order), GPT: 512 MB FAT ESP at `/efi` + ext4 root. Root mounted
  `noatime,commit=60,errors=remount-ro`; weekly `fstrim.timer`; eMMC health
  `life_time 0x01`, `pre_eol 0x01`. ~14 G free.
- **Backup:** `/usr/local/bin/casper-backup` (`casper-backup.timer` nightly,
  00:00) → external USB/SD if mounted at `/mnt/backup` or
  `/media/lvy/BACKUP|backup`, else local `/var/backups/casper-backup` (4.4 G
  after the 2026-12-30 cleanup; uses `rsync -aH`, excludes caches/opencode).
  **No off-device copy exists yet** — open issue #6.
- **Firmware/initrd:** zstd initramfs (`MODULES=list`: ext4, mmc_block, sdhci,
  intel-lpss/pwm-lpss, i915, msr, wdat_wdt, i2c-hid); early EIST hook and
  watchdog log in initrd. `update_initramfs=no` in
  `/etc/initramfs-tools/update-initramfs.conf` because `golden` kernel naming
  confuses `linux-version` (issue #8); manual `update-initramfs -c -k <ver>`
  still works.

---

## Security posture (read this)

This is a **personal, single-user tablet with intentional trade-offs**. Details
and open issues are in the audit; the short version:

- **No authentication boundary.** `lvy` has no password and passwordless
  `sudo`; greetd autologins; no disk encryption. Anyone with the tablet has
  root. The GNOME lock screen exists but is not a security boundary with an
  empty password.
- **Kernel hardening disabled:** `mitigations=off init_on_alloc=0
  init_on_free=0 page_poison=0 slub_debug=- randomize_kstack_offset=0 audit=0
  apparmor=0`; CPU reports Vulnerable to Meltdown/MDS/Spectre v1/v2. This is a
  deliberate Silvermont speed-up — fine for a personal media tablet, wrong for
  untrusted code. AppArmor is masked. (issue #5)
- **No host firewall** (nftables/ufw absent); only loopback listener is
  OpenCode (`127.0.0.1:49374`). Saved Wi-Fi profiles include an open network
  with autoconnect and one incomplete WPA profile. (issue #21)
- **OpenCode remote pairing** runs at boot as `lvy` (root-equivalent) and its
  `/etc/opencode/opencode.json` policy is a mutable string-glob guardrail, not
  a boundary; the GitHub OAuth token sits in plaintext in `opencode.db`
  (mode 600). Rotate tokens if this matters. (issue #4)
- **Secure Boot must be off** (unsigned kernels/GRUB).
- **Credentials:** local `SWITCH_TOKEN` was redacted from bundle/docs on
  2026-12-30 but **must still be rotated on the switch side** (issue #10).
  GitHub token in chat should also be rotated.
- **Not installed/active by default:** automatic security updates are masked
  (manual updates only; 5 pending updates were applied 2026-12-30), logrotate
  and systemd-coredump absent, journald capped at 64 M (raised from 16 M).
  (issues #7, #15)

---

## Known open issues

The full register lives in the
[audit report](docs/audit/2026-12-29/README.md) and as GitHub issues. Top items
still open as of 2026-12-30:

| # | Issue |
|---|-------|
| [#1](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/1) | **H-01 Audio:** basscut volume is not shared with the real Speaker sink; guard never sets master; documented +6 dB/+12 dB mapping is wrong |
| [#3](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/3) / [#4](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/4) / [#5](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/5) | **H-03/H-04/H-05 Security:** no auth boundary, OpenCode remote pairing as root, kernel hardening off |
| [#6](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/6) | **H-06 Storage:** backup is local-only on the same eMMC and includes plaintext credentials |
| [#7](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/7) | **H-07 Logs:** journal retention still ~1 day at 64 M; no crash dumps / logrotate / auth logs |
| [#8](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/8) | **H-08 Boot harness:** health gate requires Speaker ≤ 31 vs live 35; `golden` initrd naming breaks `update-initramfs`; stage-reboot preflight stale |
| [#9](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/9) | **H-09 Repo/CI/docs:** installer CI red, release assets mismatch, build configs stale vs live |
| [#10](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/10) | **H-10** Local `SWITCH_TOKEN` redacted — rotate on switch side |
| [#11](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/11)–[#25](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/25) | Medium/low items: turbo disabled, mma8653 out-of-tree module, pending-update policy, dirty ESP/no `dosfstools`, unverified s2idle, battery telemetry, camera OV2680 unbound, APK/ATL leftovers, cleanup sweep, etc. |

**Fixed since the audit:** hibernate/Fast Boot removed (#2 closed), stuck
`plymouthd` fixed (new shim + GNOME path), pending security updates applied
(#15), journald cap raised, Waydroid packages/source purged, stale Phosh
favorites removed, `SWITCH_TOKEN` redacted locally, GNOME 48 installed and
verified, Phosh removed.

---

## Repository layout & docs

```
README.md                      this page (live system + project overview)
docs/
  LIVE-SYSTEM.md               verified live configuration, services, paths
  audit/2026-12-29/            full 20-domain audit + 25 tracked problems
  audit/2026-12-30-*.md        cleanup, GNOME trial, Phosh removal addenda
  legacy/                      old Debian 12 / initial-image references
  TESTING.md                   legacy on-device checklist (see legacy/)
build/                         image-build scripts + configs (historical; see warning)
tools/                         CI helper
.github/workflows/             image build + demo workflows (installer job currently failing)
```

- **Live system reference:** [`docs/LIVE-SYSTEM.md`](docs/LIVE-SYSTEM.md)
- **Audit master report:** [`docs/audit/2026-12-29/README.md`](docs/audit/2026-12-29/README.md)
- **Cleanup addendum:** [`docs/audit/2026-12-30-cleanup.md`](docs/audit/2026-12-30-cleanup.md)
- **GNOME 48 trial + boot verification:** [`docs/audit/2026-12-30-gnome-trial.md`](docs/audit/2026-12-30-gnome-trial.md)
- **Phosh removal:** [`docs/audit/2026-12-30-phosh-removed.md`](docs/audit/2026-12-30-phosh-removed.md)
- **GitHub issues:** <https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues>

---

## Image build pipeline (historical)

> **Warning:** the flash-image build in `build/` and `.github/workflows/`
> predates the live fixes (it still describes GDM/GNOME + PipeWire +
> `swappiness=180`, and the last 10 CI runs failed in the installer job —
> see issue #9). It is kept for reference and is **not** release-ready.
> The live tablet is described by `docs/LIVE-SYSTEM.md`, not by the image
> configs.

What is still true about the image pipeline:

- It builds a 32-bit-UEFI-bootable Debian 13 image with a self-contained
  offline installer ISO (no network during install).
- Local build/test from any root x86_64 Debian/Ubuntu host:

  ```bash
  sudo ./build/build-image.sh --img /tmp/casper-n220.img --size 6G
  sudo ./build/test/smoke-test.sh --img /tmp/casper-n220.img --out /tmp/casper-test
  ```

- `build/preseed/casperos-fixup.sh` applies an older set of CasperOS changes
  to a stock Debian 13 install; it needs network on the tablet and does **not**
  include the 2026-12-29/30 live fixes (GNOME/greetd, Phosh removal, hibernate
  removal, audio guard, etc.).
- Release assets and README install instructions from the pre-audit era are
  not guaranteed to match the current `Releases` page (issue #9).

---

## Disclosures & hardware notes

- **Camera:** OV2680 sensors stay unbound on 6.12 (no fwnode graph endpoint,
  atomisp not in 6.12 config) — no `/dev/video*`. Unsupported.
- **Battery:** fuel gauge exposes no design capacity/cycle count; UPower's
  "100 % capacity" is not a health measurement. No charge limit control.
- **Thermal:** ACPI table is partly broken (acpitz no trips, STI1/STR2
  −273 °C, soc_dts trip 0 °C); thermald masked; hardware TM1/Tjmax 90 °C
  protect the SoC. Idle ~54–59 °C, no throttling observed.
- **Wi-Fi/BT:** RTL8723BS through staging `r8723bs` driver; powersave off for
  stability; Bluetooth soft-blocked (persisted rfkill state) and `bluetoothd`
  logs an error at boot — unblock with `rfkill unblock bluetooth` if wanted.
- **Firmware:** Insyde 2015, 32-bit UEFI, no firmware update path (`fwupd`
  absent, ESRT version meaningless), ACPI/GPIO quirks remain.
- **eMMC enumeration:** the eMMC can appear as `mmcblk1` or `mmcblk2`
  depending on probe order; scripts use `/sys/class/block` and UUIDs where
  possible. Root UUID and machine-specific values are in `/etc/fstab`,
  `/etc/default/grub.d/`, `/boot/grub/grub.cfg`.
- **No LICENSE file yet** (issue #23). Audit/cleanup notes are published for
  transparency; do not redistribute the local deploy bundle as-is (it
  contains stale files and previously held secrets).

---

*Last updated: 2026-12-30 · live state verified on `casper-n220` (GNOME 48.7
Wayland, kernel 6.12.122, 0 failed units).*
