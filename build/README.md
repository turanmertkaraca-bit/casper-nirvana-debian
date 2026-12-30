# Image build pipeline — historical / not release-ready

**Warning (2026-12-30):** these scripts and configs predate the live changes
on the tablet (GNOME 48 via greetd, Phosh removal, PulseAudio + LADSPA basscut,
`swappiness=60`, hibernate removal, audio/volume guard, updated journald cap,
etc.). Building from this directory produces the older image described by the
configs here (GDM/GNOME, PipeWire, `swappiness=180`), not the current live
system documented in [../docs/LIVE-SYSTEM.md](../docs/LIVE-SYSTEM.md).

- The last 10 GitHub Actions runs failed in the installer job
  (`casperos: fixup exited 1`, 1500 s timeout); the latest release does not
  contain the installer ISO that older docs referenced. Tracked in
  [issue #9](https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues/9)
  and audit report [20](../docs/audit/2026-12-29/domains/20-repo-github-gap-analysis.md).
- Local image build/smoke test commands (from the pre-audit README):

  ```bash
  sudo ./build/build-image.sh --img /tmp/casper-n220.img --size 6G
  sudo ./build/test/smoke-test.sh --img /tmp/casper-n220.img --out /tmp/casper-test
  ```

- `preseed/casperos-fixup.sh` applies the older CasperOS configuration to a
  stock Debian 13 install; it needs network and does not include the
  2026-12-29/30 live fixes.
- Legacy docs live in [../docs/legacy/](../docs/legacy/).

The authoritative, verified description of the current system is
[../docs/LIVE-SYSTEM.md](../docs/LIVE-SYSTEM.md).
