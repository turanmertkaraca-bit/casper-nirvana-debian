# CasperOS — Full OS & Device Audit (2026-12-29)

> **Follow-up (2026-12-30):** cleanup applied after this audit — hibernate/Fast
> Boot removed (cold poweroff restored), stuck `plymouthd` fixed, security
> updates applied, backup slimmed 7.4 G → 4.4 G, disk 10 G → 14 G free, token
> redacted. Details and verification: [2026-12-30 cleanup addendum](../2026-12-30-cleanup.md).
>
> **GNOME trial (2026-12-30):** GNOME 48 installed as the default greetd
> session without GDM and verified live after a cold boot; OpenCode autostart
> restored at the owner's request — see [GNOME 48 trial notes](../2026-12-30-gnome-trial.md).
>
> **GNOME-only (2026-12-30):** Phosh removed at the owner's request — packages,
> session scripts, services and configs stripped; greetd starts GNOME directly
> — see [Phosh removal notes](../2026-12-30-phosh-removed.md).

Read-only, evidence-based audit of the live **Casper Nirvana N220** tablet running
CasperOS 1.0, performed on **2026-12-29** by **20 parallel specialist subagents**.
Each subagent inspected one domain of the live system (hardware, storage, boot,
kernel, CPU, memory, audio, display, networking, security, systemd, desktop,
packages, custom scripts, logs, fix history, apps, Android/ATL, power, repo) and
wrote an independent report; this page is the consolidated index, scorecard and
prioritized problem/fix register.

- **Machine:** `casper-n220` (user `lvy`) — Casper Nirvana N220 tablet
- **OS:** "Casper Nirvana OS 1.0" (`ID=casperos`, Debian 13 trixie base)
- **Kernel:** `6.12.122+deb13-amd64` (default) + Ubuntu mainline `5.15.165` golden fallback
- **Hardware:** Intel Atom Z3735F (Bay Trail, 4C/4T, 1.33 GHz), 2 GB RAM, 29 GB eMMC
  (root `/dev/mmcblk1p2`, 18 G used / 9.0 G free), 800x1280 DSI panel (rotated to
  landscape), bytcr-rt5640 audio, RTL8723BS Wi-Fi/BT, MMA8653 accelerometer,
  OV2680 camera (unbound), 32-bit UEFI, Secure Boot off
- **Live session:** greetd autologin → Phosh/Phoc (Wayland) + squeekboard;
  PulseAudio 17 + RT5640 UCM + 800 Hz LADSPA basscut; zram 2 GB lz4, `swappiness=60`
- **Boot:** 26.9 s total (kernel 11.3 s, userspace 6.9 s, graphical +5.4 s); 0 failed systemd units
- **Fixes history:** 60 problem–fix pairs catalogued from 2026-12-16 → 2026-12-29
  (33 verified active, 8 partial, 4 regressed/broken, 2 unverified, 13 obsolete) —
  see [`16-history-fixes-register.md`](domains/16-history-fixes-register.md)

> **Publication note:** all 20 subagent reports were scrubbed before publication:
> no tokens, passwords, Wi-Fi PSKs, MAC addresses, serial numbers or root-partition
> UUIDs are included. Pre-existing local files (deploy bundle, Android softboot doc)
> still contain a plaintext switch token and must be cleaned before publishing them —
> see H-10.

---

## Scorecard

Raw finding rows across the 20 domain reports (overlapping issues appear in more than
one domain; the deduplicated register below collapses them). **218 finding rows:
19 High, 62 Medium, 98 Low, 39 Info.**

| # | Domain report | High | Med | Low | Info | Total |
|---|---------------|-----:|----:|----:|-----:|------:|
| 01 | [Hardware & device inventory](domains/01-hardware-device-inventory.md) | 1 | 1 | 6 | 2 | 10 |
| 02 | [Storage, filesystems, eMMC, backups](domains/02-storage-filesystems.md) | 2 | 2 | 5 | 2 | 11 |
| 03 | [Boot chain, GRUB, kernels, initramfs, harness](domains/03-boot-chain-grub-kernel.md) | 1 | 4 | 5 | 1 | 11 |
| 04 | [Kernel, drivers, modules, firmware, dmesg](domains/04-kernel-drivers-modules.md) | 0 | 2 | 7 | 4 | 13 |
| 05 | [CPU performance, frequency, power, thermal](domains/05-cpu-performance-power.md) | 0 | 2 | 3 | 3 | 8 |
| 06 | [Memory, swap, zram, OOM](domains/06-memory-swap-oom.md) | 0 | 3 | 3 | 1 | 7 |
| 07 | [Audio stack (PulseAudio, RT5640, LADSPA, guard)](domains/07-audio-stack.md) | 1 | 2 | 3 | 1 | 7 |
| 08 | [Display, graphics, backlight, touch, rotation](domains/08-display-graphics-touch.md) | 0 | 1 | 5 | 2 | 8 |
| 09 | [Networking, Wi-Fi, BT, ports, firewall](domains/09-networking-wifi-bt-ports.md) | 0 | 0 | 5 | 5 | 10 |
| 10 | [Security, users, permissions, secrets](domains/10-security-hardening-users-secrets.md) | 1 | 5 | 3 | 1 | 10 |
| 11 | [Systemd services, units, timers](domains/11-services-systemd.md) | 0 | 3 | 5 | 2 | 10 |
| 12 | [Desktop session, locale, input](domains/12-desktop-session-locale-input.md) | 1 | 3 | 5 | 0 | 9 |
| 13 | [Packages, APT, repositories, updates](domains/13-packages-apt-updates.md) | 0 | 3 | 5 | 4 | 12 |
| 14 | [Custom CasperOS scripts, units, harness](domains/14-custom-casperos-scripts.md) | 5 | 6 | 8 | 1 | 20 |
| 15 | [Logs, errors, crashes, coredumps, pstore](domains/15-logs-errors-crashes.md) | 1 | 3 | 8 | 2 | 14 |
| 16 | [History of fixes, timeline, register](domains/16-history-fixes-register.md) | 2 | 7 | 4 | 2 | 15 |
| 17 | [Applications, dev tooling, home usage](domains/17-applications-devtooling.md) | 0 | 2 | 6 | 2 | 10 |
| 18 | [Android / ATL / APK Starter](domains/18-android-atl-softboot.md) | 0 | 3 | 4 | 1 | 8 |
| 19 | [Power, battery, suspend, USB](domains/19-power-battery-suspend-usb.md) | 1 | 4 | 4 | 1 | 10 |
| 20 | [Repository / GitHub gap analysis](domains/20-repo-github-gap-analysis.md) | 3 | 6 | 4 | 2 | 15 |
| | **Total (raw rows, overlapping)** | **19** | **62** | **98** | **39** | **218** |

Status of all rows: **Open**, except 07 #7 and 15 #13 which are marked **Mitigated**. Prior fixes that are verified active are listed in the
[Fixes verified active](#fixes-verified-active) section and in report 16.

---

## Deduplicated prioritized register

IDs below are stable for issue tracking. "Refs" point to domain report + finding number.

### High

| ID | Area | Problem | Impact / evidence | Recommended fix | Refs |
|----|------|---------|-------------------|-----------------|------|
| **H-01** | Audio | **Audio gain fix's core premise is false: `basscut` volume is not shared with the real Speaker sink.** Two independent volume stages exist; the guard controls the virtual sink, never the hardware mixer. | Default 80 % yields ≈ +0.2 dB net (not +6 dB); 100 % caps at ≈ +6 dB (not +12 dB); guard is one-shot at login and never sets master; `amixer` Speaker `35,35` (+6 dB) was observed live but is not enforced, and `basscut` was seen muted. `/var/lib/alsa/asound.state` stores `33,33` (+3 dB), not 35,35. | Replace LADSPA sink with a chain that shares one volume (or have the guard set both `basscut` and the real Speaker sink); set master to target; make guard a persistent service/timer; persist 35,35 in ALSA state; re-measure 80 %/100 % output. | 07 #1, 07 #4, 07 #5, 14 #19, 16 #1 |
| **H-02** | Boot / power | **Fast Boot / compressed hibernate is broken, and cross-kernel resume is unsafe.** | Image `/var/lib/casper-hibernate/image` (2 GiB at fixed offset) is missing; `--status` reports no valid superblock; every power-off since 2026-12-24 logs `rc=1` and silently falls back to clean poweroff; `--verify-image` falsely exits 0; `casper-hibernate-resume` ignores `noresume`/`n220_golden=1` and never compares kernel version, so a 5.15/golden boot could resume a 6.12 image; fastboot app-closer kills PulseAudio and OpenCode without restarting them. | Add kernel-version + cmdline guard to `casper-hibernate-resume` and fix `--verify-image`; either recapture the 6.12 image (documented procedure needs a 2 GiB preallocated file) or disable the Fast Boot path until fixed; stop killing PulseAudio (restart it or exclude it); make failure visible to the user. | 03 #1, 02 #4, 14 #1/#5/#8, 19 #1, 16 #2 |
| **H-03** | Security | **No authentication boundary: physical/local access = root.** | `lvy` has empty password + `NOPASSWD: ALL` sudo; greetd autologins into Phosh; lock screen is swipe-only (`require-unlock=false` + root `casper-enter-unlock` injects Enter/Space); no disk encryption; `pam_unix.so nullok` means any PAM path accepts a blank password (no sshd currently). | Accepted personal-tablet trade-off, but document it clearly; if any hardening is wanted: set a password/PIN, disable autologin, enable disk encryption (reinstall), drop `nullok`, restrict autologin user, remove the Enter-unlock helper. | 10 #1/#2/#4, 12 #3, 14 #3, 16 #14 |
| **H-04** | Security | **OpenCode remote pairing/tunnel runs at boot as `lvy` with full sudo; the OpenCode policy is only mutable string globs, not a boundary.** GitHub OAuth token is stored in plaintext in `opencode.db` (3 occurrences, 0600). | `/etc/opencode/opencode.json` is writable/modifiable (policies substring-glob) and the pairing deny was removed; remote client is effectively root; token rotation advisable. | Decide whether remote pairing is needed; if yes use a dedicated unprivileged user/cgroup and move secrets to a keyring/agent, rotate the GitHub token, chmod/replace `opencode.db` storage, restore pairing/deny rules and make the config immutable. | 10 #3/#5, 14 #3, 11 Info |
| **H-05** | Security / kernel | **Kernel memory-integrity hardening is disabled by design** (`mitigations=off`, `init_on_alloc=0`, `init_on_free=0`, `page_poison=0`, `slub_debug=-`, `randomize_kstack_offset=0`, `audit=0`, `apparmor=0`) while the CPU is reported Vulnerable to Meltdown/MDS/Spectre v1/v2. | Deliberate speed trade-off documented in repo README; AppArmor LSM not active; no firewall. Fine for a personal offline media tablet, not for untrusted code. | Keep documented disclosure in README (already present); consider restoring `apparmor=1`/`randomize_kstack_offset=1`/`init_on_free=1` selectively and measuring cost; enable nftables/ufw host firewall. | 01 #1, 04 #2, 10 #6, 09 #1 |
| **H-06** | Storage | **The only backup is 8.5 GiB on the same 29 GiB eMMC, bloated and containing plaintext credentials; no off-device copy.** | `/var/backups/casper-backup` = 8.5 G (~30 % of root); hardlink expansion because rsync lacks `-H` (Flatpak 4.0 G vs 1.9 G live, ApkStarter 2.8 G vs 1.5 G, 283 M stale Waydroid data); includes `~/.config/gh/hosts.yml`, browser profiles, keyrings; log marks `local-fallback`; 2015 eMMC. | Add `-H` to rsync, prune excludes (caches, `.var`, Waydroid, gh config unless encrypted), move backup off-device (USB/SD/remote) with encryption, add failure alerting, keep a retention window; free ~3.5 G by removing old snapshot first. | 02 #1/#2/#3, 14 #7, 16 #8, 15 #8 |
| **H-07** | Observability | **Journal retention is ~19.5 h (16 MB cap), crash dumps are not captured, logrotate/auth logs absent.** | Boot -2 vanished and boot -1 shrank during the audit; no `systemd-coredump`/`apport`/`coredumpctl`, `core_pattern=core`, `ulimit -c 0`; no logrotate installed despite configs; no `wtmp`/`btmp`/`auth.log`. A repeated crash or regression cannot be investigated. | Raise journald `SystemMaxUse` (e.g. 200–300 M) and keep multiple boots; install `systemd-coredump` and `dosfstools`/`logrotate`; enable persistent auth logging if desired. | 15 #1/#4/#5/#6, 02 #10, 10 #9 |
| **H-08** | Boot / harness | **n220 health/rollback flow is stale and would roll back good boots; initramfs plumbing is broken.** | `n220-health-check` requires Speaker hw ≤ 31 but live tuning is 35 → any candidate boot fails a critical probe and rolls back. `boot-complete.target` never activated (verify runs only via `n220-agent-resume`); `n220-stage-reboot` requires `saved_entry=n220-golden` while live is 6.12 and probes `/boot/efi`; `/boot/vmlinuz-golden`/`initrd.img-golden` make `linux-version` treat golden as newest, producing broken `initrd.img-golden.new` and forcing `update_initramfs=no`; `state.json`/`health-verify.json` stale; `n220-health-check --trigger-rollback` syntax mismatches argparse. | Update health thresholds (allow hw 35) and state files; wire `boot-complete.target`; fix preflight to current entry and `/efi`; move/rename golden artifacts so they are not treated as newest kernel (e.g. keep out of `/boot` version pattern) and re-enable normal initramfs update triggers; test candidate→verify→rollback path. | 14 #2/#6/#9, 11 #2, 03 #3/#4/#10, 16 #4/#5 |
| **H-09** | Repo / docs / CI | **Public repo/CI/docs are out of sync with the live system and releases are broken.** | All 10 latest CI runs fail (installer job `casperos: fixup exited 1`, 1500 s timeout); README's primary install path (`casper-install.iso`, `casper-flash.iso.xz.00/.01`) does not match latest v1.2.0 assets; docs describe GNOME/GDM + PipeWire + swappiness 180 + 1366x768 while live is greetd/Phosh + PulseAudio/LADSPA + swappiness 60 + 800x1280; 12 days of live fixes unpublished; legacy docs stale; no LICENSE; repo build configs would revert live tuning (swappiness, earlyoom, zram docs). | Fix installer CI or document it; publish correct release assets/instructions; add live-vs-image caveat in README; sync build configs with deliberate live tuning; add LICENSE; archive or label legacy docs; publish live-only component docs (basscut, harness, Phosh switch, `mma8653_accel`, audio gain fix). | 20 #1–#13, 12 #1, 16 #6, 06 #2/#3, 05 #5, 09 #4 |
| **H-10** | Security / publishing | **Plaintext `SWITCH_TOKEN` sits in local bundle/docs intended for publication; bundle is stale and contains undeployed Android-mode files.** | `/home/lvy/casperos-fixes-bundle/etc/n220-mode.conf` (0644) and `home/lvy/n220-2026-12-25-android-softboot.md` contain the token (not reproduced here); the bundle lacks newer live audio/NM fixes and includes vendored yt-dlp/deno. | Rotate/revoke the token first, remove it from docs (placeholder/env), scan repo history, reconcile/delete stale Android-mode files from the bundle, sync bundle from live, then publish curated `live/` docs. | 14 #4, 20 #8, 07 #3, 09 #4 |

### Medium (grouped)

| ID | Area | Problem | Recommended fix | Refs |
|----|------|---------|-----------------|------|
| **M-01** | CPU / thermal | 1.83 GHz burst/turbo disabled (`no_turbo=1`, bit 38); `casper-set-governor` writes a nonexistent sysfs path; `intel_idle.max_cstate=1` (5.15 touchscreen workaround) carried to 6.12 without retest; thermal table broken (acpitz no trips, STI1/STR2 −273 °C, soc_dts trip 0 °C, thermald masked). | Fix burst-enable path or document cap; retest cstate >1 on 6.12; configure plausible thermal trips/monitor temps. | 05 #1/#3/#4, 01 #3/#4, 19 #6 |
| **M-02** | Performance | Stuck initrd `plymouthd` (PID 283) spins ~3.5 % CPU for hours; quit services masked; `plymouth.debug` in cmdline; Phoc splash handoff fails/takes ~2 s. | Unmask/repair `plymouth-quit*` or explicitly quit/kill `plymouthd` as root after session start; remove `splash`/`plymouth.debug` from production cmdline if Plymouth is retired. | 05 #2, 11 #1, 08 #3, 16 #3 |
| **M-03** | Memory | Shutdown `zramswap` ExecStop runs `swapoff` under memory pressure → OOM kills swapoff, unit fails `oom-kill` (~8 s CPU); zram has no physical cap (peak 726 MiB); `/tmp` 512 MB rw without `nodev,nosuid`; `/dev/shm` ~956 MB. | Change zramswap stop to not fail shutdown (disable swapoff or lower priority), set `mem_limit`, harden tmpfs mounts. | 06 #1/#5/#6, 15 #2, 11 #5 |
| **M-04** | Apps / memory | Always-on `opencode-service` sits at its 512 MiB `MemoryHigh` ceiling and pushes ~0.5 GiB into swap on a 2 GB tablet (117 tasks); it is enabled at boot. | Raise/lower memory limits deliberately, avoid running OpenCode when idle, or make it start on demand. | 17 #1, 06 #7, 11 Info |
| **M-05** | Kernel | `mma8653_accel` is an unsigned out-of-tree module with no headers/DKMS; its Makefile compiles the 5.15-API source, not `mma8653_accel-6.12.c`; next 6.12 kernel update breaks the accelerometer. | Add DKMS package or build hook, fix Makefile for 6.12, sign/document taint. | 04 #1, 03 #9 |
| **M-06** | Packages | 5 pending security updates (sudo, WebKitGTK/JavaScriptCore); automatic updates fully masked; 9 held packages incl. GRUB and Phosh stack while package-owned `/usr/sbin/update-grub`, `/usr/bin/phoc`, `/usr/libexec/phosh` are locally patched; Casper branding in `/usr/lib/os-release` gets overwritten on `base-files` upgrade; dpkg `path-exclude` + `force-unsafe-io` active (18k missing files). | Apply pending security updates (sudo/WebKit); review holds and local patches; add unattended security updates or a timer; move branding to a conffile-safe mechanism; remove `force-unsafe-io`. | 13 #1–#5 |
| **M-07** | Storage / boot | ESP is FAT-dirty on every mount (`Volume was not properly unmounted`), no `dosfstools`/`fsck.fat` installed; ESP mounted at `/efi` while scripts assume `/boot/efi`; ext4 on-disk error policy `Continue`; scheduled fsck disabled. | Install `dosfstools` and run fsck on the ESP (while unmounted), fix mount path assumptions, set ext4 error behavior/periodic check policy. | 02 #5/#6/#7, 04 #10, 15 #3 |
| **M-08** | Display / power | s2idle resume unverified since suspend was re-enabled (zero suspend events in retained journal); known history of DRM-master loss after resume; Phoc DSI-1 atomic-commit EBUSY bursts (6–10/boot); wake lag/stacked-surface warnings. | Test suspend/resume explicitly with logging (`pm_debug_messages`), review `casper-resume` and DRM master handling, track Phoc EBUSY bursts. | 08 #1/#2/#4, 19 #5, 16 #7 |
| **M-09** | Power | Battery health unassessable (no `charge_full_design`/`cycle_count`; UPower shows 0 Wh design and misleading 100 % capacity); no charge limit; battery held at 98–100 % on AC constantly; RAPL readings implausible. | Treat battery health as unknown, avoid leaving at 100 % if possible, add charge-threshold support if firmware allows, remove misleading docs/README claims. | 19 #2/#3/#7, 01 #9 |
| **M-10** | Power / CPU | `casper-power-idle-timeout.service` polls `gsettings` every 5 s, burns ~0.8 % of a core (54 s CPU in 1h49m) and flips timeout on charger flicker. | React to UPower/AC udev events instead of polling. | 19 #4 |
| **M-11** | Desktop / locale | Xwayland keyboard layout is `us` while Wayland/system is `tr` (Phoc lacks `XKB_DEFAULT_LAYOUT=tr`); console keymap `ISO-8859-15` has no Turkish glyphs; stale GDM/GNOME leftovers (`monitors.xml`, dconf profile, gdm pam, dconf entries); missing Phosh sound theme, Firefox tr l10n/hunspell; portal ScreenCast/Screenshot disabled. | Set Xwayland layout tr, fix console keymap (`tr`), clean stale GNOME files, add Turkish l10n packages. | 12 #2/#4/#5 |
| **M-12** | Android / ATL | Stale Phosh favorites point to removed `n220-android.desktop`/`casper-return-phosh.desktop`; softboot doc still claims Waydroid "WORKING" though stack removed 2026-12-27; ATL workspace 1.5 GB (604 MB git pack, duplicate APK 162 MB, 394 MB artifacts) + 223 MB `atl-doctor` cache; Flatpak/ApkStarter ~3.4 GB; sideloaded local origin won't auto-update; sensitive debug tarballs/screenshots in `logs/`; app version metadata 0.9.7 vs 0.9.6. | Clean favorites, add superseded banner + ATL README to old doc, prune workspace/caches, remove sensitive evidence, fix Flatpak origin/metainfo, document microG/ATL limitations. | 18 #1–#7, 17 #2–#8 |
| **M-13** | Networking | No host firewall (nftables/ufw absent); weak sysctls (`rp_filter=0`, accept/send redirects=1); saved open Wi-Fi profile autoconnects; incomplete WPA profile with missing PSK; Bluetooth persistently soft-blocked causing boot errors; bundle missing wifi-powersave conf; rx_dropped counter anomaly; DNS plaintext, no cache. | Install/configure nftables or ufw; set rp_filter=1 and disable redirects; delete/fix stale profiles; unblock BT or mask bluetoothd noise; sync bundle. | 09 #1–#10, 10 #7 |
| **M-14** | Hardware | Both OV2680 camera sensors unbound (deferred probe "waiting for fwnode graph endpoint"), no `/dev/video*`; 6.12 config lacks atomisp present in 5.15. | Document camera as unsupported on 6.12 or test 5.15/atomisp, investigate media graph firmware endpoints. | 01 #2, 04 #5 |
| **M-15** | Repo / docs | No LICENSE; stale legacy docs; repo display resolution 1366x768 vs real 800x1280; placeholder preseed password `casper0s` visible; repo governance missing (templates, SECURITY, topics); release `demo-latest` stale; setup claims "nothing runs after first boot" but first-boot services exist. | Add LICENSE, archive legacy docs, fix configs/README inaccuracies, sanitize preseed placeholder, add templates/topics, clean stale releases. | 20 #4–#13 |
| **M-16** | Boot / docs | Deploy bundle and MANIFEST stale vs live (audio/NM/power/resume files missing or older); bundle contains plaintext token; `casper-*` scripts contain stale device paths and no-op logic (`casper-suspend-tweaks` matches nothing on 6.12, `casper-optimize-initramfs` stale `mmcblk0`, `casper-nvram` marks done on failure, `casper-wifi-recover` stops after first success, `--fast-menu` skips `casper-grub-fix`, `n220-resume.py` duplicate journal call). | Sync bundle from live after scrubbing secrets, fix/retire stale scripts, re-verify on 6.12. | 14 #10–#20, 16 #5 |

### Low / Info highlights (not exhaustive — see domain reports)

- ACPI firmware defects (Insyde 2015): no MMCONFIG, byt_gpio IRQ bug, acpitz no trips; unfixable without BIOS update. `01 #3`
- Firmware update path absent: no `fwupd`/firmware-attributes; ESRT version meaningless; Secure Boot off. `01 #6`
- Kernel taint 13380 (`S U C O E`) fully explained (casper-eist MSR write, i915 options, staging r8723bs, unsigned mma8653); no current-boot oops/BUG/WARN; historical 2026-12-17 `axp288_charger` NULL-deref Oops in pstore, workaround active. `04 #3`, `15 #13`
- Locally edited package-owned 5.15 blacklist file under `/lib/modprobe.d`; package reinstall restores `wdat_wdt` blacklist. `04 #4`
- Deprecated `dmic_detect=0` in 3 places; duplicate `LIBVA_DRIVER_NAME` in 4 places; duplicate/stale modprobe & env config; stale `/boot/initrd.img-golden.new`/`.dpkg-bak`. `04 #6/#8`, `08 #7`
- Initramfs watchdog log falsely says `wdat_wdt NOT loaded` though it is present/active (60 s). `04 #7`
- No crash capture, no logrotate, no auth logs; journal 16 MB cap. `15 #4–#6`, see H-07
- `xkbcommon` error each boot (initramfs before real root), harmless. `15 #11`
- Bluetooth soft-blocked; `bluetoothd` error at every boot. `09 #6`
- Pending cleanup: apt cache 129–224 MB, reserved blocks 1.2 GiB, stale initrds, pip cache 50 MB, 7 orphaned `test_*.py` profiles/caches, stale Firefox profile marked Default=1, 3 portal `.desktop` files with invalid quoting. `02 #8`, `17 #5–#7`
- Shell history/token hygiene: repo secret scan clean; no SSH keys; gh config 0600; no secrets in history/env; no world-writable regular files; standard setuid/capabilities. `10`, `15`, `20 #14`
- Stale UPower history files for an old external phone (name removed here) in `/var/lib/upower/`. `19 #10`
- Swift Boot: `splash plymouth.debug` still in cmdline; `update_initramfs=no`; `--fast-menu` doesn't call `casper-grub-fix`. `03`, `14`
- Watchdog notice at shutdown (`watchdog0: watchdog did not stop!`) harmless when shutdown completes; the 2-min timeout matters only on hang. `15 #14`
- `swappiness` comment says 180 while live is 60; repo config still 180/125; earlyoom repo config stale. `06 #2–#4`, `05 #5`
- Boot time 26.9 s vs documented 22.3 s — regression in firmware/kernel phase, not userspace. `11`
- Phosh binary locally patched (gesture threshold 0.3→0.15) → `dpkg -V` drift, protected only by apt hold. `08 #5`
- Night light/colord masked (deliberate memory saving). `08 #6`
- Repo has no LICENSE, governance scaffolding; no open issues despite known problems. `20 #7/#10`
- `APK Starter` 0.9.6 from local origin `apkstarter-origin` (not Flathub), GPG disabled for that local origin; `h264ify` blocked/absent as documented, uBlock 1.78.0 active. `13 #11`, `17`
- RAM: zram 2 GB lz4 active, THP never, KSM off, zswap off, no disk swap, earlyoom active with drop-in. `06`
- Power-saving knobs intentionally disabled (C1 only, USB autosuspend off, 19 devices forced on, i915 PSR/DC/FBC off, Wi-Fi powersave off, HDA power_save=0). `19 #8`

---

## Fixes verified active

These prior fixes were independently confirmed working during this audit (full
chronological register with evidence in report 16):

- **Ownership & admin:** uid/gid 1001 files chowned to root; `/etc/sudoers.d` fixed
  modes; passwordless sudo works; root partition grown to 28.6 GB.
- **CPU:** EIST unlock active on all 4 cores (IA32_MISC_ENABLE bit16=1, 1.333 GHz
  reached on all cores); schedutil governor; microcode 0x838 (latest for
  0x30678, early-loaded from 0x832); `casper-cpu-eist` + governor services active.
- **Kernel/boot:** dual kernel 6.12 default + 5.15.165 golden fallback; initrd
  storage stack + intel-lpss/pwm-lpss + early EIST; `wdat_wdt` unblacklisted and
  active (60 s, systemd-owned); `i915.fastboot` correctly absent; no current-boot
  oops/BUG/WARN; `mma8653` IIO + iio-sensor-proxy working; `r8723bs` firmware
  loads; prior `axp288_charger` race mitigated (delayed charger load).
- **Audio:** PulseAudio 17 active with PipeWire/WirePlumber masked for `lvy`;
  RT5640 UCM profile, routing correct, DAC1 at 0 dB; live Speaker `35,35` = +6 dB
  (+12 dB at hw 39); 800 Hz 3-stage LADSPA filter present; `casper-volume-guard`
  active (raises <55 % to 80 %, balances L/R, resets mic); ALSA mic 45 % balanced;
  SST firmware/quirks and `dsp_driver=2`; permissions/ACLs correct.
  *(Caveat: H-01 — the shared-volume design and guard enforcement are not working.)*
- **Display/touch:** Phosh/Phoc on DSI-1 with 90° rotation (`/etc/phosh/phoc.ini`),
  accelerometer auto-rotate, FTSC1000 touchscreen edge inset + secondary-node ignore,
  LPSS I2C active, `GSK_RENDERER=ngl` (hardware GL), i965 VA-API H.264 decode
  verified (60/60 frames, 0 errors), backlight 51/100, AC 900 s screen-off.
- **Wi-Fi/network:** r8723bs load + recovery timer, powersave off
  (`rtw_power_mgnt=0`, `rtw_ips_mode=0`), delayed NM start timer, BBR + fq, DNS
  and connectivity work, SSH absent, only loopback listener (OpenCode 127.0.0.1).
- **Memory:** zram 2 GB lz4 priority 100 active, zswap off, THP never, KSM off,
  no disk swap, earlyoom active with Phosh/Phoc/PipeWire avoid list and zram
  drop-in; 0 OOM kills this boot.
- **Storage:** eMMC healthy (`life_time 0x01`, `pre_eol 0x01`, 0 mmc/I/O errors),
  HS200, TRIM supported + weekly `fstrim.timer` active, root `noatime`, ext4 clean,
  inode use 13 %.
- **Systemd/desktop:** greetd → Phosh autologin works, squeekboard tr layouts,
  `tr_TR.UTF-8` + `LANGUAGE=tr:en`, Europe/Istanbul + NTP, OSK auto-toggle,
  portals, 0 failed system/user units, no cycles in `systemd-analyze verify`,
  journald writing, timesyncd synced, backup/fstrim/dpkg-db-backup timers active,
  n220-agent fast-exits in IDLE.
- **Power:** AXP288 wakeup disabling (fuel gauge/charger/extcon), delayed charger
  load, post-resume touchscreen/Wi-Fi recovery, UPower critical action, EIST.
- **Apps:** Firefox ESR default with telemetry/Pocket disabled, uBlock active
  (h264ify absent/blocked as documented), yt-dlp 2026.12.12 + Deno 2.9.9 config,
  CasperBrowse/CasperTube binaries valid, ApkStarter 0.9.7 binary with ATL
  `da8a03c7`, WhatsApp/YouTube ReVanced/microG installed, no broken system
  Execs, repos/worktrees clean.
- **Hygiene:** repo secret scan clean, no secrets in shell history/env, gh config
  0600, no world-writable regular files, standard setuid/capabilities, no failed
  logins.

---

## History summary (2026-12-16 → 2026-12-29)

- **60 problem–fix pairs** catalogued in
  [`domains/16-history-fixes-register.md`](domains/16-history-fixes-register.md) —
  33 verified active, 8 partially active, 4 regressed/broken, 2 unverified,
  13 obsolete.
- **Major eras:** Dec 16 ownership/sudo/root-grow/EIST/audio/storage/kernel-6.12
  bring-up → Dec 18–22 PulseAudio/basscut/volume-guard, Phosh switch, harness,
  hibernate/fastboot → Dec 23–24 6.12 verification, fastboot failures →
  Dec 25–27 Android/Waydroid softboot (retired Dec 27) → Dec 27–29 ATL/Flatpak
  APK Starter sprint and audio gain-staging fix (Dec 26).
- **Regressed/broken since fixed:** Fast Boot/hibernate (image absent since
  recapture invalidated), audio shared-volume claim, Plymouth spinner (regressed
  after supervisor removal Dec 27), golden initrd naming, health-gate threshold
  stale after Dec 26 tuning, ESP dirty flag returned, backup bloat returned.
- **Doc gaps:** changelog missing Dec 19–22 audio work, Dec 24 Fast Boot failure,
  Dec 27–29 ATL sprint; public repo docs/bundle at Dec 16 state.

---

## Priority action plan

1. **Immediate safety/correctness (hours):** fix H-01 audio volume sharing and
   re-measure; guard/fix H-02 hibernate resume and disable Fast Boot until valid;
   fix H-08 health-check threshold + initrd naming; rotate `SWITCH_TOKEN` (H-10).
2. **Data-loss prevention (this week):** shrink/relocate backup off-device with
   `-H` and encryption (H-06); install `dosfstools` and fsck ESP (M-07); raise
   journald retention + coredump/logrotate (H-07); apply pending sudo/WebKit
   security updates (M-06).
3. **Clean-ups (this week):** fix stuck `plymouthd` (M-02), shutdown zramswap OOM
   (M-03), OpenCode memory/remote pairing (H-04, M-04), prune Android workspace
   and stale favorites (M-12), sync bundle from live (M-16).
4. **Publish (after token rotation/scrub):** fix/replace failing installer CI and
   release instructions (H-09); add live-system docs and README caveat; add
   LICENSE; open the issues tracked from this register.
5. **Verify on hardware:** explicit suspend/resume test (M-08); retest
   `intel_idle.max_cstate > 1` on 6.12 (M-01); test candidate→verify→rollback
   flow after H-08 fixes.

---

## Tracked GitHub issues

Every deduplicated register item is tracked as an issue:

- **H-01** — Audio volume sharing — [#1](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/1)
- **H-02** — Fast Boot/hibernate + cross-kernel resume — [#2](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/2)
- **H-03** — No auth boundary — [#3](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/3)
- **H-04** — OpenCode remote pairing/policy/token — [#4](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/4)
- **H-05** — Kernel hardening off / no firewall — [#5](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/5)
- **H-06** — Backup bloat/local-only/credentials — [#6](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/6)
- **H-07** — Journal retention/coredumps/logrotate — [#7](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/7)
- **H-08** — Health gate/initrd naming/preflight — [#8](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/8)
- **H-09** — Repo/CI/docs divergence — [#9](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/9)
- **H-10** — Plaintext SWITCH_TOKEN — [#10](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/10)
- **M-01** — Turbo disabled / cstate / thermal — [#11](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/11)
- **M-02** — Stuck plymouthd — [#12](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/12)
- **M-03** — Shutdown swapoff OOM / zram cap — [#13](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/13)
- **M-05** — mma8653 out-of-tree module — [#14](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/14)
- **M-06** — Pending security updates / holds — [#15](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/15)
- **M-07** — ESP dirty / dosfstools / fsck policy — [#16](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/16)
- **M-08** — s2idle resume unverified / Phoc EBUSY — [#17](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/17)
- **M-09** — Battery health / charge limit / polling — [#18](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/18)
- **M-11** — Turkish input / stale GNOME leftovers — [#19](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/19)
- **M-12** — ATL leftovers / bloat / sensitive logs — [#20](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/20)
- **M-13** — Firewall / sysctls / Wi-Fi profiles / BT — [#21](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/21)
- **M-14** — OV2680 camera unbound — [#22](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/22)
- **M-15** — License / stale docs / placeholder password — [#23](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/23)
- **M-16** — Bundle stale / stale casper scripts — [#24](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/24)
- **L-01** — Cleanup sweep & low-severity hygiene — [#25](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/25)

---

## Domain reports

All 20 subagent reports, verbatim except for redaction of personal identifiers,
are in [`domains/`](domains/):

01. [Hardware & device inventory + firmware](domains/01-hardware-device-inventory.md)
02. [Storage, filesystems, partitions, eMMC health & backups](domains/02-storage-filesystems.md)
03. [Boot chain, GRUB, kernels, initramfs, boot harness](domains/03-boot-chain-grub-kernel.md)
04. [Kernel, drivers, modules, firmware & dmesg](domains/04-kernel-drivers-modules.md)
05. [CPU performance, frequency scaling, power & thermal](domains/05-cpu-performance-power.md)
06. [Memory, swap, zram, OOM, cgroups](domains/06-memory-swap-oom.md)
07. [Audio stack (PulseAudio, RT5640, UCM, LADSPA basscut, guard)](domains/07-audio-stack.md)
08. [Display, graphics, backlight, touchscreen, rotation, video decode](domains/08-display-graphics-touch.md)
09. [Networking (Wi-Fi, Bluetooth, NetworkManager, DNS, firewall, ports)](domains/09-networking-wifi-bt-ports.md)
10. [Security, users, permissions, sudoers, secrets, hardening](domains/10-security-hardening-users-secrets.md)
11. [Systemd services, units, timers, boot lifecycle](domains/11-services-systemd.md)
12. [Desktop session, display manager, locale, input](domains/12-desktop-session-locale-input.md)
13. [Packages, APT, repositories, updates](domains/13-packages-apt-updates.md)
14. [Custom CasperOS scripts, units, harness configs](domains/14-custom-casperos-scripts.md)
15. [Logs, errors, crashes, coredumps, pstore, forensics](domains/15-logs-errors-crashes.md)
16. [History of fixes, timeline, register](domains/16-history-fixes-register.md)
17. [Applications, dev tooling, home disk usage, dev projects](domains/17-applications-devtooling.md)
18. [Android / ATL / APK Starter / Android softboot](domains/18-android-atl-softboot.md)
19. [Power management, battery, suspend/hibernate, lid, USB](domains/19-power-battery-suspend-usb.md)
20. [Repository / GitHub publication gap analysis](domains/20-repo-github-gap-analysis.md)

## Methodology & caveats

- 20 subagents ran read-only against the live machine in two waves (10 + 10) on
  2026-12-29; findings were merged and deduplicated by the coordinating agent.
- Live state changes between boots; every finding carries a timestamped command or
  log citation in its domain report. Audit-time load (20 subagents + OpenCode)
  contributed to observed memory/swap pressure and is noted as such in reports 06
  and 17.
- Not exercised by design (read-only): real suspend/resume, hibernate capture,
  reboot into candidate kernel, rollback path, package upgrades, network changes.
- Inherently intentional trade-offs (no auth boundary, kernel mitigations off,
  passwordless sudo, no disk encryption) are recorded as High/Medium **with the
  documented status**, not as new regressions.
