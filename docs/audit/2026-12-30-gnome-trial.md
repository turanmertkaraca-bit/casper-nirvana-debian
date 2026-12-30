# GNOME 48 trial with Phosh fallback — 2026-12-30

> **Follow-up (same day, 14:30):** Phosh was subsequently removed at the
> owner’s request; greetd now starts GNOME directly and the Phosh fallback
> described below no longer exists. See
> [Phosh removal notes](2026-12-30-phosh-removed.md). Sections below are kept
> as the historical trial record.

After the cleanup, the owner asked to return to GNOME (touch-friendly and
clean) while keeping it light. This sets up **GNOME 48 on Wayland as the
default session**, launched directly by greetd (no GDM), with **Phosh as the
automatic fallback / alternate session** and **the always-on OpenCode service
changed to on-demand** to free RAM.

## What was installed

`gnome-shell 48.7-0+deb13u2`, `gnome-session 48.0-1+deb13u1`,
`gnome-control-center 1:48.4-1~deb13u1`, `xdg-desktop-portal-gnome 48.0-2`,
`ibus 1.5.32-2` + `ibus-gtk3` / `ibus-gtk4` and dependencies
(52 packages total, `--no-install-recommends`). **GDM is not installed.**
Phosh/phoc/squeekboard remain installed. Pre-change dpkg list and original
scripts/configs: `/var/backups/casper-gnome-20261230/`.

## Session wiring

| Piece | Change |
|-------|--------|
| `/etc/greetd/config.toml` | `[initial_session] command = "/usr/local/bin/casper-start-session"` (was `casper-start-phosh`) |
| greetd drop-in | PAM/logind env now `XDG_SESSION_DESKTOP=gnome XDG_CURRENT_DESKTOP=GNOME DESKTOP_SESSION=gnome`; daemon-reload done |
| `/usr/local/bin/casper-start-gnome` | Exports GNOME/Wayland env, updates user-manager + D-Bus activation env, waits for DRM, quits initrd Plymouth via `sudo -n plymouth quit --retain-splash`, sets animations=true and text-scaling-factor=1.25, runs `gnome-session --disable-acceleration-check --session=gnome` |
| `/usr/local/bin/casper-start-session` | greetd entry point: reads `/etc/casper-session` (default `gnome`); runs GNOME; if GNOME exits within 15 s twice, falls back to Phosh; normal GNOME logout lands in Phosh. Logs to `/tmp/casper-session.log` |
| `/usr/local/bin/casper-session-select` | `casper-session-select gnome\|phosh` writes `/etc/casper-session` (applies next reboot/logout) |
| `/etc/casper-session` | `gnome` |
| `/usr/local/bin/casper-start-phosh` | Restores Phosh portal/user-manager identity on start, sets `enable-animations=false`; Phosh splash/CPU fixes kept |
| `/usr/local/bin/casper-ui-scale-autotoggle` | Exits untouched when `gnome-shell` owns the session; Phosh 0.9/1.15 scaling unchanged |
| `~/.config/monitors.xml` | DSI-1 800x1280 rotation right, scale 1 — native 1280x800 (Mutter rejects 1.5 here: "Scaled logical monitor size is fractional"; 1.25 would double-render for fractional scaling on Gen7). Readability on the 8" panel via text-scaling-factor=1.25 set at GNOME start. |
| Favorites | `org.gnome.Settings.desktop` added to `org.gnome.shell favorite-apps` (works in both shells) |
| `opencode-service` | Removed from `/etc/systemd/user/default.target.wants` (symlink moved to `/var/backups/casper-gnome-20261230/`); stays active in the current session, starts on demand after next boot |

### OpenCode autostart (restored at owner request)

The always-on service was initially disabled for the trial (it sat at its
512 MiB `MemoryHigh` cap and pushed ~0.5 GiB into swap on the 2 GB tablet).
The owner then asked for OpenCode to start every boot again, so the enable
symlink was restored to `/etc/systemd/user/default.target.wants/` before
rebooting; `Linger=yes` for `lvy` lets the user service start at boot.

```bash
systemctl --user status opencode-service.service   # check
systemctl --user disable opencode-service.service  # only if ever wanted off
```

## Boot verification — 2026-12-30 14:03 (live)

- greetd → `casper-start-session` → **GNOME 48.7 on Wayland** came up
  directly (`Desktop=gnome`, `Type=wayland`, `Service=greetd`); no fallback
  needed, `/tmp/casper-session.log` shows `greetd session request: 'gnome'`.
- Running: `gnome-shell` (~203 MB RSS), `gnome-session`, `ibus-daemon`,
  gsd-keyboard/power/media-keys/sound/rfkill/etc., `gjs` notification and
  screensaver helpers. `plymouthd` is not running.
- `opencode-service`: **enabled + active** since 14:03:55 (started after
  wlan0 was up), status OK (46 tasks, ~419 MB memory current).
- `enable-animations=true`, `text-scaling-factor=1.25`, `tr` input source,
  favorites with Settings — all applied by the GNOME start script.
- 0 failed system/user units; no kernel errors this boot; 0 failed login;
  memory at idle ~899 MB used / **~1012 MB available**; root 14 G free.
- Boot timing: firmware 7.6 s + loader 1.2 s + kernel 10.8 s + userspace
  7.5 s = **27.0 s**; graphical target 5.3 s into userspace.
- Expected non-fatal noise: keyring transient scope warnings at autologin,
  bluetooth soft-blocked, gsd-media-keys hibernate/playback-repeat keybinding
  warnings (hibernate removed; no repeat key), and no Xwayland at idle
  (starts on demand).

## Touch / keyboard / RAM notes

- On-screen keyboard: `ibus` is installed and GNOME’s IBus user unit is
  enabled; the existing udev helper `casper-osk-autotoggle` already toggles
  `org.gnome.desktop.a11y.applications screen-keyboard-enabled` (true on
  tablet-only, false with USB keyboard/pointer), the same key GNOME uses.
- Rotation: accelerometer + iio-sensor-proxy already works; `monitors.xml`
  starts the panel landscape-right (same mode as before).
- Portals: `XDG_CURRENT_DESKTOP` is switched per session for both the user
  manager and D-Bus activation, so GNOME uses `xdg-desktop-portal-gnome` and
  Phosh falls back to `phosh-portals.conf` correctly.
- Background services: `localsearch-3`/tracker are masked/absent, colord and
  unused GSD units remain masked, earlyoom already avoids `gnome-shell|mutter`,
  and the 2 GB zram setup is untouched. `casper-power-idle-timeout` and the
  volume guard keep working in both sessions.

## Verification before reboot

- `greetd` TOML parses; initial_session correct; drop-in env correct;
  `/etc/casper-session=gnome`; all patched scripts pass `bash -n` / `sh -n`.
- Headless GNOME Shell 48.7 smoke test run twice: starts and stays alive,
  ~93–128 MB RSS headless, `monitors.xml` accepted after switching to
  scale 1; only expected warnings (colord masked, evolution/calendar
  absent, headless polkit/portal noise).
- 0 failed system/user units; `apt-get clean` done; disk 14 G free;
  opencode-service `enabled=disabled`, `active=active` (current session).

## Rollback

- Prefer Phosh next boot: `casper-session-select phosh` (no package changes).
- Full revert: restore `/etc/greetd/config.toml`, greetd drop-in, and
  `casper-start-phosh` / `casper-ui-scale-autotoggle` from
  `/var/backups/casper-gnome-20261230/`, restore `opencode-service` symlink,
  then `sudo apt-get purge gnome-shell gnome-session gnome-control-center
  xdg-desktop-portal-gnome ibus ibus-gtk3 ibus-gtk4 && sudo apt-get
  autoremove --purge`.

Next cold boot is the live test: GNOME starts via greetd; if it exits twice
within 15 s, Phosh is started automatically instead.
