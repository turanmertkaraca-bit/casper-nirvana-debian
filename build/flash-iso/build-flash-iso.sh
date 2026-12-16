#!/usr/bin/env bash
# CasperOS auto-flash ISO builder.
#
#   build-flash-iso.sh env <root>                       build the flash env
#                                                     (chroot + initramfs)
#   build-flash-iso.sh iso <root> <out.iso> [payload]  assemble a bootable
#                                                     flash ISO (optionally
#                                                     embedding the image)
#   build-flash-iso.sh kit <root> <out.zip>            build the ESP kit
#
# The ISO boots on 32-bit UEFI (Bay Trail) with full UEFI GOP video (never
# blind mode!) and, from within the initramfs, finds casper-n220.img.xz —
# either loose on the USB stick, inside casper-flash.iso on a Ventoy USB
# stick (loop-mounted), or on /dev/sr0 — flashes the internal eMMC, and
# reboots. Zero typing, zero keyboard, zero live session.
set -euo pipefail
SRC="$(cd "$(dirname "$0")/../.." && pwd)"
CMD="${1:-}"

[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
for t in mmdebstrap grub-mkrescue xorriso; do
    command -v "$t" >/dev/null || { echo "missing tool: $t" >&2; exit 1; }
done

info() { echo -e "\033[1;36m→\033[0m $*"; }
ok()   { echo -e "\033[1;32m✓\033[0m $*"; }

# ── env: bootstrap the flash environment ───────────────────────────────────
do_env() {
    local ROOT="${2:?usage: env <root>}"
    [ -e /usr/share/debootstrap/scripts/trixie ] || ln -sf sid /usr/share/debootstrap/scripts/trixie

    rm -rf "$ROOT"
    mkdir -p "$ROOT"
    info "bootstrapping minimal trixie root"
    mmdebstrap --variant=minbase --arch=amd64 \
        --components="main,contrib,non-free,non-free-firmware" \
        --include="ca-certificates,debian-archive-keyring,locales,linux-image-amd64,initramfs-tools,busybox,kmod,xz-utils" \
        --keyring=/usr/share/keyrings/debian-archive-keyring.gpg \
        --aptopt='APT::Install-Recommends "false";' \
        --aptopt='APT::Install-Suggests "false";' \
        trixie "$ROOT" "http://deb.debian.org/debian"
    ok "bootstrap done"

    info "configuring the custom initramfs"
    mount -t proc proc "$ROOT/proc"
    mount -t sysfs sysfs "$ROOT/sys"
    mount --bind /dev "$ROOT/dev"
    mount --bind /dev/pts "$ROOT/dev/pts"

    cat > "$ROOT/etc/initramfs-tools/modules" <<'MODS'
xhci_hcd
xhci_pci
ehci_hcd
ehci_pci
uhci_hcd
usb_storage
uas
ahci
ata_piix
sd_mod
sr_mod
mmc_block
mmc_core
sdhci
sdhci_acpi
sdhci-pci
cqhci
dw_dmac
iosf_mbi
exfat
vfat
fat
ntfs3
nls_cp437
nls_ascii
nls_utf8
ext4
isofs
loop
dm_mod
MODS

    cp "$SRC/build/flash-iso/hook-casper-flash" "$ROOT/etc/initramfs-tools/hooks/casper-flash"
    chmod 755 "$ROOT/etc/initramfs-tools/hooks/casper-flash"

    info "building initramfs (custom /init)"
    chroot "$ROOT" env DEBIAN_FRONTEND=noninteractive \
        /bin/sh -c 'V=$(ls /boot/vmlinuz-* | head -1); V=${V#/boot/vmlinuz-}; update-initramfs -c -k "$V"'

    umount -R "$ROOT" 2>/dev/null || true
    umount -l "$ROOT" 2>/dev/null || true
    [ -e "$ROOT/boot/initrd.img" ] || true
    ok "flash environment ready in $ROOT"
}

# ── iso: assemble a bootable flash ISO from an env root ────────────────────
do_iso() {
    local ROOT="${2:?usage: iso <root> <out.iso> [payload]}"
    local OUT="${3:?usage: iso <root> <out.iso> [payload]}"
    local PAYLOAD="${4:-}"

    local VMLINUZ INITRD
    VMLINUZ=$(ls "$ROOT"/boot/vmlinuz-* | head -1)
    INITRD=$(ls "$ROOT"/boot/initrd.img-* | head -1)
    [ -n "$VMLINUZ" ] && [ -n "$INITRD" ] || { echo "kernel/initrd missing in $ROOT" >&2; exit 1; }

    local ISODIR=/tmp/flash-iso-tree
    rm -rf "$ISODIR"
    mkdir -p "$ISODIR/boot/grub"
    cp "$VMLINUZ" "$ISODIR/boot/vmlinuz"
    cp "$INITRD" "$ISODIR/boot/initrd.img"
    # Load UEFI GOP video modules + keep gfxpayload + nomodeset so Bay Trail
    # tablets NEVER boot in blind mode or lose PWM backlight during flashing.
    # console=tty0 is LAST so /dev/console displays live progress on screen.
    cat > "$ISODIR/boot/grub/grub.cfg" <<'GRUB'
insmod all_video
insmod efi_gop
insmod efi_uga
insmod font
if loadfont /boot/grub/fonts/unicode.pf2 ; then
    insmod gfxterm
    set gfxmode=auto
    terminal_output gfxterm
fi
set gfxpayload=keep
set timeout=3
set default=0
menuentry "CasperOS Auto-Flash (Ventoy / USB)" {
    linux /boot/vmlinuz root=/dev/ram0 rw nomodeset console=ttyS0,115200 console=tty0
    initrd /boot/initrd.img
}
GRUB
    if [ -n "$PAYLOAD" ]; then
        info "embedding payload: $PAYLOAD"
        local PNAME
        case "$PAYLOAD" in
            *.xz) PNAME="casper-n220.img.xz" ;;
            *)    PNAME="casper-n220.img" ;;
        esac
        ln -f "$PAYLOAD" "$ISODIR/$PNAME"
        ok "embedded $PNAME ($(stat -c %s "$ISODIR/$PNAME") bytes)"
    fi

    info "building hybrid ISO (BIOS + UEFI x64 + UEFI IA32)"
    grub-mkrescue -o "$OUT" "$ISODIR" -- -volid CASPER_FLASH -joliet on
    rm -rf "$ISODIR"
    ok "ISO: $OUT ($(stat -c %s "$OUT") bytes)"
}

# ── kit: ESP kit (grub-ia32 with embedded config) ──────────────────────────
do_kit() {
    local ROOT="${2:?usage: kit <root> <out.zip>}"
    local OUT="${3:?usage: kit <root> <out.zip>}"
    local VMLINUZ INITRD
    VMLINUZ=$(ls "$ROOT"/boot/vmlinuz-* | head -1)
    INITRD=$(ls "$ROOT"/boot/initrd.img-* | head -1)
    local KITDIR=/tmp/esp-kit
    rm -rf "$KITDIR"; mkdir -p "$KITDIR"
    cat > /tmp/esp-kit-grub.cfg <<'GRUB'
insmod all_video
insmod efi_gop
set gfxmode=auto
set gfxpayload=keep
set timeout=0
set default=0
search --no-floppy --set=root --file /flash/vmlinuz
insmod exfat
insmod fat
insmod part_gpt
linux /flash/vmlinuz root=/dev/ram0 rw nomodeset console=ttyS0,115200 console=tty0
initrd /flash/initrd.img
GRUB
    grub-mkimage -O i386-efi -p /boot/grub -c /tmp/esp-kit-grub.cfg \
        -o "$KITDIR/BOOTIA32.EFI" \
        all_video efi_gop ext2 exfat fat part_gpt part_msdos iso9660 search search_fs_file linux normal
    cp "$VMLINUZ" "$KITDIR/vmlinuz"
    cp "$INITRD" "$KITDIR/initrd.img"
    cat > "$KITDIR/README.txt" <<'EOF'
CasperOS ESP flash kit — for tablets whose firmware cannot boot Ventoy.

1. On the USB stick's ESP partition (FAT32), replace /EFI/BOOT/BOOTIA32.EFI
   with the BOOTIA32.EFI from this kit. (Keep the other Ventoy files.)
2. Copy vmlinuz + initrd.img to the main (data) partition in a folder
   named "flash"  ->  /flash/vmlinuz  /flash/initrd.img
3. Put casper-n220.img.xz (or casper-flash.iso) on the data partition.
4. Boot the tablet. It flashes the internal eMMC automatically.
EOF
    ( cd "$KITDIR" && zip -qr "$OUT" BOOTIA32.EFI vmlinuz initrd.img README.txt )
    rm -rf "$KITDIR"
    ok "ESP kit: $OUT"
}

case "$CMD" in
    env) do_env "$@" ;;
    iso) do_iso "$@" ;;
    kit) do_kit "$@" ;;
    *) echo "usage: $0 {env|iso|kit} ..." >&2; exit 1 ;;
esac
