# CasperOS demo release notes.
#
# Kept as a standalone file rather than an inline heredoc inside the workflow:
# an indented run: | block containing a flush-left markdown body is easy to get
# wrong, and getting it wrong makes the whole workflow unparseable (GitHub then
# reports "Workflow does not have 'workflow_dispatch' trigger", which reads
# like a permissions problem and is really a YAML one).

## What this is

A dd-able Debian 13 (trixie) disk image for the **Casper Nirvana N220 / N240**
(Intel Atom Z3735F Bay Trail, 2 GB RAM, 32-bit IA32 UEFI only), with **GNOME**
on Wayland as the desktop.

Everything is baked in at build time; nothing runs after first boot. The root
partition grows to fill the eMMC on first boot.

The image in this release was produced by CI and passed the automated KVM boot
test: both kernels (Debian 6.12 default, Ubuntu 5.15.165 fallback) boot under
32-bit OVMF, and GNOME, GDM, panel rotation and the on-screen keyboard are
present and wired up.

## Try it without hardware

```
xz -dc casper-n220.img.xz > casper-n220.img
qemu-system-x86_64 -enable-kvm -m 2048 -smp 2 \
  -drive file=casper-n220.img,format=raw -display sdl
```

Secure Boot must be **OFF**. On real Bay Trail hardware the firmware only
understands IA32 EFI, which is why this image carries its own
`EFI/BOOT/BOOTIA32.EFI` — the file stock Debian does not ship.

## Flashing to the tablet

```
xz -dc casper-n220.img.xz | sudo dd of=/dev/mmcblk0 bs=4M status=progress conv=fsync
```

**This destroys the target device.** The partition table is replaced.

## Deliberate, disclosed trade-offs — please do not report these as bugs

- **Memory-integrity and hardening are OFF.** The kernel cmdline carries
  `mitigations=off init_on_alloc=0 init_on_free=0 page_poison=0
  randomize_kstack_offset=0 apparmor=0`, and AppArmor is masked.
  `mitigations=off` alone is worth ~20-40% on syscalls for Silvermont.
  This is correct for a personal media tablet and **wrong for running
  untrusted code** — there is no memory-corruption barrier left.
- **User `lvy` has no password** and passwordless `sudo`. The lock screen is a
  swipe, not security. Anyone holding the tablet can use it.
- **Secure Boot must be OFF** (mainline kernels are unsigned).

## What is NOT verified

Nothing here has been tested on the actual tablet. The KVM test proves the
kernels boot and the desktop is installed; it cannot exercise real hardware.
Still open: **audio** (RT5640/SST), **touchscreen**, **Wi-Fi** (RTL8723BS),
**suspend/resume**, and the **i915 GPU/VA-API** path.

This is a demo, not a release. `v1.0` remains the only published artifact that
was ever verified end to end.
