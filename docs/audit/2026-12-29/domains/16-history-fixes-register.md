# 16 — History of fixes, problems resolved, timeline
_Generated 2026-12-29 by subagent 16. Read-only analysis._

## Scope & method
This report reconstructs the CasperOS fix history for the Casper Nirvana N220 and reconciles
documented claims with the live state on 2026-12-29 (~22:40–22:58) and with the other audit
reports (01–10).

Sources read/checked:
- `/home/lvy/casperos-changes.txt` — full 3,272 lines (58 numbered sections, 2026-12-16 → 2026-12-27;
  numbering defects: §34 and §38 each appear twice, §39 is missing, so 58 sections cover 56 distinct
  numbers).
- `/home/lvy/n220-phase05-status.md`, `n220-6.12-verification.md`,
  `n220-2026-12-23-reboot-verification.md`, `n220-2026-12-23-casperbrowse.md`,
  `n220-2026-12-25-android-softboot.md` (817 lines), `n220-2026-12-26-audio-gain-fix.md`.
- `/home/lvy/casperos-fixes-bundle/MANIFEST.txt` (620 lines, mtime 2026-12-27 15:59),
  `/var/backups/casperos-fix/` listing/content via `sudo -n`, `/var/backups/casper-backup/`
  size/metadata.
- Repo `/home/lvy/dev/os-audit/repo`: single shallow commit `19f7ab8` dated **2026-12-16 16:51**
  (predates all later fixes); `docs/TESTING.md`, `docs/casper-n220-reference.md`,
  `docs/deepseek-os-brief.md`, `build/configs/*` sampled.
- `/home/lvy/dev/atl-sprint/logs/final-report.md` + `phase1-report.md` (post-changelog work).
- Live checks (read-only): `/proc/cmdline`, `uname -r`, `systemd-analyze`, `systemctl` unit states,
  `/boot` listing, `sudo grub.cfg`/`grubenv`, `/etc/default/grub.d/*`, `/etc/initramfs-tools/*`,
  `/var/lib/n220-agent/state.json`, `/etc/n220-managed/active/*`, `pactl`/`amixer` (audio),
  `ps`/`/tmp/casper-splash-handoff.log` (Plymouth), `sudo tail /var/log/casper-fastboot.log`,
  `sudo casper-hibernate --status`, `apt-mark showhold`, `/var/log/apt/history.log`,
  `/var/log/casper-backup.log`, dconf/gsettings, sudoers/ownership modes, `df -h /`, `lsmod`.
- Cross-checked sibling findings: `02-storage-filesystems.md`, `03-boot-chain-grub-kernel.md`,
  `04-kernel-drivers-modules.md`, `05-cpu-performance-power.md`, `06-memory-swap-oom.md`,
  `07-audio-stack.md`, `08-display-graphics-touch.md`, `09-networking-wifi-bt-ports.md`,
  `10-security-hardening-users-secrets.md`.

Status vocabulary used in the register: **Verified active** / **Partially active** / **Regressed** /
**Obsolete** / **Unverified**. Verification is by live check where possible; where only historical
verification or a sibling report exists, the status says so and cites it.

---

## Current state (verified)
- **Kernel/boot**: `6.12.122+deb13-amd64` booted; `/proc/cmdline` matches
  `/etc/default/grub.d/99-casper.cfg` and `/boot/grub/grub.cfg` (both 6.12 and 5.15 entries + `n220-golden`
  fallback with `noresume n220_golden=1`). `grubenv` `saved_entry` = 6.12 advanced entry, `next_entry=` empty.
  `systemd-analyze`: 7.577s firmware + 1.239s loader + 11.253s kernel + 6.872s userspace = **26.943s**
  (graphical.target at 5.359s userspace) — consistent with §45/§46 normal-IDLE estimate (~25s).
- **Harness**: `/var/lib/n220-agent/state.json` status `IDLE`, `boot_verified=true`,
  `consecutive_failures=0`, `tx_id=eist-audio-retry-2026-12-23`, last updated 2026-12-23 18:56.
  Stale fields: `saved_entry` field still `n220-golden` while `default_entry`/grubenv are 6.12
  (03-boot-chain #10); `health-verify.json` still `PENDING_VERIFY` (Dec 23). `wdat_wdt` active,
  timeout 60s; `casper-eist-initramfs: enabled EIST on 2 CPU(s)` logged this boot; all services
  `casper-cpu-eist/governor`, `casper-touchscreen-watchdog`, `casper-enter-unlock`,
  `earlyoom`, `zramswap`, `casper-axp288-charger.{service,timer}` active; 0 failed system/user units.
- **Audio**: PulseAudio 17, default sink `basscut`, only 2 sinks (real Speaker + basscut; no `caspervol`);
  LADSPA `highpass_iir_1890 control=800,3` loaded; live ALSA `Speaker Playback Volume=35,35` (+6 dB),
  `DAC1=175,175` (0 dB), `ADC=72,72`; Speaker sink 80% / unmuted; **basscut sink `Mute: yes` and its
  internal sink-input `Mute: yes` at 22:54** (07-audio-stack's snapshot records it unmuted; guard log
  at 21:07:40 shows it unmuted then). `casper-volume-guard` ran once at 21:07:40 (`70%/78% -> 80%`).
  `/var/lib/alsa/asound.state` stores Speaker `33,33` not `35,35` (07-audio-stack #4).
- **Plymouth/Fast Boot**: `plymouth` package installed and theme `casper-spinner`; **`plymouthd` PID 283
  is still running 1h48m after boot, 3.5% CPU, 3:51 cumulative CPU** (started 21:07:26); shim log
  `/tmp/casper-splash-handoff.log`: `plymouth quit rc=1, released after 1338 ms` (quit + SIGTERM
  failed). `/run/plymouth/pid` still present; `plymouth.debug=file:...` remains on the production
  cmdline but the debug file was not created (redirected to tty1).
  `/var/lib/casper-hibernate/image` is missing; `sudo casper-hibernate --status` → `no valid superblock
  at 10645143552`; `/var/log/casper-fastboot.log` last entry 2026-12-24 05:47:42 `hibernate failed rc=1;
  falling back to clean poweroff`.
- **Storage/backups**: `/` 29G, **18G used / 9.0G free** (02-storage-filesystems) vs 4.3G used/23G free
  recorded at the Dec 27 cleanup (§58). `/var/backups/casper-backup` = **8.5G** (bloated hardlink
  expansion/excluded-path retention, 02 #1), same-eMMC only; `/var/backups/casperos-fix` = 23M (~99
  entries, Dec 16–27). Stale `/boot/initrd.img-golden.new` (11.2 MB, Dec 26, unusable) and
  `.dpkg-bak` (13.3 MB) remain; `update_initramfs=no`.
- **Session/apps**: greetd → `/usr/local/bin/casper-start-phosh` directly; Phosh/phoc running;
  `CHASSIS=tablet`, require-unlock=false, enable-suspend=true, lid close = suspend (logind),
  idle-delay=900 on AC; UI scale 0.9; OSK hidden while keyboard attached.
  `opencode-service` active (linger=yes, 25 policies, mutable 0644, `/etc/opencode/opencode.json`);
  Flatpak `io.github.Jimbambuli.ApkStarter` installed (atl-sprint work); `/android`, Waydroid dirs,
  QEMU, GNOME trial are gone.
- **Public repo**: `19f7ab8` (2026-12-16) is the only commit; repo docs/build configs predate 6.12,
  Phosh switch, audio stack, swappiness change, etc. Changelog and MANIFEST end at 2026-12-27 15:59;
  the Dec 27–29 ATL/Flatpak work is not recorded there.

---

## Timeline of major fixes (chronological)

### 2026-12-16 — base OS repair, GNOME-era tuning
- Ownership cleanup (uid/gid 1001 → root), sudoers perms, UCM config 0644; passwordless sudo (`90-casper-lvy`).
- EIST unlock (`casper-eist` + `casper-cpu-eist.service`) lifting Atom from 500 MHz to 1.33 GHz.
- Custom `mma8653_accel` driver (ACPI MMA8653) for 5.15; rotation config and GNOME rotation-anim/touch extensions.
- evbug blacklist, Bay Trail I2C/USB PM udev rules, scheduler rule, ALSA udev rule fix; journal cap.
- `casper-growroot` rewritten (END check) and initramfs switched to `MODULES=dep`/zstd; later `MODULES=list`.
- GRUB silent (timeout 0/hidden), 5.15 pinned, `casper-grub-fix` hooks, 5.15 held.
- casper-bgrt Plymouth theme; GDM autologin experiment (~21:35) caused GDM crash loop → reverted ~22:05.
- Wi-Fi RTL8723BS boot-probe race → early `modules-load` + `casper-wifi-recover` service/timer + powersave conf (~22:54).
- Firefox h264ify ID fix/forced XPI, yt-dlp binary update, mpv/imv/VAAPI; casper-backup script/timer;
  touch-gesture GNOME extension; RAM trim of GSD/gvfs/localsearch/IBus etc.
- 2026-12-17 early: Phosh installed; GNOME sessions/extensions removed; Enter-unlock helper and
  `CHASSIS=tablet`; greetd direct-to-Phosh (GDM/GNOME/Plymouth purged); DRM-wait boot-race fix
  (`casper-wait-drm`, retry wrapper, greetd ExecStartPre); suspend-freeze mitigation (chvt hook);
  AXP288 charger probe-oops workaround; touch LPSS I2C PM rule; network delay timer.
- 2026-12-17 late: Phosh landscape pre-rotation in phoc.ini + gesture threshold binary patch;
  touchscreen inset calibration; GNOME fully removed (Phosh-only).

### 2026-12-18 — stability, audio, power, sleep, patched binaries
- Boot starts landscape; 0.15 gesture threshold patch; touchscreen inset rule; cleanup (packages 949→888).
- PipeWire default: HDMI LPE disabled, speaker default 0.70, thermald masked, CasperTube 1.0/yt-dlp
  precompiled + Deno, Firefox policies, Epiphany; suspend tty incident → temporary disable and
  `casper-resume` no-chvt fix; lid suspend re-enabled after clean test (~04:10); UI scale autotoggle.
- Phoc window-size patch; earlyoom/zram hardening; UPower critical action PowerOff; Phoc rotation config
  moved to `/etc/phosh/phoc.ini`; Firefox h264ify blocked; 5.15 i915 backlight patch built (first build
  broke BTF layout → rebuilt correctly, boot 16:27 failure recovered); swappiness 180→60 + watermark
  125→75; PipeWire volume-guard (later superseded by PulseAudio stack).
- **Undocumented period (~Dec 18 21:34 – Dec 22 13:16)**: files/backups show a parallel work stream
  not recorded in `casperos-changes.txt`: `casper-powerkey` (uinput helper, no service reference),
  `casper-hibernate-wifi`, `systemd-hibernate.service.d`, and the **PipeWire → PulseAudio migration +
  `caspervol` → `basscut` 800 Hz HPF chain** (backups dated Dec 19 23:21–Dec 22 13:36:
  `casper-volume-guard.pre-pulse-20261220`, `90-casper-basscut.pa.pre-800hz-20261222`,
  `daemon.conf.pre-basscut-20261220`, etc.). Only a later summary appears in §43/§52.

### 2026-12-19 — Fast Boot + continuous splash (partially failed)
- Plymouth reinstalled with `casper-spinner` (1590 frames), i915 in initramfs, silent cmdline (`splash
  plymouth.debug=... quiet console=tty3 loglevel=0 ...`), `casper-splash-handoff` LD_PRELOAD shim,
  custom `poweroff.target` + `casper-fastboot` (close apps, compressed hibernate, warm resume),
  late-freeze resume optimization. First Fast Boot test at 22:45 failed (`SNAPSHOT_CREATE_IMAGE ENOMEM`
  because zram was stopped before snapshot); zram kept active. Cold boot 22:47 showed **no spinner**
  (shim env strip + no DRM renderer; fixes staged but **never verified in the changelog**).

### 2026-12-22 — sleep policy flip-flops, Phase 0.5 harness, Debian 6.12
- 13:16 §41: suspend disabled + AC screen-off 15 min (`casper-power-idle-timeout`).
- 15:23 §42: lid-close suspend re-enabled; axp288_extcon wake disabled.
- ~15:46–16:15 §43: Phase 0.5 harness installed (immutable golden 5.15, wdat_wdt, health gate,
  rollback/2-strike, managed configs, stage-reboot, OpenCode policy + resume service); Debian
  **6.12.122+deb13-amd64** staged; first candidate rolled back (watchdog blacklisted by 5.15 package),
  fixed blacklist, second boot verified; 6.12 promoted; old hibernate image invalidated.

### 2026-12-23 — EIST initramfs, audio race, auto-start, CasperBrowse
- Pairing restored (pair-deny/immutability removed), `opencode-service` auto-start + linger enabled;
  early EIST in initramfs (`00-casper-eist`).
- First reboot candidate failed health on `audio_server` (PulseAudio before bytcr-rt5640 → `Master sink
  not found`); added user drop-in `10-wait-sound.conf` (later hardened with controlC0 + 0.5s settle);
  retry boot verified (44.4s total, loader −3.6s, kernel −8.45s).
- Firefox cache/Epiphany codecs/opencode politeness tuning; CasperBrowse 1.0 + CasperTube 1.3.

### 2026-12-24 — last Fast Boot attempt
- `/var/log/casper-fastboot.log` 05:47:30–05:47:42: apps closed, then `hibernate failed rc=1; falling
  back to clean poweroff` (image already invalid/missing). Not recorded in changelog.

### 2026-12-25 → 2026-12-26 — Android/Waydroid experiment (later removed)
- 12-25 §48: Waydroid 1.6.3 LineageOS images installed, boot mode switched to Android (BOOT_MODE=android),
  `n220-session-supervisor`, sway kiosk + Waydroid full UI, switch APK, Linux Desktop app; verified
  soft switch both ways.
- 12-26 §49–§51: rotation mapping fix, brightness HAL/light HAL, patched Waydroid audio HAL (4-period
  buffer, handle_underrun), libhoudini ARM translation, apps (WhatsApp, YouTube ReVanced, Kromite,
  Gemini), microG login (account details omitted), auto-rotate setting, icons/wallpaper restore,
  performance/plymouthd spin kill (3.5% CPU in Android mode), audio 800 Hz host staging.
- 12-26 §52: **RT5640 gain-staging fix** — single `basscut` LADSPA sink, no `caspervol`, default 80%
  (claimed = hw35/+6 dB, 100% = hw39/+12 dB), mic reset to 45%; claimed filter 300Hz −66 dB / 1kHz 0 dB.
  (Later contradicted on "shared volume" and effective gain — see Register / Problems.)
- 12-26 §53–§57: native Android (Bliss 14 then Android-x86 9.0-r2) staged/testing in `/android`, QEMU
  rig, chroot agent; first N220 hardware boot of Android 9, touch IDC fix, GRALLOC=gbm/HWC=drm fix;
  trial GNOME 48 desktop alongside Phosh (§56).

### 2026-12-27 — removal of Android/Waydroid/QEMU/GNOME trial
- §58 (15:59): all Android/Waydroid/QEMU/GNOME-trial packages, images, `/android`, backups, switcher
  scripts and desktop entries removed; greetd restored to `casper-start-phosh`; Phosh+Linux only;
  disk reported 4.3G used / 23G free. MANIFEST/changelog last updated 15:59.

### 2026-12-27 evening → 2026-12-29 — ATL/ApkStarter sprint (not in changelog)
- 12-27 17:43 apt install `flatpak`, `gh`; 19:52/21:27 OpenJDK 21 JRE/JDK.
- 12-27–12-29 `/home/lvy/dev/atl-sprint`: ATL + `ApkStarter` Flatpak built/tested (final build
  `game16`/`waperf2`, YouTube overflow NPE fix, WhatsApp baseline-profile startup fix, WhatsApp/YouTube
  ReVanced/microG data), temporary `wlrctl`/`ydotool`; pytest installed 12-29 21:22.
- Result: disk grew from 4.3G used to 18G used (9G free); `/var/backups/casper-backup` swelled to 8.5G
  (hardlink-expanded Flatpak + stale directories, 02 #1). Audio mute/unmute cycles for tests, session
  locked/re-locked. Current boot 12-29 21:07.

### 2026-12-29 — current audit state
- 6.12.122 default, 26.9s boot, 0 failed units; **plymouthd leftover (3.5% CPU)**; **basscut muted at
  22:54**; **Fast Boot/hibernate missing image**; **golden initrd naming broken / update_initramfs=no**;
  **audio shared-volume claim false**; docs/bundle/repo drift.

---

## Register of problem–fix pairs

Legend: "§N" = section in `/home/lvy/casperos-changes.txt`; "07 #1" = item 1 in
`findings/07-audio-stack.md`, etc. "Verified" means checked live during this audit unless another
report is cited.

### A. Base OS, hardware, boot (Dec 16–19, 2026)

| # | Problem | Root cause | Fix applied | Evidence / verification | Current status |
|---|---------|-----------|-------------|-------------------------|----------------|
| A1 | Root-owned files/dirs owned by uid/gid 1001 | install/bootstrap ownership defect | chown -h root:root all 1001 files; sudoers/UCM perms (§1) | live `find /etc /usr/local /boot /opt -xdev -maxdepth 4 -uid 1001` → none; `stat`: `/etc/sudoers.d` 750, `90-casper-lvy` 440, UCM `-L` 644 | **Verified active** |
| A2 | CPU stuck at 500 MHz despite governor | firmware leaves IA32_MISC_ENABLE bit16 (EIST) clear and locked | `casper-eist` + `casper-cpu-eist.service`; later initramfs hook `00-casper-eist` (§2, §44) | this boot log `casper-eist-initramfs: enabled EIST on 2 CPU(s)`; 1,333,333 kHz; service active | **Verified active** (benign MSR warning, 05 #6) |
| A3 | Accelerometer/rotation dead | upstream mma8452 requires DT, ignores ACPI MMA8653 | custom `mma8653_accel` module for 5.15 (§3), rebuilt for 6.12 (§43) | `lsmod` mma8653_accel loaded; `/sys/bus/iio/devices/iio:device0/name` = mma8653; iio-sensor-proxy active | **Partially active** — works, but no headers/DKMS/source mismatch makes rebuild fragile (04 #1) |
| A4 | Rotation/GNOME monitor configs, rotation animation ext | GDM monitors.xml wrong connector; extensions disabled by crash fallback | `monitors.xml` fixed + `casper-rotation-anim` extension (§3, §8) | docs only; GNOME/GDM now absent | **Obsolete** (GNOME removed §22/§25; stale `~/.config/monitors.xml`, 08 #8) |
| A5 | evbug logging every touch; udev write errors; ALSA GOTO warning | evbug auto-load; rules writing read-only attrs; duplicate label | blacklist evbug; rewrite I2C/USB/scheduler udev rules; patched alsa-restore rule (§4) | files present; `evbug` not loaded; no udev rule errors in boot history | **Verified active** |
| A6 | Root grow reruns every boot (~4.3 s) | growroot compared partition size not END | `casper-growroot` rewritten; later service masked after root full 29G (§5, §25) | `casper-growroot.service` masked; `df -h /` 29G; 02 report | **Obsolete** (rewrite valid, service masked by design) |
| A7 | Initramfs huge/slow (66 MB) | MODULES=most + lz4 mismatch | `MODULES=list` + zstd + storage list + `casper-trim` hook; `99-casper.conf` (§5, §25) | 03 report: 6.12/5.15 initrds contain storage stack, hwdb removed; sizes 14.4/13.4 MB | **Partially active** — content verified, but `update_initramfs=no` freezes config; golden initrd stale/broken naming (03 #3/#8) |
| A8 | GRUB menu/theme returned; 5.15 unpinned after apt | apt kernel upgrade regenerated grub.cfg | silent GRUB + `casper-grub-fix` + postinst/postrm/apt hooks + 5.15 holds (§6) | grub.cfg timeout 0/hidden, fallback golden, hooks present, 5.15 held | **Verified active** (but GRUB pkgs held, saved_entry now 6.12; 03 #6) |
| A9 | GNOME boot splash crooked (casper-bgrt theme) | Plymouth theme/GDM | casper-bgrt BGRT theme (§7, §15) | docs only | **Obsolete** (Plymouth purged §25; casper-spinner later) |
| A10 | GDM autologin crash loop ("system tripping") | GDM 48 autologin + 23 s plymouth timer race | reverted `daemon.conf`, manual greeter login (§10, §14) | docs + journal excerpt | **Obsolete** (GDM purged §25) |
| A11 | Firefox h264ify wrong policy key / missing XPI; yt-dlp old; VAAPI | wrong extension UUID, Debian package old | policies + seeded XPIs; official yt-dlp; mpv/imv/VAAPI env (§11) | `/usr/local/bin/yt-dlp` wrapper + `/usr/local/lib/yt-dlp-app` + `deno` exist; policies exist | **Verified active** — h264ify later blocked by policy (§35) |
| A12 | No backup path; backup script security | none / wildcard targets | `casper-backup` + timer; later restricted targets, umask 077, log trimming (§12, §35) | timer active; backup log 2026-12-29 run done (8.5G) | **Partially active** — runs nightly, but 8.5G local-only bloat and no off-device copy (02 #1/#2) |
| A13 | RAM/process usage on 2 GB tablet | unused GSD/gvfs/IBus/PPD services | masked 6+ GSD units, gvfs afc/goa/gphoto2, localsearch, wwan, IBus purge, PPD purge, many units masked (§19, §21) | journal shows gvfs afc/goa masked; PPD/IBus absent; 0 failed units; accounts/portals active | **Verified active** (side effects: no Sound panel, no Night Light, 08 #6) |
| A14 | Wi-Fi missing on boot (SDIO D3hot race) | r8723bs auto-load late & ACPI parent in D3hot | `/etc/modules-load.d/casper-wifi.conf`, `casper-wifi-recover` service/timer, NM powersave off (§16, §35) | wlan0 up; recover timer enabled then self-stops (inactive now); module loaded; 09 report | **Verified active** (bundle missing NM conf, 09 #4) |
| A15 | Sleep/wake unstable; spurious AXP288 wakes | fuel gauge/charger wake sources; suspend resume DRM race | `casper-suspend-tweaks`, logind policy (§20); no-chvt `casper-resume` (§33/§34); lid suspend off/on/off/on (§27/§41/§42) | service log `disabled wakeup for axp288_extcon`; logind lid=suspend; `casper-resume` no chvt | **Partially active / Unverified** — config active, no suspend events in 3 retained boots (08 #1) |
| A16 | AXP288 fuel gauge NULL deref boot hang (Dec 17 17:21) | 5.15 probe race `info->bat` | blacklist `axp288_charger` + delayed `casper-load-charger` service/timer (§20, §21) | timer active; both `/sys/class/power_supply/axp288_*` exist; service ran 21:07:42; no Oops current boot | **Verified active** |
| A17 | Boot slow: systemd-user-sessions waits on network | upstream ordering After=network.target | full override `systemd-user-sessions.service` removing network.target (§20) | `systemctl show ... After` has no network.target | **Verified active** |
| A18 | Phosh could start before i915/DRM → agreety text login (Dec 17 22:56) | greetd autologin raced i915 udev tagging | `casper-wait-drm` + `casper-start-phosh` retry loop + greetd ExecStartPre (§28/§29) | greetd ExecStartPre ran at 21:07:32 status=0; Phosh up; no Found 0 GPUs | **Verified active** |
| A19 | Touch could freeze/latency after idle | LPSS I2C controllers stayed autosuspended | udev rule `80860F41:* power/control=on` (§26) | `/sys/bus/platform/devices/80860F41:03/power/control` = `on`; rule present | **Verified active** |
| A20 | Boot in portrait/sideways, short-swipes ignored, edge swipe dead | panel native portrait; Phosh 30% drag threshold; edge coords outside box | `/etc/phosh/phoc.ini rotate=90`; patched phosh 0.3→0.15; udev `92-casper-touchscreen-inset.rules`; pen-ignore rule 91 (§30, §31) | `/etc/phosh/phoc.ini` verified; 08 report confirms binary 0.15 and rules; live touch not re-performed | **Verified active** (phosh/phoc held; 08 #5) |
| A21 | Touchscreen phantom pen events | secondary UNKNOWN HID collection | udev rule 91 `LIBINPUT_IGNORE_DEVICE=1` (§27) | file present; 08 report | **Verified active** |
| A22 | Desktop mode window geometry tiny/forgotten | phoc saved 0x0 on auto-maximize | patched phoc 0.46 `view.c` (80% default + persisted sizes) (§35) | `/usr/libexec/phosh`/phoc patched; phoc held; 08/03 report | **Verified active** (hold-protected) |
| A23 | i915 PWM backlight stays on after blank (5.15) | ext_pwm_disable_backlight doesn't set duty 0 before disable | custom `updates/i915.ko` for 5.15 (§36, rebuilt §38) | `/lib/modules/5.15.../updates/i915.ko` 5.8 MB present; 6.12 has no custom i915 | **Unverified on active 6.12** — patch only in 5.15 fallback; upstream fix presumed in 6.12, not retested |
| A24 | Swappiness churn on zram / eMMC latency | swappiness 180 prefers swapping too aggressively | `vm.swappiness=60`, `watermark_scale_factor=75` (§37) | live `sysctl` 60 / 75; backup pre-change 180/125 | **Verified active**; comments/repo still say 180/125 (06 #2) |
| A25 | Fast Boot / compressed hibernate | desire warm state + poweroff | `casper-fastboot`, custom `poweroff.target`, `casper-hibernate` late-freeze, i915 in initrd (§40) | hibernate --status error; last Fast Boot log 2026-12-24 failed → clean poweroff; image missing now | **Regressed / Broken** (03 #2; 02 #4) |
| A26 | Continuous boot spinner + handoff to Phoc | no plymouth after purge; shim env/DRM race | Plymouth casper-spinner + LD_PRELOAD shim + casper-drm-ready; debug `plymouth.debug` (§40); Android-mode kill hack (§51) | shim log rc=1; **plymouthd PID 283 still alive, 3.5% CPU, 3:51 CPU time**; `plymouth.debug` left in cmdline | **Regressed** (process leftover; 08 #3) |
| A27 | Screen-off timeout 15 min AC / 60 s battery; suspend off then lid on | user request | `casper-power-idle-timeout` service, dconf (§41), later lid suspend re-enabled (§42) | service active; `idle-delay=900`; logind `HandleLidSwitch=suspend`; logind config matches §42 | **Verified active** for timeout/policy; suspend behavior **Unverified** |
| A28 | Suspend resume frozen / DRM master lost (Dec 17–18) | Phoc/wlroots s2idle; old chvt hook caused tty flash | s2idle triggers disabled first, then clean no-chvt hook verified twice (§33/§34); auto-suspend still off | `casper-resume` contains touchscreen-reset + wifi recovery, no chvt; `/sys/power/mem_sleep` s2idle | **Unverified** since Dec 22 re-enable (no suspend events retained, 08 #1) |

### B. Audio stack (Dec 19–26, 2026)

| # | Problem | Root cause | Fix applied | Evidence / verification | Current status |
|---|---------|-----------|-------------|-------------------------|----------------|
| B1 | PipeWire logged `hw:1p` HDMI-LPE errors every 2.5 s; wrong default sink | HDMI LPE exposed as card 1 + systemd/gsd stream | WirePlumber rule disabled HDMI LPE; default volume 0.70 (§32, §35) | WirePlumber config exists but PipeWire/WirePlumber masked; irrelevant now | **Obsolete** (PulseAudio stack active) |
| B2 | "No sound at all" after cold boot (PipeWire) | saved sink volume 0.16–0.28 (hw 8–18, practically silent) | set 0.70 + `casper-volume-guard` (PipeWire wpctl version) (§35, §38) | guard rewritten Dec 26 for PulseAudio | **Obsolete** (superseded by B3/B4) |
| B3 | PulseAudio migrated from PipeWire + basscut/caspervol chain (undocumented Dec 19–22) | speaker rattle + volume staging | PulseAudio 17, `90-casper-basscut.pa`, `caspervol`+`basscut` chain, 800 Hz 3-stage HPF, guard (§43/§52 references; backups Dec 20–22) | live PulseAudio 17, default `basscut`, 800 Hz plugin loaded, no `caspervol` since Dec 26 | **Partially active** (chain works but history omitted from changelog) |
| B4 | Sound whisper-quiet, "static when raised"; prior guard caps 40–53% | PA sink volume maps to RT5640 analog Speaker (0..39); old cap hw23 (−12 dB)/hw28 (−4.5 dB); speaker rattle 500–600 Hz | Dec 26 gain fix: single `basscut` LADSPA 800 Hz, no caspervol; guard sets 80% (claimed hw35/+6 dB), caps 100% (claimed hw39/+12 dB); mic reset 45% — `n220-2026-12-26-audio-gain-fix.md`, §52 | live: basscut exists, `control=800,3`, Speaker Playback 35,35 (+6 dB), DAC 175, ADC 72; default sink basscut; **but 07 #1: basscut volume NOT shared with master; net ≈ +0.2 dB at 80%, not +6 dB; guard never sets master volume**; live basscut muted at 22:54; `asound.state` holds 33,33 (07 #4) | **Regressed / claim false** (07 #1, #3, #4, #5) |
| B5 | PulseAudio raced bytcr-rt5640 on fast 6.12 boot → `Master sink not found`, auto_null | user PA started before card0 | `~/.config/systemd/user/pulseaudio.service.d/10-wait-sound.conf` waits for card0 id + controlC0 + 0.5 s (§45) | drop-in exists; current boot `journalctl -b` has 0 `Master sink not found`; no auto_null | **Verified active** (only boot-time race for this drop-in; guard still one-shot) |
| B6 | Android media stutter / silence | Waydroid HAL 1-period buffer + PA ALSA underrun recreate | patched `audio.primary.waydroid.so` 4-period + `pcm.pulse handle_underrun 0` (§49, §51) | Waydroid images/files removed §58 | **Obsolete** |
| B7 | Pop/first-second cut mitigations | HDA `power_save=0` + WirePlumber suspend-timeout | configs from §32/§35 | 07 #2: HDA not loaded (SST active), WirePlumber masked, PulseAudio `module-suspend-on-idle` loaded and both sinks `SUSPENDED` | **Obsolete/inert** on active stack (07 #2) |
| B8 | 800 Hz HPF protective filter | 2 W speaker rattles low-mids when loud | Glame highpass 800 Hz 3 stages on `basscut` | loaded module args `control=800,3`; §52 reports measured −66 dB @300 Hz / 0 dB @1 kHz | **Verified active** (filter present; effective net gain caveat B4) |

### C. Session / UX / apps (Dec 17–23, 2026)

| # | Problem | Root cause | Fix applied | Evidence / verification | Current status |
|---|---------|-----------|-------------|-------------------------|----------------|
| C1 | GNOME too heavy, wanted tablet UI | GDM/GNOME shell bloat | Phosh installed/default (§20); GNOME sessions/extensions later removed (§22); GDM/GNOME/Plymouth purged + greetd direct Phosh (§25) | live Phosh/phoc; greetd `initial_session=/usr/local/bin/casper-start-phosh`; user session seat0/tty1; gnome-shell/gnome-session packages not installed (08 #8 / dpkg) | **Verified active** |
| C2 | Phosh lock screen asks password on blank-password user | `require-unlock` default true | `sm.puri.phosh.lockscreen require-unlock=false` (§22) | `gsettings get ... require-unlock` → false | **Verified active** (security note 10 #4) |
| C3 | OSK shows with hardware keyboard | Phosh 0.46 lacks ignore-hw-keyboards | `casper-osk-autotoggle` + udev rule + user service (§23/§24) | user service enabled; current `screen-keyboard-enabled` false (keyboard docked); rule present | **Verified active** |
| C4 | Enter doesn't unlock Phosh lock screen | Phosh maps Enter to empty PIN submit | `casper-enter-unlock` uinput Space injector + service (§24) | service active (PID verified by 10); binary present | **Verified active** (security note 10 #4) |
| C5 | Auto tablet/desktop mode broken (always docked) | DMI chassis_type=10 → Phosh ModeManager laptop | `hostnamectl set-chassis tablet` → `/etc/machine-info` (§24) | `/etc/machine-info` `CHASSIS=tablet`; UI scale reflects desktop/docked | **Verified active** |
| C6 | UI too large/small in docked vs tablet | fixed text-scaling-factor 1.15 | `casper-ui-scale-autotoggle` service (§34) | service active; gsettings `text-scaling-factor` 0.9; script monitors sm.puri.phoc auto-maximize | **Verified active** (user service, 08 note) |
| C7 | Greetd replaced GDM; GDM/Plymouth removed (§25) | boot to Phosh direct & fast | greetd + casper-start-phosh + deletes; later Plymouth reinstalled (§40) | greetd config; `/etc/X11/default-display-manager`; boot 26.9s | **Verified active** (Plymouth part superseded by A26) |
| C8 | OpenCode remote pairing disabled; no auto-start after reboot | policy pair deny + immutable + no service | pair deny/immutability removed; `opencode-service.service` + linger + EIST initramfs (§44/§45); later Nice/CPUWeight/MemoryHigh tuning (§46) | service active; linger=yes; `/etc/opencode/opencode.json` 25 policies, root:root 0644 mutable; memory.high=512M, drop-in Nice=10/CPUWeight=20; listener 127.0.0.1:49374 | **Verified active** (security caveat 10 #3) |
| C9 | 6.12 boot slow (kernel 19.6 s at 500 MHz) | EIST only in userspace after initrd | EIST initramfs hook `00-casper-eist` (§44) | initrd includes hook; boot log EIST line; kernel phase reduced ~8.45 s per n220-2026-12-23 | **Verified active** |
| C10 | Browser lag / epiphany no codecs / firefox no cache | 2 GB Atom + disabled disk cache; missing GStreamer | Firefox cache 128 MB, GStreamer bad/ugly/libav/vaapi, opencode politeness (§46) | docs + `opencode-service` properties live; Firefox policy file exists | **Verified active** (claims from doc; policy semantics not re-tested) |
| C11 | Slow heavy web browsing; wanted lightweight browser/Gemini | no native Gemini app; WebKitGTK UA stale | CasperBrowse 1.0 + CasperTube 1.3 + yt-dlp precompiled + Deno (§47, §32, §35) | `/usr/local/bin/casperbrowse` (Dec 23), `caspertube` (Dec 23), `deno`, `yt-dlp` wrapper exist; favorites list CasperTube/Firefox/Epiphany | **Verified active** |
| C12 | Touch gestures broken in some orientations (GNOME) | GNOME 48 overview state bug; swipe threshold | GNOME extension + gesture threshold (§18, §30) | GNOME extension removed; Phosh threshold patch remains (A20) | **Obsolete** (GNOME path removed; Phosh path active) |
| C13 | RAM trim / unused GSD services | default GNOME session services | mask GSD Wacom/Color/Smartcard/Print/Sharing/UsbProtection/Wwan, gvfs afc/goa/gphoto2, localsearch; purge IBus/PPD (§19, §21) | see A13 | **Verified active** (with feature losses) |
| C14 | Preliminary sound "whisper quiet" guard with `caspervol` | old LADSPA chain 2 sinks | Dec 26 rewrite removed caspervol (§52) | live `pactl list short sinks` shows only Speaker + basscut | **Obsolete** |

### D. Harness, 6.12, Android, cleanup (Dec 22–27, 2026)

| # | Problem | Root cause | Fix applied | Evidence / verification | Current status |
|---|---------|-----------|-------------|-------------------------|----------------|
| D1 | Single 5.15 kernel, no rollback; boot fragile | no health gate / immutable fallback | Phase 0.5 harness: golden 5.15 (`n220-golden`), grub saved/next_entry + fallback, health-check/rollback 2-strike, n220-apply-config, stage-reboot, agent resume, OpenCode policy (§43) | state IDLE/boot_verified true; grubenv saved 6.12; wdat active; `casper-wait-drm`, health scripts present; **state/README drift (03 #10); stage-reboot preflight broken (03 #4); golden initrd old/immutable + `.new` broken (03 #3/#8); no recovery USB (03 #5)** | **Partially active** |
| D2 | 6.12.122 installed but 5.15 fallback unverified; watchdog absent on first 6.12 boot | 5.15 package blacklisted `wdat_wdt` | Installed/kept both kernels, removed i915 fastboot=1, added pwm-lpss/intel-lpss/wdat_wdt/i2c-hid-acpi initramfs modules, rebuilt mma8653 for 6.12; blacklist line removed; watchdog probes downgraded to diagnostic (§43) | 6.12.122 running; `wdat_wdt` active 60s; mma8653 loaded; `saved_entry` 6.12; 5.15 golden present | **Verified active** (blacklist edit is outside `/etc` and can be undone by pkg reinstall, 04 #4) |
| D3 | 6.12 first-boot watchdog health failure / rollback | see D2 | fixed blacklist in package file + backup; rebuilt initrds; re-staged; CANDIDATE_OK (§43, n220-6.12-verification.md) | state history shows rollback 1/2 then verified; current boot 6.12 | **Verified active** |
| D4 | `wdat_wdt` not loaded before udev/systemd; diagnostic misleading | module in initrd not modprobed early | `n220-wdt-log` script (diagnostic only); systemd arms 60 s | boot log `n220-wdt: wdat_wdt NOT loaded in initramfs` then state active/60 s; 03 #8/04 #7 | **Partially active** (watchdog works, log misleading) |
| D5 | Android/Waydroid softboot experiment | user wanted Android desktop on Linux kernel | §48–§51: Waydroid, supervisor, switch APK, brightness/audio HALs, Houdini, apps, microG; then §58 removed all | `/android`, `/var/lib/waydroid`, `~/.local/share/waydroid`, switch dirs, waydroid package absent; §58 | **Obsolete** (removed 2026-12-27) |
| D6 | Native Android (Bliss 14/Android 9) + QEMU + chroot agent | wanted native Android / testing | §53–§57: staged/modified system.img, acceld, IDC, lmkd shim, diag, chroot OpenCode; hardware boot tested | removed §58; helper dirs absent | **Obsolete** (removed 2026-12-27) |
| D7 | Trial GNOME 48 alongside Phosh | user wanted to try latest GNOME | §56 installed GNOME w/o GDM, runtime supervisor mode gnome, launchers; tested twice | removed §58; gnome-session/shell not installed | **Obsolete** (removed 2026-12-27) |
| D8 | Android/Waydroid/GNOME/other cleanup | free disk before ATL sprint | §58 purged packages, deleted images/backups, restored greetd Phosh-only; disk 4.3G used/23G free | current Phosh-only but disk 18G used/9G free (ATL/Flatpak + backups) | **Partially active** (cleanup itself worked; disk later regressed by new work, 02 #1) |

### E. Post-changelog (2026-12-27 → 12-29)

| # | Problem | Root cause | Fix applied | Evidence / verification | Current status |
|---|---------|-----------|-------------|-------------------------|----------------|
| E1 | Running Android apps on x86 Linux host; performance/crashes | ATL/ApkStarter gaps | ATL fork + ApkStarter Flatpak builds, PopupWindow NPE fix, baseline profile compile, WhatsApp/YouTube fixes (`atl-sprint/logs/final-report.md`, 12-27→12-29) | flatpak `ApkStarter` installed; final artifact `waperf2`; docs/report; not in `casperos-changes.txt` | **Verified active** (outside changelog; disk cost) |
| E2 | Disk/backup growth during ATL sprint | Flatpak hardlinks + backups not excluded; rsync without `-H`; stale dirs | not fixed yet | `du -sh /var/backups/casper-backup` 8.5G; `df -h /` 18G used/9.0G free; 02 #1; backup log 12-29 00:11:48 8.5G sent 2.6GB | **Regressed / Open** |

---

## Problems found

All are read-only findings from this history reconciliation (live checks 2026-12-29 22:40–22:58).
Severity is in this report's judgment; sibling findings contain the deeper domain analysis.

| # | Severity | Status | Problem | Evidence | Recommended fix |
|---|----------|--------|---------|----------|-----------------|
| 1 | High | Open | **Audio gain fix's “shared volume” claim is false; guard never controls the real Speaker sink volume.** `basscut` is a virtual sink with its own software volume; at the documented 80% default net output is ≈ −5.81 dB (basscut) + +6 dB (master/hardware 35,35) ≈ **+0.2 dB**, not +6 dB; at 100% max is +6 dB, not +12 dB. Guard is one-shot, never sets master volume, and **live `basscut` (and its internal sink-input) was muted at 22:54** although guard unmuted it at 21:07:40 and 07's snapshot recorded it unmuted. `asound.state` stores Speaker 33,33 (+3 dB), not documented 35,35. | 07-audio-stack #1/#4/#5 (verified); live `pactl get-sink-mute basscut` → `Mute: yes`; `pactl list short sinks` → 2 sinks; `amixer cget numid=154` → 35,35; `sudo grep` asound.state → 33,33; guard log line 21:07:40; `/etc/pulse/default.pa.d/90-casper-basscut.pa`, `/usr/local/bin/casper-volume-guard` | Choose one topology: either keep real Speaker as default and put HPF outside the software-volume path, or pin master sink volume deterministically in guard and treat basscut as the single slider (document actual dB); have guard verify/unmute master + basscut + sink-input and add a timer or udev hook if enforcement is intended; update comments/docs/§52 |
| 2 | High | Open | **Fast Boot / compressed hibernate is broken and fails on every power-off.** Image file absent; resume superblock invalid; since 2026-12-24 every Fast Boot logs a failure and falls back to clean poweroff. Cross-kernel resume is also unguarded (`noresume`/kernel version not checked) — latent once an image is recreated under 6.12. | `sudo ls -la /var/lib/casper-hibernate/` → only `last-resume.log`; `casper-hibernate --status` → `no valid superblock at 10645143552`; `/var/log/casper-fastboot.log` 2026-12-24 05:47:42 `hibernate failed rc=1; falling back to clean poweroff`; §43 notes old image invalidated; 03 #1/#2, 02 #4 | Fix resume guard first (reject `noresume`/`n220_golden=1` and kernel mismatch); either recapture image under 6.12 with correct extents (`IMAGE_START`) and test one resume, or remove `casper-fastboot.service` from `poweroff.target` until wanted |
| 3 | Medium | Open | **Plymouth spinner handoff is broken: `plymouthd` PID 283 has been running since boot (1h48m, 3.5% CPU, 3:51 CPU time).** Shim `plymouth quit --retain-splash` returned rc=1, then SIGTERM from unprivileged phoc failed to kill root plymouthd; `/run/plymouth/pid` remains. Production cmdline still carries the temporary `plymouth.debug=file:/run/plymouth/plymouth-debug.log` (debug file absent). | `/tmp/casper-splash-handoff.log` (quit rc=1, SIGTERM after 1036 ms, released after 1338 ms); `ps -p 283` → etime 01:48:35, TIME 00:03:51, %CPU 3.5; `/run/plymouth/pid` = 283; `/proc/cmdline`; 08 #2/#3 | Patch shim/session launcher to invoke `/usr/bin/plymouth quit --retain-splash` via `sudo -n` (sudoers `n220-cpu` already allows `/usr/bin/plymouth`) or run quit as root; remove `plymouth.debug` from `99-casper.cfg`/update-grub; verify no plymouthd after boot and no DRM EBUSY burst; add boot test |
| 4 | Medium | Open | **Golden initrd naming breaks initramfs-tools and freezes config updates.** `linux-version` sorts `golden` as newest kernel, so package triggers target `initrd.img-golden.new` (Dec 26, 11.2 MB, 1,874 entries, **no storage modules/ unusable**); workaround `update_initramfs=no` disables all update-mode regen. Golden initrd in grub (`/boot/initrd.img-golden`, Dec 19) predates EIST-initramfs and `n220-wdt-log`; redundant `.dpkg-bak` remains. | 03 #3/#8 (`linux-version list`, dpkg log, `lsinitramfs`); live `/boot/initrd.img-golden.new`, `initrd.img-golden.dpkg-bak`; `/etc/initramfs-tools/update-initramfs.conf` `update_initramfs=no`; 04 #8 | Move golden artifacts out of `/boot/vmlinuz-*`/`initrd.img-*` namespace (e.g. `/boot/n220-golden/{vmlinuz,initrd}`), update `40_custom`, `01_n220_fallback`, golden.sha256/backup scripts; delete `.new`/`.dpkg-bak`; rebuild golden with EIST/wdt hooks; restore `update_initramfs=yes` and verify `update-initramfs -u -k all` |
| 5 | Medium | Open | **Harness state/docs/preflight drift.** `state.json` `saved_entry` field says `n220-golden` while grubenv/default is 6.12; `health-verify.json` remains PENDING_VERIFY from Dec 23; README-HARNESS §1 still says timeout 3/menu/golden default; `n220-stage-reboot` requires saved_entry==n220-golden (fails now) and assumes `/boot/efi` while ESP automounts at `/efi`; no runtime fallback from a panicking default kernel and no recovery USB. | 03 #4/#5/#10; `/var/lib/n220-agent/state.json`; `sudo cat /boot/grub/grubenv`; `/etc/default/grub.d/90-n220-harness.cfg`; `findmnt` `/efi`; 03 report | Update `--mark-idle/--promote-default` to sync `saved_entry`; fix stage-reboot preflight (accept promoted default, detect ESP by UUID/`/efi`); refresh README/health JSON; add boot-failure counter/recordfail policy and build recovery USB; add periodic lightweight health check |
| 6 | Medium | Open | **Deploy bundle, public repo, and build configs are stale vs live.** Bundle drift: `casper-volume-guard` missing mic reset, `casper-audio.conf` missing HDMI blacklist, `90-n220-rt5640.conf` old comments, `99-casper-wifi-powersave.conf` absent (07 #3, 09 #4). Public repo has only commit `19f7ab8` (2026-12-16): build sysctl still `swappiness=180`/watermark 125, earlyoom old/no drop-in, docs describe GDM/Plymouth/5.15/zram 1.5G/swappiness 180 (06 #2/#3/#4, 05 #5). | `git -C repo log -1 --format='%h %ci'` → `19f7ab8 2026-12-16`; `/home/lvy/casperos-fixes-bundle/MANIFEST.txt` mtime 12-27 15:59; diffs in 07 #3, 09 #4; repo `build/configs/etc/sysctl.d/99-casper-perf.conf` line 6; `docs/TESTING.md` (GDM/monitors.xml/Plymouth) | Re-sync bundle from live root files, regenerate MANIFEST; publish all fixes/docs to public repo; update build configs to 60/75 + earlyoom drop-in + PulseAudio/Phosh-only/6.12 state; update TESTING.md for Phosh/greetd/no GDM/plymouth |
| 7 | Medium | Open | **Suspend/resume has not been verified since lid-close suspend was re-enabled on 2026-12-22**; retained boots (-2..0) show zero suspend/resume events. History includes a frozen screen/DRM master loss and a tty-flash incident; `casper-resume` changed since. | 08 #1 (journal `-b -2/-1/0` no PM suspend); `/etc/systemd/logind.conf.d/99-casper-power.conf` `HandleLidSwitch=suspend`; `/usr/lib/systemd/system-sleep/casper-resume`; §27/§33/§34/§42 | Do a supervised lid-close + `systemctl suspend` test, capture `journalctl -b`, verify DRM resume/backlight/touch/Wi-Fi; keep hard-reboot fallback; if it fails, re-add DRM master workaround or disable suspend |
| 8 | Medium | Open | **Backup/disk regression:** `/var/backups/casper-backup` 8.5G and root 18G used/9.0G free (was 4.3G/23G at Dec 27 cleanup); only same-eMMC copy; nightly rsync without `-H` expands hardlinks and keeps excluded Waydroid/Flatpak cache data. | 02 #1/#2; `sudo du -sh /var/backups/casper-backup` = 8.5G; `df -h /` 18G used; `/var/log/casper-backup.log` 2026-12-29 00:11:48 8.5G; §58 reported 4.3G/23G | Exclude `.local/share/flatpak` (or add `-H`), `.var/app/*/cache`, dev/build artifacts; use `--delete-excluded`/purge stale dirs; run a compact backup; attach off-device USB/SD or network target; encrypt/mind secrets (02 #3) |
| 9 | Medium | Open | **Changelog/documentation gaps and contradictions.** Missing entries for Dec 18 21:34–Dec 22 13:16 (PulseAudio migration/caspervol/basscut, casper-powerkey, hibernate-wifi, systemd-hibernate drop-in), Dec 24 Fast Boot failure, Dec 27–29 ATL/Flatpak work; duplicate §34/§38, missing §39; §52 claims `alsactl` stored 35,35 but live `asound.state` is 33,33; §40 splash/Fast Boot presented as pending but not revisited; §43/phase05 claims golden "working initrd" while golden lacks EIST/wdt scripts; doc §40 cmdline left `plymouth.debug`; unreferenced `/usr/local/bin/casper-powerkey`. | `grep -n` section headers (lines 344/345? duplicates; 3290 end at §58); mtime of changes/MANIFEST 12-27 15:59 vs atl-sprint logs 12-29; §52 vs live asound.state (07 #4); `/usr/local/bin/casper-powerkey` mtime Dec 18 21:34; backups Dec 19–24; `/usr/local/bin/casper-hibernate-wifi`, `/etc/systemd/system/systemd-hibernate.service.d/casper.conf` | Append missing changelog entries and post-Dec-27 ATL section; fix duplicate numbering; correct §52/§40 claims; document or remove orphan helpers; keep docs generated from live checks; make changelog append-only with dates |
| 10 | Low | Open | Stale comments/config drift around swappiness/watermark: `/etc/sysctl.d/99-casper-perf.conf` header says swappiness=180 but line is 60; `/etc/default/zramswap` comment mentions 180; repo still 180/125. | live `sysctl` 60/75; 06 #2/#4; `/etc/sysctl.d/99-casper-perf.conf` lines 3-6,19; repo build config lines 3,6,19 | Decide intended values (live 60/75 deliberate §37), update comments and repo build config + docs |
| 11 | Low | Open | ESP dirty bit returned (fix from Dec 18 not durable) and `dosfstools` absent; FAT warning at boot. | 02 #5 (dmesg FAT-fs not properly unmounted; `dpkg -l dosfstools` un); 01 #5; `/etc/fstab` ESP commented out | Install `dosfstools`, unmount `/efi`, run `fsck.fat -a /dev/mmcblk1p1`, investigate unclean shutdowns; consider ESP fsck policy |
| 12 | Low | Open | 5.15 i915 backlight patch (`updates/i915.ko`) has no counterpart/retest on the active 6.12 kernel; status of backlight blanking on 6.12 relies on upstream only. | `/lib/modules/5.15.../updates/i915.ko` exists; `/lib/modules/6.12.../updates/` only mma8653; 08 #1/#2 only notes screen off works, no dedicated backlight pin test | Verify on 6.12 that LCD backlight really turns off at blank (repeat §36 test); document upstream assumption; keep 5.15 module path only for fallback |
| 13 | Low | Open | Stale/orphan artifacts and docs from removed eras: `~/.config/monitors.xml` (GNOME), stale GNOME rotation animation references in history, old `/etc/modprobe.d` duplication, `/boot/initrd.img-golden.dpkg-bak`, unreferenced `casper-powerkey`. | 08 #7/#8; `/boot` listing; `ls /usr/local/bin/casper-*`; 04 #4/#6 | Clean or annotate as legacy; dedupe LIBVA/GSK and i915/audio modprobe options; remove obsolete monitors.xml after backup |
| 14 | Info | Open | Security/performance tradeoffs remain intentional and documented: `mitigations=off`, passwordless sudo/autologin/no disk encryption, empty password + PAM nullok, remote OpenCode pairing as lvy (root-equivalent), disabled screen lock auth. | 10 #1–#6; `/proc/cmdline`; `/etc/sudoers.d/90-casper-lvy`; `/etc/greetd/config.toml`; `/etc/opencode/opencode.json` | Accept/publish threat model or set password/scope sudo; keep remote pairing off when unused; consider low-cost sysctl hardening (10 #6) |
| 15 | Info | Open | Kernel watchdog/diagnostic noise and taint: `n220-wdt: wdat_wdt NOT loaded in initramfs` (false), `msr: Write to unrecognized MSR 0x1a0` (benign), module verification failure/taint from unsigned mma8653, staging r8723bs, dangerous i915 options. | boot journal line; 03 #8; 04 #3/#7; `/proc/sys/kernel/tainted` 13380 | Fix n220-wdt diagnostic to check sysfs/module; document expected taint; optionally load wdat_wdt in init-top or add module allow-list |

---

## Fixes already applied (verified active)
- **6.12.122 default + reliable boot path**: live 6.12.122, 26.9 s boot, grubenv saved 6.12, fallback
  `n220-golden`, `panic=10`, `fsck.repair=yes`, `wdat_wdt` active 60 s, no `nowatchdog`, no boot oops,
  0 failed system/user units (03, 04).
- **Early EIST**: `casper-eist-initramfs: enabled EIST on 2 CPU(s)` on 6.12; CPU 1.33 GHz; userspace
  service also active; `intel_idle.max_cstate=1`, i915 PSR/DC/FBC off intact.
- **Touch/display/rotation**: `/etc/phosh/phoc.ini rotate=90`, phosh 0.15 threshold binary patch,
  touchscreen inset + pen-ignore udev rules, LPSS I2C `power/control=on`, patched phoc window-size,
  `mma8653` 6.12 module loaded, iio-sensor-proxy active; display blanks after 15 min on AC as designed
  (08).
- **PulseAudio stack migration & 800 Hz protection**: PulseAudio 17 active, default sink `basscut`,
  no `caspervol`, `highpass_iir_1890 control=800,3` loaded, Speaker Playback 35,35 / DAC 175,175 /
  ADC 72,72, mic at 45%/mic restore works, PulseAudio race drop-in works (0 `Master sink not found`
  this boot) — *but see Problems #1 for the unresolved shared-volume bug and current mute*.
- **Wi-Fi/BT/network**: r8723bs early load + recover timer (self-stopped), powersave off, wlan0 up;
  network delay timer keeps NetworkManager off critical chain; Wi-Fi/BT state in 09.
- **Session/UX**: greetd direct Phosh, GDM/GNOME/Plymouth-as-greeter gone; `casper-wait-drm` gate;
  `casper-enter-unlock`, `casper-osk-autotoggle`, `casper-ui-scale-autotoggle`,
  `casper-power-idle-timeout` all enabled/active or correctly oneshot; require-unlock false;
  CHASSIS=tablet; 0 failed units.
- **Harness**: golden 5.15 held, health gate/rollback/2-strike circuit breaker wired (state IDLE,
  boot_verified true), `n220-apply-config`/managed active symlinks in place, OpenCode policy 25 rules
  mutable 0644, `opencode-service` auto-start + linger active, `n220-agent-resume` active.
- **Memory/storage basics**: zram 2G lz4 priority 100 active, swappiness 60/watermark 75 live,
  earlyoom active with hardened regex + After=zramswap drop-in; fstrim timer active; root grown 29G;
  `casper-wifi-recover.timer`, `casper-backup.timer`, `casper-axp288-charger.timer`,
  `casper-network-delay.timer` enabled.
- **AXP288 oops workaround** and **suspend wake tweaks** verified (charger/fuel gauge present,
  wakeup disabled for fuel_gauge/charger/extcon).
- **Backup timer** works (latest log 2026-12-29 00:11:48) — size/scope is the open issue.

---

## Recommendations (prioritized)
1. **Fix audio topology first** (Problems #1): decide single-slider design; make guard set and verify
   master Speaker sink + basscut + internal sink-input levels and mute state; measure actual output
   dB vs slider; update `90-casper-basscut.pa` comments, guard, `90-n220-rt5640.conf`, `n220-2026-12-26-
   audio-gain-fix.md`, §52, and `asound.state` (currently 33,33). Add a boot/GA check for mute.
2. **Stop the plymouthd cpu burn** (#3): use `sudo -n /usr/bin/plymouth ...` from the shim (sudoers
   rule already exists in `/etc/sudoers.d/n220-cpu`) or root helper; remove production
   `plymouth.debug` from `99-casper.cfg`/grub; verify at next boot `pgrep plymouthd` empty and no shim
   rc=1 / DRM EBUSY burst.
3. **Resolve Fast Boot** (#2): add `noresume`/`n220_golden` + kernel-version checks to
   `casper-hibernate-resume`/`casper-hibernate`, then either recapture image under 6.12 + verify one
   real resume, or remove `casper-fastboot.service` from `poweroff.target` and document Fast Boot
   disabled. Stop the silent failed hibernate on every power-off.
4. **Repair golden/initramfs plumbing** (#4): move golden artifacts out of `linux-version` namespace,
   remove `.new`/`.dpkg-bak`, rebuild golden initrd with EIST/wdt hooks, restore `update_initramfs=yes`,
   verify `update-initramfs -u -k all` and a golden fallback boot; keep hash/immutability checks
   consistent.
5. **Publish and re-sync** (#6, #9): refresh `/home/lvy/casperos-fixes-bundle` from live files and
   regenerate MANIFEST; append the missing Dec 19–22, Dec 24, Dec 27–29 history (incl. PulseAudio
   migration, ATL sprint) to `casperos-changes.txt`; fix duplicate section numbers and false claims;
   push current configs/docs to the public repo and update `build/configs` (swappiness 60/75,
   earlyoom, PulseAudio, Phosh/greetd-only, 6.12) and `TESTING.md`.
6. **Update harness and test it** (#5): sync `state.json.saved_entry`, fix `n220-stage-reboot` for
   promoted default + `/efi` mount, refresh README-HARNESS and health JSON, add boot-failure fallback
   policy, create a physical recovery USB.
7. **Do a supervised suspend/resume test** (#7) and document the result; keep hard-reboot fallback.
8. **Trim backup/disk** (#8): add Flatpak/cache exclusions (or `-H`), clean stale excluded dirs, move
   backup off eMMC, keep secrets encrypted/excluded; install `dosfstools` and fsck ESP (#11).
9. **Retest 5.15-only i915 backlight patch on 6.12** (#12) and verify actual backlight-off; clean
   stale GNOME artifacts/comments (#10, #13); document expected taint/watchdog messages (#15).

---

## Gaps / not checked
- Did not modify state, reboot, suspend, play audio, or change volume (strict read-only). Thus audio
  "net dB" conclusions rely on live PulseAudio/ALSA state, module properties and 07-audio-stack's
  symbol analysis, not a listening test; the exact moment basscut became muted at 22:54 could not be
  attributed (07 saw it unmuted ~22:44).
- Did not boot 5.15/golden or test the golden entry; 03 report's initrd entry counts and
  `linux-version` behavior were accepted as cited; `chattr`/immutable flags not re-read.
- Did not inspect full 3,897-file bundle against live tree; used 07/09 diffs + spot checks.
- Did not validate the physical LCD backlight on 6.12 or the patched phosh/phoc binaries byte-by-byte
  (08 report's reads cited).
- Did not read every line of `atl-sprint` logs (summarized final-report + apt history); did not audit
  microG/accounts (PII intentionally omitted, no account email copied here).
- Did not verify original 5.15 i915.ko/patch hashes, golden SHA file contents, or old backup restore
  procedure.
- Journal retention is ~21 h (02 #10), so pre-Dec-29 suspend/OOM details beyond retained boots rely
  on docs/reports; `casper-powerkey` provenance is unresolved (DEC 18 21:34 binary, no service
  reference found).
- Did not inspect WiFi PSKs/credentials or GitHub token values (only existence/permissions noted in
  09/10).
