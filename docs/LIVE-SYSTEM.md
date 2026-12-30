# CasperOS live system reference

Verified on the tablet (`casper-n220`) on **2026-12-30**, after the audit
cleanup and the switch to GNOME 48. This is what actually runs on the
device; the image-build configs under `build/` are older (see
[Image build pipeline](../README.md#image-build-pipeline-historical)).

## 1. Identity & hardware

| | |
|---|---|
| Hostname / user | `casper-n220` / `lvy` (uid 1000; passwordless sudo via `90-casper-lvy`) |
| OS | Casper Nirvana OS 1.0 — `ID=casperos`, `ID_LIKE=debian`, Debian 13 trixie, 1037 packages |
| Locale / time | `tr_TR.UTF-8` (`LANGUAGE=tr:en`), `Europe/Istanbul`, keyboard `tr`, NTP active |
| SoC | Intel Atom Z3735F (Bay Trail-T, Silvermont, 4C/4T), microcode 0x838 |
| RAM | 2 GB (1.91 GiB visible), 2 GB zram lz4 swap, no disk swap |
| Storage | 29.1 GiB eMMC (`mmcblk2` or `mmcblk1` depending on probe order), GPT: 512 MB FAT ESP + 28.6 GB ext4 root |
| Display | DSI-1 800×1280 portrait panel, mounted/rotated to landscape 1280×800 |
| Touch | FTSC1000 I²C-HID multitouch |
| Accelerometer | MMA8653 via out-of-tree `mma8653_accel` module + `iio-sensor-proxy` |
| Audio | Realtek RT5640 (`bytcr-rt5640`, SST `dsp_driver=2`) |
| Wi-Fi/BT | RTL8723BS SDIO (staging `r8723bs`), Bluetooth soft-blocked |
| Camera | dual OV2680 — unbound/deferred probe, unsupported on 6.12 |
| Firmware | Insyde 2015, 32-bit UEFI (IA32), Secure Boot off |

## 2. Boot chain

```
UEFI (32-bit) → hidden GRUB (saved_entry = 6.12 advanced entry)
  → 6.12.122+deb13-amd64 + initrd (zstd; no hibernate hook)
  → Plymouth casper-spinner splash
  → greetd → /usr/local/bin/casper-start-gnome → GNOME Shell 48.7 Wayland
```

- **GRUB:** `/etc/default/grub.d/90-n220-harness.cfg` (`GRUB_DEFAULT=saved`,
  `GRUB_TIMEOUT=0`, hidden), `99-casper.cfg` (Bay Trail cmdline), custom golden
  entry in `/etc/grub.d/40_custom` (`n220-golden`, 5.15.165, immutable,
  SHA-256 pinned in `/etc/n220-agent/golden.sha256`). Hold **Shift/Esc** for
  the menu. GRUB packages are held (see open issue #9/#15).
- **Kernels:** Debian `6.12.122+deb13-amd64` default; Ubuntu mainline
  `5.15.165-0515165-generic` fallback. Both `/boot/initrd.img-*` were rebuilt
  2026-12-30 without the hibernate resume hook (same module sets as before).
  Manual rebuilds: `sudo update-initramfs -c -k <version>` (automatic trigger
  disabled with `update_initramfs=no` because `golden` naming confuses
  `linux-version` — issue #8).
- **Kernel cmdline (6.12):** `ro splash quiet console=tty3 loglevel=0
  systemd.show_status=no intel_idle.max_cstate=1 i915.enable_psr=0
  i915.enable_dc=0 i915.enable_fbc=0 pci=hpiosize=0 usbcore.autosuspend=-1
  snd_intel_dspcfg.dsp_driver=2 snd_hda_intel.dmic_detect=0
  snd_hda_intel.power_save=0 snd_hda_intel.power_save_controller=N
  mitigations=off init_on_alloc=0 init_on_free=0 page_poison=0 slub_debug=-
  randomize_kstack_offset=0 audit=0 apparmor=0 panic=10 fsck.repair=yes
  transparent_hugepage=never vt.global_cursor_default=0`
- **Watchdog:** `wdat_wdt` hardware watchdog 60 s, owned by systemd
  (`RuntimeWatchdogSec=60`).
- **Hibernate / Fast Boot:** removed 2026-12-30. Stock
  `systemd-poweroff.service` handles poweroff; no `poweroff.target` override,
  no `casper-fastboot`/`casper-hibernate*` scripts, units, config, source or
  initrd hook; `/var/lib/casper-hibernate` gone. `CONFIG_HIBERNATION` remains
  in the distro kernel but nothing triggers or stores an image.
- **Boot timing (verified 2026-12-30):** firmware 7.6 s + loader 1.2 s +
  kernel 10.8 s + userspace 7.5 s = **27.0 s**; graphical target 5.3 s into
  userspace.

## 3. Desktop session — GNOME 48 Wayland

- **greetd** (`/etc/greetd/config.toml`):
  `[initial_session] command = "/usr/local/bin/casper-start-gnome"`,
  `user = "lvy"`; `[default_session]` = `agreety --cmd /bin/sh`.
  Drop-in `/etc/systemd/system/greetd.service.d/casper.conf` sets
  `ExecStartPre=/usr/local/bin/casper-wait-drm` and PAM env
  `XDG_SESSION_TYPE=wayland XDG_SESSION_DESKTOP=gnome XDG_CURRENT_DESKTOP=GNOME
  DESKTOP_SESSION=gnome`.
- **`casper-start-gnome`** (root-owned 0755): exports GNOME env
  (`XDG_CURRENT_DESKTOP=GNOME`, `XDG_SESSION_DESKTOP=gnome`,
  `DESKTOP_SESSION=gnome`, `XDG_DATA_DIRS=/usr/share/gnome:…`), updates user
  manager + D-Bus activation env, waits for DRM, quits Plymouth with
  `sudo -n /usr/bin/plymouth quit --retain-splash`, sets
  `enable-animations=true` and `text-scaling-factor=1.25`, then executes
  `/usr/bin/gnome-session --disable-acceleration-check --session=gnome`.
- **Installed GNOME packages:** `gnome-shell 48.7-0+deb13u2`,
  `gnome-session 48.0-1+deb13u1`, `gnome-control-center 1:48.4-1~deb13u1`,
  `xdg-desktop-portal-gnome 48.0-2`, `ibus 1.5.32-2` + `ibus-gtk3`/`ibus-gtk4`
  (52 packages, `--no-install-recommends`). **No GDM**, **no Phosh/phoc/
  squeekboard** — purged 2026-12-30 along with `xdg-desktop-portal-phosh`,
  `feedbackd`, `libgmobile`, `libwlroots`, `libseat` etc.
- **Display:** `~/.config/monitors.xml` — connector `DSI-1`, mode 800×1280
  @ 59.992, transform `right` (landscape), scale 1. Text scale 1.25 via
  gsettings set by `casper-start-gnome`. Fractional 1.5 was rejected by
  Mutter ("Scaled logical monitor size is fractional"); 1.25 would enable
  double-render fractional scaling on Gen7, so native 1x + text scale was
  chosen.
- **On-screen keyboard:** IBus is installed and
  `org.freedesktop.IBus.session.GNOME.service` is enabled in
  `gnome-session.target.wants`; `/usr/local/bin/casper-osk-autotoggle`
  (`casper-osk-autotoggle.service` + udev rule
  `85-casper-osk-autotoggle.rules`) sets
  `org.gnome.desktop.a11y.applications screen-keyboard-enabled` to `false`
  when a real USB keyboard/pointer is present, `true` in tablet mode.
- **dconf defaults** (`/etc/dconf/db/local.d/00-casper-desktop`, compiled by
  `dconf update`): text-scaling 1.25, hot corners off, tap-to-click,
  natural scroll, edge-tiling off, draggable border 24, Adwaita dark via user
  db, favorite apps (CasperTube, CasperBrowse, Settings, Firefox ESR,
  Epiphany, Nautilus, foot, Text Editor, mpv, System Monitor, Disks, Disk
  Usage), `disable-external=true` search providers,
  `screen-keyboard-enabled=false` safe default. `20-casper-phosh` was
  removed. User dconf currently holds the live values.
- **Favorites** (`org.gnome.shell favorite-apps`):
  `com.casperos.CasperTube.desktop`, `com.casperos.CasperBrowse.desktop`,
  `org.gnome.Settings.desktop`, `firefox-esr.desktop`,
  `org.gnome.Epiphany.desktop`, `org.gnome.Nautilus.desktop`, `foot.desktop`,
  `org.gnome.TextEditor.desktop`, `mpv.desktop`,
  `org.gnome.SystemMonitor.desktop`, `org.gnome.DiskUtility.desktop`,
  `org.gnome.baobab.desktop`.
- **User session helpers (systemd user, `gnome-session.target.wants`):**
  `casper-volume-guard.service`, `casper-power-idle-timeout.service`,
  `casper-osk-autotoggle.service`,
  `org.freedesktop.IBus.session.GNOME.service`.
- **Browser:** Firefox ESR default; `/etc/firefox-esr/policies.json` forces
  uBlock Origin, blocks the old enhanced-h264ify ID, disables VP9/AV1 and
  enables VA-API/H.264 prefs; no h264ify install needed.
- **Rotation:** `iio-sensor-proxy` + accelerometer (`orientation-lock=false`);
  `monitors.xml` provides the landscape-right start.

## 4. Audio

- **Server:** PulseAudio 17 (`pulseaudio.service` with
  `10-wait-sound.conf` waiting for `bytcrrt5640`); PipeWire/WirePlumber masked
  for `lvy`. No system-wide PulseAudio autospawn.
- **Card / driver:** `card 0 = bytcr-rt5640`, UCM `HiFi (Mic, Speaker)`,
  SST `snd_soc_sst_bytcr_rt5640`, quirks IN3/JD1/SSP0/MCLK/DIFF_MIC,
  `snd_intel_dspcfg.dsp_driver=2`, `snd_hda_intel.power_save=0`.
- **Mixer:** DAC1/DAC2 = 0 dB, speaker routing on, **Speaker Playback
  Volume = 35,35 (+6 dB)** at the time of audit (range 0–39 = −46.5…+12 dB);
  `/var/lib/alsa/asound.state` holds 33,33 (+3 dB) and is overwritten at
  shutdown.
- **Filter / default sink:** `/etc/pulse/default.pa.d/90-casper-basscut.pa`
  loads `module-ladspa-sink sink_name=basscut` →
  `highpass_iir_1890 control=800,3`, default sink `basscut`; guards in
  `/usr/local/bin/casper-volume-guard` (raises restores < 55 % to 80 %,
  balances L/R, resets internal mic to 45 %). Rationale: measured speaker
  rattle at ≤ 750 Hz when loud; ≥ 800 Hz clean up to +12 dB.
- **Open defect (H-01, issue #1):** `module-ladspa-sink` forwards only mute,
  not volume, so `basscut` is a second software volume stage independent of
  the RT5640 Speaker volume; at 80 % net output is ≈ +0.2 dB (not +6 dB), and
  100 % caps at ≈ +6 dB. Guard is one-shot at login and never sets master.
  Keep in mind when judging loudness.

## 5. Performance & memory

- **EIST:** `casper-cpu-eist.service` writes `IA32_MISC_ENABLE` bit 16 on all
  CPUs at boot (also early in initramfs via `00-casper-eist`) — 1.333 GHz on
  all 4 cores (was locked 500 MHz). `casper-cpu-governor.service` sets
  `schedutil`.
- **Burst/turbo:** disabled (`intel_pstate/no_turbo=1`, bit 38 set); 1.83 GHz
  not available (open issue #11).
- **Idle:** `intel_idle.max_cstate=1` (5.15 touchscreen-freeze workaround,
  carried to 6.12); i915 PSR/DC/FBC disabled; USB autosuspend off.
- **Memory:** zram 2 GB lz4 (priority 100), `vm.swappiness=60`,
  `vm.page-cluster=0`, `vm.watermark_scale_factor=75`, THP never, KSM off,
  zswap off; earlyoom active (`--prefer` browsers, `--avoid` shell/mutter/
  session/systemd/pipewire/etc.; `After=zramswap.service` drop-in);
  `/etc/sysctl.d/99-casper-perf.conf` (comment still says 180 — issue #13).
- **Idle footprint (after reboot, 2026-12-30):** ~880–900 MB used / ~1.0 GB
  available including `opencode-service` (~320–420 MB) and GNOME Shell
  (~80–200 MB startup); GNOME shell settles ~82 MB RSS.

## 6. Networking & power

- **Wi-Fi:** `r8723bs` with firmware, powersave off
  (`rtw_power_mgnt=0`, `rtw_ips_mode=0`), NM conf
  `99-casper-wifi-powersave.conf`; `casper-wifi-recover.timer/service`
  recovers missing wlan0 once at boot then stops (issue #24).
  `NetworkManager.service` is disabled as a boot unit and started by
  `casper-network-delay.timer` (+20 s) via `systemctl start`.
  Wi-Fi via `wpa_supplicant.service`; `ip_forward=0`; BBR + fq sysctls.
  DNS: plain `/etc/resolv.conf` (no systemd-resolved). Saved profiles include
  one open network with autoconnect and one WPA profile without stored PSK
  (issue #21). `bluetoothd` runs while `hci0` is rfkill soft-blocked.
- **Power/lid:** `logind.conf.d/99-casper-power.conf` — `HandlePowerKey=lock`,
  suspend/hibernate keys ignore, `HandleLidSwitch=suspend`,
  `HandleLidSwitchExternalPower=suspend`. `casper-suspend-tweaks.service`
  before `sleep.target`; `/usr/lib/systemd/system-sleep/casper-resume`
  restores touchscreen/Wi-Fi after resume. s2idle only (no S3); resume not
  re-verified since suspend re-enable — issue #17.
- **Thermal:** `thermald` masked; hwmon/acpitz/DTS partly broken, current
  temps ~54–59 °C idle, no throttling; Tjmax 90 °C hardware protection.
- **Charger:** AXP288 delayed-load service/timer
  (`casper-load-charger`, `casper-axp288-charger.timer` at +10 s) avoids the
  5.15 power-supply Oops; wakeup sources disabled. Battery health unreadable
  (no design capacity/cycle count), no charge limit; stays ~98–100 % on AC.

## 7. Storage, backup & housekeeping

- **Filesystems:** `/dev/mmcblk2p2` ext4 28.6 G mounted `/` (`noatime,
  commit=60, errors=remount-ro`), `/dev/mmcblk2p1` 512 MB FAT ESP at `/efi`
  (mounted by gpt-auto; not in fstab). 14 G free (49 % used). eMMC health
  `life_time 0x01`, `pre_eol_info 0x01`; weekly `fstrim.timer`.
- **Backup:** `/usr/local/bin/casper-backup` + `casper-backup.timer`
  (nightly 00:00, `Persistent=false`). `rsync -aH --delete --numeric-ids
  --safe-links`; home excludes `.cache/`, `.var/app/*/cache/`,
  `.local/share/waydroid/`, Firefox caches, `.opencode/`, `.local/share/opencode`,
  `snap/`, `.npm/`, `bin/deno`; mirrors `/etc`, `/usr/local`,
  `/usr/share/plymouth/themes`, `/usr/lib/systemd/system-sleep`,
  `/usr/src/casper-mma8653`, `/usr/src/casper-boot-anim`,
  `/usr/src/casper-i915-backlight`, `/var/lib/AccountsService/users` and
  `grub.cfg`. Target: external `/mnt/backup` or
  `/media/lvy/BACKUP|backup` if mounted, else local
  `/var/backups/casper-backup` (currently 4.4 G, local only, includes
  plaintext credentials — issue #6).
- **Audit/cleanup backups on device:** `/var/backups/casper-cleanup-20261230/`
  (removed hibernate/Fast Boot files, pre-cleanup initrds, grub.cfg, original
  configs), `/var/backups/casper-gnome-20261230/` (pre-GNOME dpkg list,
  scripts, units), `/var/backups/casper-remove-phosh-20261230/` (Phosh
  scripts/units/dconf). `/var/backups/casper-backup` is the nightly copy.
- **Journald:** `/etc/systemd/journald.conf.d/casper.conf` —
  `SystemMaxUse=64M`, `SystemMaxFileSize=8M`, `MaxRetentionSec=7day`
  (raised from 16M on 2026-12-30). No systemd-coredump/apport, no logrotate
  (issue #7).

## 8. Custom units & scripts (current)

| Unit / script | Purpose |
|---|---|
| `greetd.service` (`casper-start-gnome`) | autologin → GNOME 48 Wayland; DRM wait, Plymouth quit, env + look, gnome-session |
| `casper-cpu-eist.service` (+ initrd `00-casper-eist`) | unlock EIST (IA32_MISC_ENABLE bit16) → 1.33 GHz |
| `casper-cpu-governor.service` / `casper-set-governor` | schedutil (or performance) governor |
| `casper-axp288-charger.service`+`.timer` / `casper-load-charger` | delayed axp288 charger load (+10 s) |
| `casper-network-delay.service`+`.timer` | start wpa_supplicant + NetworkManager at ~20 s |
| `casper-wifi-recover.service`+`.timer` / `casper-wifi-recover` | recover missing wlan0 at boot |
| `casper-volume-guard.service` / `casper-volume-guard` | default sink + volume/mic guard (see audio caveat) |
| `casper-osk-autotoggle.service` + udev / `casper-osk-autotoggle` | toggle on-screen keyboard on dock/undock |
| `casper-power-idle-timeout.service` / `casper-power-idle-timeout` | idle blank 900 s AC / 60 s battery (5 s poll) |
| `casper-touchscreen-watchdog.service` / `casper-touchscreen-watchdog`, `touchscreen-reset` | reset wedged FTSC1000 touchscreen |
| `casper-suspend-tweaks.service` / `casper-suspend-tweaks` | disable AXP288 wakeup sources (matches old names; partially no-op on 6.12) |
| `casper-backup.timer` / `casper-backup` | nightly backup |
| `casper-nvram.service` (done-file set; skips) | NVRAM boot entry repair (ran once) |
| `casper-growroot.service` (masked) | root grown at first boot, now masked |
| `casper-optimize-initramfs.service` (masked) | stale `mmcblk0` check, unused |
| `n220-agent-resume.service`, `n220-health-verify.service`, `n220-grub-bless.service`, `n220-rollback.service`, `n220-*` | Phase 0.5 boot harness (currently IDLE; health threshold stale — issue #8) |
| `casper-wait-drm` | wait for `/dev/dri/card0` before greetd/session |
| `zramswap.service` / `earlyoom.service` | 2 GB lz4 swap / OOM protection |
| `opencode-service.service` (user, enabled, linger) | always-on OpenCode `serve --service` |
| `pulseaudio.service` (user) + `10-wait-sound.conf` | audio server |
| `fstrim.timer`, `dpkg-db-backup.timer`, `casper-backup.timer` | periodic housekeeping |
| `user@1000` linger | starts user manager (pulseaudio, opencode-service) at boot |

Removed Phosh-only items 2026-12-30: `phosh`/`phoc`/`squeekboard`/`feedbackd`/
`libgmobile`/`xdg-desktop-portal-phosh` packages, `casper-start-phosh`,
`casper-start-session`, `casper-session-select`, `casper-ui-scale-autotoggle`
(+service), `casper-enter-unlock` (+service/source), splash-handoff shim
(+source), Phosh portal config, `20-casper-phosh` dconf.

## 9. Android / ATL / apps

- **APK Starter** Flatpak (`io.github.Jimbambuli.ApkStarter`, binary 0.9.7,
  metadata 0.9.6, local origin `apkstarter-origin`, not Flathub) carries
  Android Translation Layer (`da8a03c7`) + microG; apps installed:
  WhatsApp, YouTube ReVanced, microG. Known limits: DroidGuard/PoTokens/SafetyNet
  unusable, no VA-API (software H.264), no background push after suspend.
- **Workspace:** `/home/lvy/dev/atl-sprint` (~1.6 GB: repos, artifacts,
  worktrees, logs; clean git trees). Contains sensitive debug tarballs and
  chat screenshots (privacy leftover, issue #20).
- **Desktop apps:** Firefox ESR (default, uBlock), Epiphany, Nautilus, foot,
  Text Editor, mpv, yt-dlp 2026.12.12 + Deno 2.9.9 config, zathura, imv,
  CasperTube (`caspertube`), CasperBrowse (`casperbrowse`),
  gnome-control-center, System Monitor, Disk Utility, baobab, flatpak/ApkStarter.
- **OpenCode:** `/etc/systemd/user/opencode-service.service` enabled,
  starts after wlan0 IPv4 via ExecStartPre loop (≤60 s), `MemoryHigh=512M`,
  `Nice=5`, `CPUWeight=50`, `BUF_JSC_forceRAMSize=512M`; data in
  `~/.local/share/opencode` (contains GitHub OAuth token in `opencode.db`,
  mode 600). Remote pairing runs as `lvy` — treat as root-equivalent; see
  issue #4.

## 10. Known open defects (short list)

Full table: [`audit/2026-12-29/README.md`](audit/2026-12-29/README.md) and
GitHub issues #1–#25.

- **#1 / H-01** audio LADSPA volume not shared with Speaker sink (above).
- **#3 / H-03** no auth boundary: empty password, NOPASSWD sudo, autologin, no
  disk encryption; GNOME lock screen not a security control.
- **#4 / H-04** OpenCode remote pairing as root-equivalent user; token in
  `opencode.db`; policy mutable globs.
- **#5 / H-05** kernel hardening off (`mitigations=off`, AppArmor off, etc.).
- **#6 / H-06** local-only backup, includes plaintext credentials.
- **#7 / H-07** log retention ~1 day at 64 M, no coredumps/logrotate/auth logs.
- **#8 / H-08** n220 health gate expects Speaker ≤31 (live 35); golden initrd
  naming breaks `update-initramfs`; stage-reboot preflight stale.
- **#9 / H-09** `build/` + CI + older docs drift from live; installer CI red;
  latest release lacks installer ISO.
- **#10 / H-10** `SWITCH_TOKEN` redacted locally but not rotated upstream.
- **#11–#25** turbo disabled; `mma8653_accel` out-of-tree/not DKMS; auto
  updates masked; ESP dirty & no `dosfstools`; s2idle unverified; battery
  telemetry missing; camera unbound; Android/ATL leftovers; cleanup sweep.
- Active fixes confirmed 2026-12-30: hibernate/Fast Boot removed (#2 closed),
  Plymouth stuck daemon fixed, security updates applied, Phosh removed,
  GNOME 48 verified.

## 11. Handy verification commands

```bash
# session / desktop
loginctl show-session "$XDG_SESSION_ID" -p Type -p Desktop -p Service
pgrep -a gnome-shell; pgrep -a plymouthd || echo "no plymouthd"
systemctl --failed --no-legend; systemctl --user --failed --no-legend

# kernel / boot
uname -r; cat /proc/cmdline; systemctl is-active wdat_wdt
lsinitramfs /boot/initrd.img-6.12.122+deb13-amd64 | grep -ciE 'hibernate|fastboot'   # 0

# audio
pactl get-default-sink; amixer -c 0 sget 'Speaker Playback Volume' | grep -E 'Front (Left|Right)'

# storage / memory
df -h /; zramctl; free -m; systemctl is-enabled zramswap earlyoom

# backup / logs
systemctl list-timers 'casper-*' 'fstrim*' 'dpkg-db-*' --all
journalctl --disk-usage; sudo du -sh /var/backups/casper-backup
```
