# CasperOS documentation

Start with the repository [README](../README.md) for the project overview and
current live-system summary.

| Document | What it covers |
|----------|----------------|
| [LIVE-SYSTEM.md](LIVE-SYSTEM.md) | Verified live configuration of the tablet (2026-12-30): hardware, boot chain, GNOME 48 session, audio, networking, storage/backup, units, apps, known defects |
| [audit/2026-12-29/README.md](audit/2026-12-29/README.md) | Full read-only audit: 20 domain reports, 218 findings, deduplicated problem register, tracked GitHub issues |
| [audit/2026-12-30-cleanup.md](audit/2026-12-30-cleanup.md) | Cleanup addendum: hibernate/Fast Boot removed, Plymouth fix, security updates, backup/disk cleanup, token redaction |
| [audit/2026-12-30-gnome-trial.md](audit/2026-12-30-gnome-trial.md) | GNOME 48 trial setup and cold-boot verification; OpenCode autostart restored |
| [audit/2026-12-30-phosh-removed.md](audit/2026-12-30-phosh-removed.md) | Phosh stack removal (packages, scripts, services, configs); GNOME-only |
| [legacy/](legacy/) | **Historical** Debian 12 / initial-image references (kept for background; not current) |

GitHub issues track the remaining open problems:
<https://github.com/turanmertkaraca-bit/casper-nirvana-debian/issues>
