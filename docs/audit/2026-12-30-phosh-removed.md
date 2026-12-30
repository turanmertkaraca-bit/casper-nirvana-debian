# Phosh removed — GNOME-only (2026-12-30 14:30)

After the successful GNOME boot, the owner asked to remove Phosh. GNOME 48
was already the verified default session; the entire Phosh stack, its
session scripts/services/config, and locks were removed. The running GNOME
session was not interrupted and needed no reboot.

## Packages purged

- Phosh stack: `phosh`, `phosh-common`, `phoc`, `squeekboard`,
  `phosh-mobile-settings`, `phosh-mobile-tweaks`, `xdg-desktop-portal-phosh`
  (holds on `phosh`, `phosh-common`, `phoc` removed).
- `apt-get autoremove --purge`: `fonts-lato`, `gnome-themes-extra-data`,
  `libcallaudio-0-1`, `libliftoff0`, `libseat1`, `libwlroots-0.18`, and
  `libxcb-{composite,errors,ewmh2,icccm4,render-util0,xinput}0`.
- Phosh feedback/mobile helpers (nothing else depended on them): `feedbackd`,
  `feedbackd-common`, `libfeedback-0.0-0`, `libgmobile0`, `libgmobile-common`.
- Remaining holds are only GRUB (×4) and the 5.15 fallback kernel (×2).
- Leftovers archived: `/etc/phosh/phoc.ini`, `~/.local/state/phoc`.
- Full pre-change backup: `/var/backups/casper-remove-phosh-20261230/`
  (scripts, units, dconf, portals config, `dpkg-before.txt`).

## Session / system cleanup

| Item | Change |
|------|--------|
| `/etc/greetd/config.toml` | `[initial_session] command = "/usr/local/bin/casper-start-gnome"` directly (no wrapper/fallback); `default_session` still agreety |
| Removed scripts | `casper-start-phosh`, `casper-start-session`, `casper-session-select`, `casper-ui-scale-autotoggle`, `casper-enter-unlock`, `/etc/casper-session`, `/usr/local/lib/casper-splash-handoff.so`, `/usr/src/{casper-splash-handoff,casper-phoc,casper-enter-unlock}` |
| Removed configs | `/etc/xdg-desktop-portal/phosh-portals.conf`, `/etc/dconf/db/local.d/20-casper-phosh`, `casper-enter-unlock.service`, `casper-ui-scale-autotoggle.service` (+ wants symlink) |
| `casper-power-idle-timeout.service` | dropped non-existent `mobi.phosh.Shell.service` from `After=`; user daemon-reload + restart |
| `casper-backup` | source list no longer mirrors the removed enter-unlock / phoc / splash-handoff sources |
| `00-casper-desktop` dconf | GNOME-only defaults: text-scaling 1.15→**1.25**, animations false→**true**, favorites add Settings, Phoc comments replaced; `dconf update` run |
| `casper-start-gnome` | comments cleaned; still sets GNOME env, quits Plymouth, animations, text scaling 1.25 |

Kept because GNOME uses them: `casper-osk-autotoggle` + udev rule (toggles the
shared `screen-keyboard-enabled` key for GNOME's IBus on-screen keyboard on
dock/undock), `casper-power-idle-timeout`, `casper-volume-guard`,
`casper-wait-drm`, `casper-backup`, Plymouth casper-spinner theme, IBus,
GNOME Control Center/session/Shell.

## Verification (live, GNOME session kept running)

- `/usr/share/wayland-sessions` now has only GNOME entries and
  `/usr/share/gnome-session/sessions` only `gnome.session`/`gnome-dummy.session`.
- 0 failed system/user units; `dpkg --audit` clean; a follow-up
  `apt-get autoremove --purge` finds 0 packages.
- No `phosh`/`phoc`/`squeekboard`/`feedbackd` packages or processes remain
  (only earlyoom's harmless `--avoid` string still mentions the names).
- GNOME Shell, gnome-session, IBus and `opencode-service` kept running;
  `casper-power-idle-timeout` and `casper-volume-guard` active.
- Next boot: greetd → `casper-start-gnome` (GNOME 48 Wayland). Phosh fallback
  is gone by design.

Rollback (not planned): restore the packages via apt and the archived files
under `/var/backups/casper-remove-phosh-20261230/`.
