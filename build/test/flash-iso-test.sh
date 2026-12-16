#!/usr/bin/env bash
# End-to-end test of the CasperOS self-contained flash ISO under QEMU with
# 32-bit IA32 OVMF firmware (the tablet's exact boot path):
#   Test 1 (CD-ROM):  -cdrom test.iso -> flashes /dev/mmcblk0, verifies SHA-256
#   Test 2 (Ventoy!): payload-free loader ISO + USB xHCI drive containing
#                     /casper-flash.iso -> initramfs mounts USB, loop-mounts
#                     casper-flash.iso, flashes /dev/mmcblk0, verifies SHA-256!
#
# Usage: sudo ./flash-iso-test.sh <flash-root> <outdir>
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="${1:?usage: flash-iso-test.sh <flash-root> <outdir>}"
OUT="${2:-/tmp/flash-test}"

command -v qemu-system-x86_64 >/dev/null || { echo "qemu missing" >&2; exit 1; }
command -v grub-mkrescue >/dev/null || { echo "grub-mkrescue missing" >&2; exit 1; }
rm -rf "$OUT" && mkdir -p "$OUT"

# ── 32-bit OVMF firmware ───────────────────────────────────────────────────
FCODE=""; FVARS=""
# Prefer non-SecureBoot IA32 OVMF (unsigned kernels fail under secboot without SMM)
for f in \
    /usr/share/OVMF/OVMF_CODE.ia32.fd \
    /usr/share/OVMF/OVMF32_CODE_4M.fd \
    /usr/share/ovmf/OVMF_CODE_4M.ia32.fd; do
    if [ -f "$f" ]; then FCODE="$f"; break; fi
done
for f in \
    /usr/share/OVMF/OVMF_VARS.ia32.fd \
    /usr/share/OVMF/OVMF32_VARS_4M.fd \
    /usr/share/ovmf/OVMF_VARS_4M.ia32.fd; do
    if [ -f "$f" ]; then FVARS="$f"; break; fi
done
if [ -z "$FCODE" ]; then
    curl -fsSL -o /tmp/trixie-Packages.xz https://deb.debian.org/debian/dists/trixie/main/binary-all/Packages.xz
    PKG_URL=$(xz -dc /tmp/trixie-Packages.xz \
        | awk '/^Package: ovmf-ia32$/{f=1; next} f && /^Filename:/{print "https://deb.debian.org/debian/"$2; f=0}')
    rm -f /tmp/trixie-Packages.xz
    [ -n "$PKG_URL" ] || { echo "FATAL: could not locate ovmf-ia32 package" >&2; exit 1; }
    curl -fsSL -o /tmp/ovmf-ia32.deb "$PKG_URL"
    rm -rf /tmp/ovmf-i32x && mkdir -p /tmp/ovmf-i32x
    dpkg-deb -x /tmp/ovmf-ia32.deb /tmp/ovmf-i32x
    FCODE=$(find /tmp/ovmf-i32x -name 'OVMF*_CODE*.fd' ! -name '*secboot*' | head -1)
    FVARS=$(find /tmp/ovmf-i32x -name 'OVMF*_VARS*.fd' ! -name '*secboot*' | head -1)
fi
[ -n "$FCODE" ] || { echo "FATAL: no IA32 OVMF firmware" >&2; exit 1; }
[ -n "$FVARS" ] || FVARS="$FCODE"
cp -f "$FVARS" "$OUT/vars.fd" 2>/dev/null || cp -f "$FCODE" "$OUT/vars.fd"
echo "firmware: $FCODE"

# ── build test ISO (embedded 32MB compressed image) + Ventoy loader ISO ────
VMLINUZ=$(ls "$ROOT"/boot/vmlinuz-* | head -1)
INITRD=$(ls "$ROOT"/boot/initrd.img-* | head -1)
[ -n "$VMLINUZ" ] && [ -n "$INITRD" ] || { echo "no kernel/initrd in $ROOT" >&2; exit 1; }

make_iso_tree() {
    local dir="$1"
    rm -rf "$dir" && mkdir -p "$dir/boot/grub"
    cp "$VMLINUZ" "$dir/boot/vmlinuz"
    cp "$INITRD" "$dir/boot/initrd.img"
    cat > "$dir/boot/grub/grub.cfg" <<'GRUB'
insmod all_video
insmod efi_gop
insmod efi_uga
set gfxmode=auto
set gfxpayload=keep
set timeout=1
set default=0
menuentry "CasperOS Auto-Flash" {
    linux /boot/vmlinuz root=/dev/ram0 rw nomodeset console=ttyS0,115200 console=tty0
    initrd /boot/initrd.img
}
GRUB
}

dd if=/dev/urandom of="$OUT/dummy.img" bs=1M count=32 status=none
sha256sum "$OUT/dummy.img" | cut -d' ' -f1 > "$OUT/expected.sha"
xz -1 -c "$OUT/dummy.img" > "$OUT/dummy.img.xz"
rm -f "$OUT/dummy.img"

# 1. Self-contained test.iso (embeds casper-n220.img.xz)
make_iso_tree "$OUT/isotree"
ln "$OUT/dummy.img.xz" "$OUT/isotree/casper-n220.img.xz"
grub-mkrescue -o "$OUT/test.iso" "$OUT/isotree" -- -volid CASPER_FLASH -joliet on >/dev/null 2>&1
echo "test ISO: $OUT/test.iso ($(stat -c %s "$OUT/test.iso") bytes)"

# 2. Payload-free loader ISO (simulates Ventoy booting kernel/initrd without exposing /dev/sr0 payload)
make_iso_tree "$OUT/loader-tree"
grub-mkrescue -o "$OUT/ventoy-loader.iso" "$OUT/loader-tree" -- -volid VENTOY_BOOT -joliet on >/dev/null 2>&1

# 3. Simulated Ventoy USB stick (MBR partition 1 containing /casper-flash.iso)
truncate -s 160M "$OUT/ventoy-usb.img"
printf 'label: dos\n2048,,83\n' | sfdisk "$OUT/ventoy-usb.img" >/dev/null
VLOOP=$(losetup -f --show -P "$OUT/ventoy-usb.img")
mkfs.ext4 -q "${VLOOP}p1"
mkdir -p "$OUT/ventoy-mnt"
mount "${VLOOP}p1" "$OUT/ventoy-mnt"
cp "$OUT/test.iso" "$OUT/ventoy-mnt/casper-flash.iso"
umount "$OUT/ventoy-mnt"
losetup -d "$VLOOP"
echo "simulated Ventoy USB: $OUT/ventoy-usb.img (contains /casper-flash.iso)"

pass=0; fail=0
chk() { if [ "$1" = "1" ]; then pass=$((pass+1)); echo "  PASS: $2"; else fail=$((fail+1)); echo "  FAIL: $2"; fi; }

# ── Test 1: Direct CD-ROM boot (/dev/sr0) ──────────────────────────────────
echo "=== Test 1: direct CD-ROM boot ==="
truncate -s 2G "$OUT/target.disk"
cp -f "$FVARS" "$OUT/vars1.fd" 2>/dev/null || cp -f "$FCODE" "$OUT/vars1.fd"
qemu-system-x86_64 \
    -enable-kvm -machine q35 -m 1024 -cpu qemu64 \
    -cdrom "$OUT/test.iso" \
    -device sdhci-pci \
    -drive if=none,id=sd,file="$OUT/target.disk",format=raw \
    -device sd-card,drive=sd \
    -drive if=pflash,format=raw,readonly=on,file="$FCODE" \
    -drive if=pflash,format=raw,file="$OUT/vars1.fd" \
    -chardev socket,id=ser,path="$OUT/ser1.sock",server=on,wait=off \
    -serial chardev:ser \
    -display none -vga std -no-reboot \
    > "$OUT/qemu1.log" 2>&1 &
QPID=$!
python3 "$SRC/test/qemu-wait.py" "$OUT/ser1.sock" "CASPER_FLASH_DONE" 600 \
    > "$OUT/serial.log" 2>&1 || true
sleep 2
kill "$QPID" 2>/dev/null || true
wait "$QPID" 2>/dev/null || true
cat "$OUT/serial.log"

S="$OUT/serial.log"
chk "$(grep -q 'payload found on /dev/sr0' "$S" && echo 1 || echo 0)" "CD-ROM: payload located INSIDE the ISO (sr0)"
chk "$(grep -q 'flashing /dev/mmcblk0' "$S" && echo 1 || echo 0)" "CD-ROM: target = internal eMMC (mmcblk0)"
chk "$(grep -q 'CASPER_FLASH_DONE' "$S" && echo 1 || echo 0)" "CD-ROM: flash completed"
chk "$(grep -q 'FATAL' "$S" && echo 0 || echo 1)" "CD-ROM: no fatal errors"
dd if="$OUT/target.disk" bs=1M count=32 status=none 2>/dev/null | sha256sum | cut -d' ' -f1 > "$OUT/target1.sha"
chk "$(cmp -s "$OUT/expected.sha" "$OUT/target1.sha" && echo 1 || echo 0)" "CD-ROM: eMMC matches decompressed embedded image"

# ── Test 2: Ventoy Normal Mode (USB xHCI stick containing /casper-flash.iso) ─
echo "=== Test 2: Ventoy Normal Mode (USB loop-mount of /casper-flash.iso) ==="
truncate -s 2G "$OUT/target-ventoy.disk"
cp -f "$FVARS" "$OUT/vars2.fd" 2>/dev/null || cp -f "$FCODE" "$OUT/vars2.fd"
qemu-system-x86_64 \
    -enable-kvm -machine q35 -m 1024 -cpu qemu64 \
    -cdrom "$OUT/ventoy-loader.iso" \
    -device qemu-xhci \
    -drive if=none,id=usb,file="$OUT/ventoy-usb.img",format=raw \
    -device usb-storage,drive=usb \
    -device sdhci-pci \
    -drive if=none,id=sd,file="$OUT/target-ventoy.disk",format=raw \
    -device sd-card,drive=sd \
    -drive if=pflash,format=raw,readonly=on,file="$FCODE" \
    -drive if=pflash,format=raw,file="$OUT/vars2.fd" \
    -chardev socket,id=ser,path="$OUT/ser2.sock",server=on,wait=off \
    -serial chardev:ser \
    -display none -vga std -no-reboot \
    > "$OUT/qemu2.log" 2>&1 &
QPID=$!
python3 "$SRC/test/qemu-wait.py" "$OUT/ser2.sock" "CASPER_FLASH_DONE" 600 \
    > "$OUT/serial-ventoy.log" 2>&1 || true
sleep 2
kill "$QPID" 2>/dev/null || true
wait "$QPID" 2>/dev/null || true
cat "$OUT/serial-ventoy.log"

SV="$OUT/serial-ventoy.log"
chk "$(grep -q 'payload found on /dev/sda1:casper-flash.iso' "$SV" && echo 1 || echo 0)" "Ventoy USB: found & loop-mounted /casper-flash.iso on /dev/sda1"
chk "$(grep -q 'flashing /dev/mmcblk0' "$SV" && echo 1 || echo 0)" "Ventoy USB: target = internal eMMC (mmcblk0)"
chk "$(grep -q 'CASPER_FLASH_DONE' "$SV" && echo 1 || echo 0)" "Ventoy USB: flash completed"
chk "$(grep -q 'FATAL' "$SV" && echo 0 || echo 1)" "Ventoy USB: no fatal errors"
dd if="$OUT/target-ventoy.disk" bs=1M count=32 status=none 2>/dev/null | sha256sum | cut -d' ' -f1 > "$OUT/target2.sha"
chk "$(cmp -s "$OUT/expected.sha" "$OUT/target2.sha" && echo 1 || echo 0)" "Ventoy USB: eMMC matches decompressed image from loop-mounted ISO"

echo ""
echo "  PASS: $pass   FAIL: $fail"
[ "$fail" = 0 ] || echo "SOME CHECKS FAILED — inspect $OUT/"
exit "$fail"
