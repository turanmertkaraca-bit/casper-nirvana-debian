#!/usr/bin/env bash
# End-to-end test of the CasperOS self-contained flash ISO under QEMU with
# 32-bit OVMF firmware (the tablet's exact boot path):
#   -cdrom test.iso  (flash env with a 200MB casper-n220.img embedded)
#        + SD-card target (the internal eMMC stand-in)
# The flasher must find the embedded image on the CD, flash /dev/mmcblk0,
# and the SD card must end up byte-identical to the embedded image.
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
    # Save Packages.xz to disk first and avoid early awk exit so pipefail never triggers SIGPIPE (141)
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

# ── build the self-contained test ISO (env + embedded compressed image) ─────
VMLINUZ=$(ls "$ROOT"/boot/vmlinuz-* | head -1)
INITRD=$(ls "$ROOT"/boot/initrd.img-* | head -1)
[ -n "$VMLINUZ" ] && [ -n "$INITRD" ] || { echo "no kernel/initrd in $ROOT" >&2; exit 1; }
ISOTREE="$OUT/isotree"
mkdir -p "$ISOTREE/boot/grub"
cp "$VMLINUZ" "$ISOTREE/boot/vmlinuz"
cp "$INITRD" "$ISOTREE/boot/initrd.img"
cat > "$ISOTREE/boot/grub/grub.cfg" <<'GRUB'
set timeout=3
set default=0
menuentry "CasperOS Auto-Flash" {
    linux /boot/vmlinuz root=/dev/ram0 rw quiet console=tty0 console=ttyS0,115200
    initrd /boot/initrd.img
}
GRUB
# a 32MB random image, compressed (as the real release embeds the .xz).
# 200MB was pointless: the test only asserts "payload found -> flashed ->
# sha256 matches", and 32MB proves that identically while keeping the
# incompressible urandom + its .xz out of the runner's disk budget.
dd if=/dev/urandom of="$OUT/dummy.img" bs=1M count=32 status=none
sha256sum "$OUT/dummy.img" | cut -d' ' -f1 > "$OUT/expected.sha"
xz -1 -c "$OUT/dummy.img" > "$OUT/dummy.img.xz"
rm -f "$OUT/dummy.img"
ln "$OUT/dummy.img.xz" "$ISOTREE/casper-n220.img.xz"
grub-mkrescue -o "$OUT/test.iso" "$ISOTREE" -- -volid CASPER_FLASH -joliet on >/dev/null 2>&1
echo "test ISO: $OUT/test.iso ($(stat -c %s "$OUT/test.iso") bytes)"

# ── blank SD-card target (stands in for the internal eMMC) ─────────────────
truncate -s 2G "$OUT/target.disk"

# ── boot: the ISO as CD + SD-card target ───────────────────────────────────
qemu-system-x86_64 \
    -enable-kvm -machine q35 -m 1024 -cpu qemu64 \
    -cdrom "$OUT/test.iso" \
    -device sdhci-pci \
    -drive if=none,id=sd,file="$OUT/target.disk",format=raw \
    -device sd-card,drive=sd \
    -drive if=pflash,format=raw,readonly=on,file="$FCODE" \
    -drive if=pflash,format=raw,file="$OUT/vars.fd" \
    -chardev socket,id=ser,path="$OUT/ser.sock",server=on,wait=off \
    -serial chardev:ser \
    -display none -vga std -no-reboot \
    > "$OUT/qemu.log" 2>&1 &
QPID=$!

python3 "$SRC/test/qemu-wait.py" "$OUT/ser.sock" "CASPER_FLASH_DONE" 600 \
    > "$OUT/serial.log" 2>&1 || true

sleep 2
kill "$QPID" 2>/dev/null || true
wait "$QPID" 2>/dev/null || true

echo "--- serial log:"
cat "$OUT/serial.log"

# ── verdicts ───────────────────────────────────────────────────────────────
pass=0; fail=0
chk() { if [ "$1" = "1" ]; then pass=$((pass+1)); echo "  PASS: $2"; else fail=$((fail+1)); echo "  FAIL: $2"; fi; }
S="$OUT/serial.log"
chk "$(grep -q 'payload found on /dev/sr0' "$S" && echo 1 || echo 0)" "payload located INSIDE the ISO (sr0)"
chk "$(grep -q 'flashing /dev/mmcblk0' "$S" && echo 1 || echo 0)" "target = internal SD/eMMC (mmcblk0)"
chk "$(grep -q 'CASPER_FLASH_DONE' "$S" && echo 1 || echo 0)" "flash completed"
chk "$(grep -q 'FATAL' "$S" && echo 0 || echo 1)" "no fatal errors"

# byte-identical check: expected sha = the ORIGINAL dummy (before compression)
dd if="$OUT/target.disk" bs=1M count=32 status=none 2>/dev/null | sha256sum | cut -d' ' -f1 > "$OUT/target.sha"
chk "$(cmp -s "$OUT/expected.sha" "$OUT/target.sha" && echo 1 || echo 0)" "SD card matches the decompressed embedded image"

echo ""
echo "  PASS: $pass   FAIL: $fail"
[ "$fail" = 0 ] || echo "SOME CHECKS FAILED — inspect $OUT/"
exit "$fail"
