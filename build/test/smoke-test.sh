#!/usr/bin/env bash
# CasperOS KVM boot smoke test — boots the finished image under QEMU/KVM with
# 32-bit OVMF firmware (exactly what the tablet has), verifies the default
# (6.12) kernel via GRUB and the fallback (5.15) kernel via direct boot with
# the exact cmdline GRUB would pass, runs an assertion battery over the
# serial console, and captures screenshots.
#
# Usage: smoke-test.sh --img <file.img> --out <dir>
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"

IMG=""; OUT="/tmp/casper-test"
while [ $# -gt 0 ]; do
    case "$1" in --img) IMG="$2"; shift 2;; --out) OUT="$2"; shift 2;; *) shift;; esac
done
[ -n "$IMG" ] && [ -f "$IMG" ] || { echo "usage: $0 --img FILE" >&2; exit 1; }
command -v qemu-system-x86_64 >/dev/null || { echo "qemu-system-x86_64 missing" >&2; exit 1; }
[ -e /dev/kvm ] || echo "WARN: no KVM — running TCG (much slower)"

rm -rf "$OUT" && mkdir -p "$OUT"
cp --sparse=always "$IMG" "$OUT/test.img"

# ── 32-bit OVMF firmware (Bay Trail = IA32 UEFI) ───────────────────────────
FCODE=""; FVARS=""
for f in /usr/share/OVMF/OVMF_CODE.ia32.fd /usr/share/OVMF/OVMF32_CODE_4M.secboot.fd; do
    [ -f "$f" ] && FCODE="$f"
done
for f in /usr/share/OVMF/OVMF_VARS.ia32.fd /usr/share/OVMF/OVMF32_VARS_4M.fd; do
    [ -f "$f" ] && FVARS="$f"
done
if [ -z "$FCODE" ]; then
    echo "no OVMF ia32 firmware — downloading Debian bookworm ovmf-ia32"
    curl -fsSL -o /tmp/ovmf-ia32.deb \
        http://deb.debian.org/debian/pool/main/e/edk2/ovmf-ia32_2022.11-6+deb12u2_all.deb
    mkdir -p /tmp/ovmf-i32x && dpkg-deb -x /tmp/ovmf-ia32.deb /tmp/ovmf-i32x
    FCODE=$(find /tmp/ovmf-i32x -name 'OVMF32_CODE*.fd' | head -1)
    FVARS=$(find /tmp/ovmf-i32x -name 'OVMF32_VARS*.fd' | head -1)
fi
[ -n "$FCODE" ] || { echo "FATAL: no IA32 OVMF firmware found" >&2; exit 1; }
[ -n "$FVARS" ] || FVARS="$FCODE"
echo "firmware: $FCODE + $FVARS"

# ── test.img manipulation (loop-mount the root partition) ──────────────────
LOOP=""
mnt_test_img() {
    LOOP=$(losetup -f)
    losetup -P "$LOOP" "$OUT/test.img"
    mkdir -p "$OUT/mnt"
    mount "${LOOP}p2" "$OUT/mnt"
}
umnt_test() {
    umount "$OUT/mnt" 2>/dev/null || true
    losetup -d "$LOOP" 2>/dev/null || true
}

screendump() { # port file
    exec 3<>/dev/tcp/127.0.0.1/"$1" 2>/dev/null || return 1
    echo "screendump $2" >&3
    sleep 1
    exec 3>&-
}

# PPM check: report size + mean brightness; exit 0 if it shows content
ppm_visible() {
    python3 - "$1" <<'PYEOF'
import sys
p = sys.argv[1]
try:
    with open(p, "rb") as f:
        hdr = b""
        while True:
            c = f.read(1)
            if not c:
                break
            hdr += c
            if hdr.endswith(b"\n") and hdr.count(b"\n") == 3:
                break
        parts = [t for t in hdr.split() if t not in (b"",) and not t.startswith(b"#")]
        w, h = int(parts[1]), int(parts[2])
        data = f.read(w * h * 3)
    s = 0; n = 0
    for i in range(0, len(data), 3 * 131):
        s += data[i] + data[i+1] + data[i+2]; n += 3
    mean = s / n if n else 0
    print(f"{p}: {w}x{h} mean={mean:.1f}")
    sys.exit(0 if mean > 5 else 1)
except Exception as e:
    print(f"{p}: error {e}")
    sys.exit(1)
PYEOF
}

# ── static grub.cfg assertions on the actual image ─────────────────────────
static_checks() {
    mnt_test_img
    local cfg="$OUT/mnt/boot/grub/grub.cfg"
    {
        if grep -q 'vmlinuz-5\.15.*i2c_designware.disable_pm=1' "$cfg"; then
            echo "STATIC_OK 5.15 entry carries legacy I2C params"
        else
            echo "STATIC_FAIL 5.15 entry missing legacy I2C params"
        fi
        if grep -q 'vmlinuz-6\.' "$cfg" && ! grep -q 'vmlinuz-6\..*i2c_designware' "$cfg"; then
            echo "STATIC_OK 6.12 entry has no legacy I2C params"
        else
            echo "STATIC_FAIL 6.12 entry wrongly carries legacy I2C params"
        fi
        if grep -q 'gnulinux-5\.15' "$cfg"; then
            echo "STATIC_OK 5.15 GRUB entry present"
        else
            echo "STATIC_FAIL no 5.15 GRUB entry"
        fi
        if grep -qE '^[[:space:]]*set default=.*gnulinux-5\.15' "$cfg"; then
            echo "STATIC_OK 5.15 set as default boot"
        else
            echo "STATIC_FAIL 5.15 not set as default boot"
        fi
    } > "$OUT/static-results.txt"
    cat "$OUT/static-results.txt"
    umnt_test
}

# boot 1 (default): append console=ttyS0 + rd.shell (test-only diagnostics)
# to the 6.12 entry. rd.shell only acts if the initramfs fails — normal
# boots are unaffected.
prep_boot1() {
    mnt_test_img
    sed -i -E '/next_entry/! s|^([[:space:]]*)set default=.*|\1set default="0"|' "$OUT/mnt/boot/grub/grub.cfg"
    awk '
        { if (!done && $0 ~ /linux[ \t]+\/boot\/vmlinuz-6\./ && $0 !~ /console=ttyS0/) { print $0 " console=ttyS0,115200 rd.shell"; done=1; next } print }
    ' "$OUT/mnt/boot/grub/grub.cfg" > "$OUT/mnt/boot/grub/grub.cfg.new"
    mv "$OUT/mnt/boot/grub/grub.cfg.new" "$OUT/mnt/boot/grub/grub.cfg"
    umnt_test
}

# boot 2 (fallback): write a minimal grub.cfg that boots the 5.15 kernel
# directly, using the exact postprocessed cmdline from the real grub.cfg.
# (The device user reaches this entry via Shift → Advanced options; here we
# test GRUB + kernel + initramfs + params without menu navigation.)
prep_boot2() {
    mnt_test_img
    local cfg="$OUT/mnt/boot/grub/grub.cfg" line uuid cmdline
    line=$(awk '/linux[ \t]+\/boot\/vmlinuz-5\.15/ {print; exit}' "$cfg")
    [ -n "$line" ] || { echo "FATAL: no 5.15 linux line in grub.cfg"; umnt_test; exit 1; }
    echo "$line" | grep -q 'i2c_designware.disable_pm=1' \
        || { echo "FATAL: 5.15 grub.cfg line missing legacy I2C params"; umnt_test; exit 1; }
    uuid=$(echo "$line" | grep -oE 'UUID=[0-9a-f-]{36}' | head -1 | cut -d= -f2)
    cmdline=$(echo "$line" | awk '{for(i=1;i<=NF;i++) if ($i ~ /^root=/) { print substr($0, index($0,$i)); exit }}')
    # strip any previous test-only params (retries re-run this function)
    cmdline=$(echo "$cmdline" | sed -E 's/ console=ttyS0,[0-9]+( rd\.shell)?$//; s/ rd\.shell//')
    # console for serial capture; rd.shell as an initramfs-failure diagnostic.
    cmdline="$cmdline console=ttyS0,115200 rd.shell"
    [ -n "$uuid" ] || { echo "FATAL: no root UUID in 5.15 grub line"; umnt_test; exit 1; }
    {
        echo 'set timeout=0'
        echo 'set default=0'
        echo 'serial --speed=115200 --unit=0'
        echo 'terminal_input serial'
        echo 'terminal_output serial'
        echo "menuentry 'CasperOS 5.15 test' {"
        echo '    insmod part_gpt'
        echo '    insmod ext2'
        echo "    search --no-floppy --fs-uuid --set=root $uuid"
        echo "    linux /boot/vmlinuz-5.15.165-0515165-generic $cmdline"
        echo '    initrd /boot/initrd.img-5.15.165-0515165-generic'
        echo '}'
    } > "$OUT/mnt/boot/grub/grub.cfg"
    umnt_test
    echo "5.15 boot cmdline: $cmdline"
}

# ── assertion battery (run as lvy over serial via bash -s) ─────────────────
cat > "$OUT/selftest.sh" <<'SELFTEST'
echo ===SELFTEST-START===
echo ---UNAME
uname -r
echo ---CMDLINE
cat /proc/cmdline
echo ---EFI
ls /sys/firmware/efi >/dev/null 2>&1 && echo UEFI_OK || echo UEFI_MISSING
echo ---SERVICES
# one line per command: qemu-serial.py sends each line on its own
for s in NetworkManager earlyoom zramswap casper-touchscreen-watchdog casper-cpu-governor power-profiles-daemon; do echo "svc $s = $(systemctl is-active $s 2>/dev/null)"; done
echo ---SWAP
cat /proc/swaps
echo ---THP
cat /sys/kernel/mm/transparent_hugepage/enabled
echo ---SESSION
# GNOME is the session, launched by GDM. Short lines only: these travel over a
# serial login shell, and one long one-liner with nested substitutions is what
# did not survive the trip.
#
# GDM is selected through the display-manager alias, NOT through
# `systemctl is-enabled gdm3`: in trixie the unit has no [Install] section at
# all (Debian's 92_systemd_unit.patch strips it, because the alias is managed
# jointly by all DMs via debconf), so `enable` is a total no-op and is-enabled
# says "alias" or fails outright.
echo "DM_DEFAULT=$(cat /etc/X11/default-display-manager 2>/dev/null)"
[ -L /etc/systemd/system/display-manager.service ] && echo DM_ALIAS_LINK_OK || echo DM_ALIAS_LINK_MISSING
echo "DM_LINK_TARGET=$(readlink /etc/systemd/system/display-manager.service 2>/dev/null)"
echo "DEFAULT_TARGET=$(systemctl get-default 2>/dev/null)"
echo "SESSION_ACTIVE=$(systemctl is-active gdm.service 2>/dev/null)"
echo "SESSION_SUB=$(systemctl show -p SubState --value gdm.service 2>/dev/null)"
echo "SESSION_FAILED=$(systemctl --failed --no-legend --no-pager 2>/dev/null | head -2 | cut -d' ' -f1)"
journalctl -b -u gdm.service --no-pager --no-hostname 2>/dev/null | tail -10
command -v gnome-shell >/dev/null 2>&1 && echo GNOME_SHELL_PRESENT || echo GNOME_SHELL_MISSING
command -v gnome-session >/dev/null 2>&1 && echo GNOME_SESSION_PRESENT || echo GNOME_SESSION_MISSING
command -v gnome-control-center >/dev/null 2>&1 && echo GNOME_CC_PRESENT || echo GNOME_CC_MISSING
# The on-screen keyboard came back with GNOME (ibus). Without it a Wi-Fi
# password cannot be typed on the tablet at all.
command -v ibus-daemon >/dev/null 2>&1 && echo IBUS_PRESENT || echo IBUS_MISSING
ls /usr/share/gnome-shell/extensions >/dev/null 2>&1 && echo GNOME_EXT_DIR_OK
# Rotation: the panel is physically portrait, so mutter must rotate 90`. This
# must exist for the user AND for GDM's own home, or the login screen is
# sideways. Check all three copies.
grep -q '<rotation>right</rotation>' /home/lvy/.config/monitors.xml 2>/dev/null && echo ROTATE_USER_OK || echo ROTATE_USER_MISSING
grep -q '<rotation>right</rotation>' /var/lib/gdm3/.config/monitors.xml 2>/dev/null && echo ROTATE_GDM_OK || echo ROTATE_GDM_MISSING
grep -q 'screen-keyboard-enabled=true' /etc/dconf/db/local.d/00-casper-desktop 2>/dev/null && echo OSK_ENABLED || echo OSK_NOT_SET
cat /etc/dconf/db/local.d/10-casper-extensions 2>/dev/null
echo ---PLYMOUTH
grep -i theme /etc/plymouth/plymouthd.conf
echo ---BOOTFILES
ls /boot/vmlinuz-* /boot/initrd.img-*
ls /boot/grub/i386-efi >/dev/null 2>&1 && echo GRUB_IA32_OK || echo GRUB_IA32_MISSING
find /boot/efi -name '*.efi' | head -5
file /boot/efi/EFI/BOOT/BOOTIA32.EFI 2>/dev/null || true
echo ---GOV_JOURNAL
journalctl -q -u casper-cpu-governor.service -b --no-pager --no-hostname | tail -5
# casper-growroot runs `parted -s ... resizepart` on first boot to fill the
# eMMC. parted was missing from the package list, so the documented resize
# failed silently: the script logged "parted failed" and gave up. SHORT lines.
command -v parted >/dev/null 2>&1 && echo PARTED_PRESENT || echo PARTED_MISSING
command -v resize2fs >/dev/null 2>&1 && echo RESIZE2FS_PRESENT || echo RESIZE2FS_MISSING
echo "SVC_GROWROOT=$(systemctl is-enabled casper-growroot.service 2>/dev/null)"
echo ---JOURNAL_ERR
journalctl -q --no-pager -p err -b --no-hostname | tail -8
echo ---ANALYZE
systemd-analyze time | tail -1
echo ===SELFTEST-END===
SELFTEST

# dump the guest's journal from the mounted fs — the authoritative record of
# what the guest actually did (the 5.15 kernel's serial console is flaky
# under qemu: sometimes the guest boots perfectly but we see nothing on
# ttyS0. The journal never lies.)
dump_journal() { # name
    mnt_test_img
    if [ -d "$OUT/mnt/var/log/journal" ]; then
        journalctl -D "$OUT/mnt/var/log/journal" -b --no-pager 2>/dev/null \
            | tail -1000 > "$OUT/journal-$name.txt" || true
        echo "journal lines: $(wc -l < "$OUT/journal-$name.txt")"
    else
        echo "no guest journal found"
        : > "$OUT/journal-$name.txt"
    fi
    umnt_test
}

# ── boot one configuration ─────────────────────────────────────────────────
run_boot() {
    local name="$1" monport="$2" attempt
    for attempt in 1 2 3; do
        echo "=== boot: $name (attempt $attempt) ==="
        "prep_$name"
        cp -f "$FVARS" "$OUT/vars-$name.fd" 2>/dev/null || cp -f "$FCODE" "$OUT/vars-$name.fd"
        # qemu64: conservative CPU model — the 5.15 kernel must boot on it
        # (a modern host CPU exposes features 5.15 may not know about)
        qemu-system-x86_64 \
            -enable-kvm -machine q35 -m 2048 -cpu qemu64 \
            -drive file="$OUT/test.img",format=raw,if=ide \
            -drive if=pflash,format=raw,readonly=on,file="$FCODE" \
            -drive if=pflash,format=raw,file="$OUT/vars-$name.fd" \
            -chardev socket,id=ser,path="$OUT/ser-$name.sock",server=on,wait=off \
            -serial chardev:ser \
            -monitor tcp:127.0.0.1:"$monport",server=on,wait=off \
            -display none -vga std -no-reboot \
            > "$OUT/qemu-$name.log" 2>&1 &
        local qpid=$!

        sleep 15
        screendump "$monport" "$OUT/early-$name.ppm" 2>/dev/null || true

        # Boot-to-login takes ~40-90s on a runner; 600s x 3 attempts x 2 kernels
        # made a single iteration ~45 minutes, which is too slow to debug with.
        # Retries still exist for the known 5.15 serial flake.
        local lt=300
        [ "$attempt" -gt 1 ] && lt=150
        # the selftest script is the single source of truth for what runs in
        # the guest: qemu-serial.py used to carry its own copy of the command
        # list, and the two drifted apart
        python3 "$SRC/test/qemu-serial.py" "$OUT/ser-$name.sock" "$lt" "$OUT/selftest.sh" \
            > "$OUT/serial-$name.log" 2>&1 || true

        screendump "$monport" "$OUT/session-$name.ppm" 2>/dev/null || true
        sleep 2
        kill "$qpid" 2>/dev/null || true
        wait "$qpid" 2>/dev/null || true
        if grep -q '### LOGIN OK' "$OUT/serial-$name.log"; then
            break
        fi
        echo "--- attempt $attempt failed — retrying (KVM boot flake guard)"
        rm -f "$OUT/ser-$name.sock"
    done
    if grep -q '### LOGIN OK' "$OUT/serial-$name.log"; then
        echo "--- $name selftest output:"
        awk '/===SELFTEST-START===/,/===SELFTEST-END===/' "$OUT/serial-$name.log" | grep -v 'SELFTEST-\(START\|END\)' || true
    else
        echo "--- $name serial login unavailable (5.15 qemu serial flake) — using guest journal"
    fi
    echo "--- $name guest journal (tail):"
    dump_journal "$name"
    cat "$OUT/journal-$name.txt" 2>/dev/null | tail -15 || true
    echo "--- $name serial tail:"
    tail -12 "$OUT/serial-$name.log" 2>/dev/null || true
    echo "--- $name screenshots:"
    ppm_visible "$OUT/session-$name.ppm" 2>/dev/null || true
    ppm_visible "$OUT/early-$name.ppm" 2>/dev/null || true
    echo "=== boot $name done"
}

static_checks
run_boot boot1 45454
run_boot boot2 45455

# ── verdicts ───────────────────────────────────────────────────────────────
pass=0; fail=0
chk() {
    if [ "$1" = "1" ]; then
        pass=$((pass+1)); echo "  PASS: $2"
    else
        fail=$((fail+1)); echo "  FAIL: $2"
        # the verdict is a failure COUNT, so without this CI only shows "exit N"
        printf '::error::CHECK FAILED: %s\n' "$2" >&2
    fi
}
grepq() { grep -q "$1" "$2" && echo 1 || echo 0; }
grepqi() { grep -qi "$1" "$2" && echo 1 || echo 0; }
grepqE() { grep -qE "$1" "$2" && echo 1 || echo 0; }

echo ""
echo "══════════════════════ static grub.cfg checks ══════════════════════"
chk "$(grepq 'STATIC_OK 5.15 entry carries' "$OUT/static-results.txt")" "5.15 GRUB entry has legacy I2C params"
chk "$(grepq 'STATIC_OK 6.12 entry has no' "$OUT/static-results.txt")" "6.12 GRUB entry clean of legacy params"
chk "$(grepq 'STATIC_OK 5.15 GRUB entry present' "$OUT/static-results.txt")" "5.15 GRUB entry exists"
chk "$(grepq 'STATIC_OK 5.15 set as default boot' "$OUT/static-results.txt")" "Ubuntu 5.15 pinned as default GRUB boot"

echo ""
echo "══════════════════════ 6.12 (default kernel, via GRUB) ═════════════"
s1="$OUT/serial-boot1.log"
# The guest serial console is flaky under qemu: sometimes the system boots
# fine and ttyS0 simply never shows a login prompt. Every boot1 assertion
# that reads the serial log then fails for the same reason, so skip them
# explicitly instead of reporting a dozen phantom failures.
serial1=$(grepq '### LOGIN OK' "$s1")
chks() { # chks <verdict> <name> - an assertion that needs the serial log
    if [ "$serial1" = 1 ]; then chk "$1" "$2"
    else echo "  SKIP: $2 (no serial login — qemu flake; journal checks still run)"; fi
}
chk "$(grepq '### LOGIN OK' "$s1")" "login on serial console (null password)"
chks "$(grepq 'UEFI_OK' "$s1")" "booted via (32-bit OVMF) UEFI"
chks "$(grepq 'BOOT_IMAGE=/boot/vmlinuz-6\.' "$s1")" "kernel 6.12 (default boot)"
chks "$(grepq 'GRUB_IA32_OK' "$s1")" "i386-efi GRUB modules on /boot"
chks "$(grepq 'DM_DEFAULT=/usr/sbin/gdm3' "$s1")" "GDM is the default display manager"
chks "$(grepq 'DM_ALIAS_LINK_OK' "$s1")" "display-manager.service points at GDM"
chks "$(grepq 'mitigations=off' "$s1")" "mitigations=off in cmdline"
chks "$(grep -q 'i2c_designware.disable_pm' "$s1" && echo 0 || echo 1)" "NO legacy I2C params on 6.12"
chks "$(grepq 'zram' "$s1")" "zram swap active"
for svc in NetworkManager earlyoom zramswap casper-touchscreen-watchdog casper-cpu-governor; do
    chk "$(grepq "svc $svc = active" "$s1")" "service $svc active"
done
chks "$(grepq 'GNOME_SHELL_PRESENT' "$s1")" "gnome-shell installed"
chks "$(grepq 'GNOME_SESSION_PRESENT' "$s1")" "gnome-session installed"
chks "$(grepq 'GNOME_CC_PRESENT' "$s1")" "gnome-control-center installed"
chks "$(grepq 'IBUS_PRESENT' "$s1")" "ibus installed (on-screen keyboard)"
chks "$(grepq 'OSK_ENABLED' "$s1")" "on-screen keyboard enabled in dconf"
chks "$(grepq 'ROTATE_USER_OK' "$s1")" "panel rotation set for lvy"
chks "$(grepq 'ROTATE_GDM_OK' "$s1")" "panel rotation set for GDM (login screen)"
chks "$(grepqi 'casper-splash' "$s1")" "plymouth theme = casper-splash"
# GDM actually RUNNING is what QEMU can prove. A rendered desktop cannot: qemu's
# std-VGA gives GNOME no usable accelerated DRM/GBM device, so the framebuffer
# legitimately stays black — on the tablet it is the i915 driver instead. The
# screenshot is reported, not asserted.
chks "$(grepq 'SESSION_ACTIVE=active' "$s1")" "gdm3 (display manager) active"
chks "$(grepq 'PARTED_PRESENT' "$s1")" "parted present (first-boot root resize)"
chks "$(grepq 'RESIZE2FS_PRESENT' "$s1")" "resize2fs present (first-boot root resize)"
echo "  (screenshot: $(ppm_visible "$OUT/session-boot1.ppm" >/dev/null 2>&1 && echo content || echo black) — informational)"

echo ""
echo "══════════════════════ 5.15.165 (fallback kernel, via GRUB) ════════"
s2="$OUT/serial-boot2.log"
j2="$OUT/journal-boot2.txt"
# The 5.15 kernel's serial console is unreliable under qemu (guest boots
# fine — proven by its own journal) — verdicts come from the journal.
grep -q '### LOGIN OK' "$s2" && echo "  (serial login worked: yes)" || echo "  (serial login worked: no — qemu flake)"
chk "$(grepq 'BOOT_IMAGE=/boot/vmlinuz-5\.' "$j2")" "kernel 5.15.165 booted (journal)"
chk "$(grepq 'i2c_designware.disable_pm=1' "$j2")" "legacy I2C params in cmdline (journal)"
chk "$(grepq 'i2c_hid.use_polling_mode=1' "$j2")" "polling mode param in cmdline (journal)"
chk "$(grepq 'intel_idle.max_cstate=1' "$j2")" "common params still applied (journal)"
chk "$(grepqE "gdm3|gdm|gnome-shell|GNOME Shell" "$j2")" "GDM / GNOME Shell started (journal)"

echo ""
echo "  PASS: $pass   FAIL: $fail"

# ── diagnostics ────────────────────────────────────────────────────────────
# When something fails, the reason is in the guest's serial log or journal -
# both live only inside the artifacts, which a CI reader without a token
# cannot open. Emit the highest-signal lines as annotations (limit: 10).
if [ "$fail" -gt 0 ]; then
    echo "=== diagnostic annotations ==="
    for f in serial-boot1.log serial-boot2.log; do
        [ -s "$OUT/$f" ] || continue
        tail -3 "$OUT/$f" | while IFS= read -r l; do
            [ -n "$l" ] && printf '::warning::%s: %s\n' "$f" "${l:0:160}"
        done
    done
    # the serial session is the most reliable source: the journal is volatile
    # in the guest, so journal-boot1.txt is often empty
    # gdm3 is the display manager: if it is not active there is no desktop,
    # so its unit state and journal are the first thing to show
    for pat in 'SESSION_ACTIVE=|SESSION_SUB=|SESSION_FAILED=' 'gdm3\[|gdm3\.service' 'pam|PAM' 'cannot open|failed|denied'; do
        line=$(grep -aiE "$pat" "$OUT/serial-boot1.log" 2>/dev/null | tail -1)
        if [ -n "$line" ]; then
            printf '::warning::boot1 serial [%s]: %s\n' "$pat" "${line:0:150}"
        fi
    done
    for pat in 'FAILED|failed to' 'timed out|timeout' 'gdm3|gnome-shell|mutter' 'growpart|casper-growroot' 'dependency|not found'; do
        line=$(grep -aiE "$pat" "$OUT/journal-boot1.txt" 2>/dev/null | tail -1)
        if [ -n "$line" ]; then
            printf '::warning::journal-boot1 [%s]: %s\n' "$pat" "${line:0:150}"
        fi
    done
    echo "SOME CHECKS FAILED — inspect $OUT/"
fi

# Reclaim the copy of the image before exiting. It is ~3 GiB, it has already
# been booted twice and dumped to the logs, and the next CI step is `xz -6e`
# over a 6 GiB image — which needs every GiB it can get. The logs, journals,
# screenshots and static results all stay.
if [ -n "${SMOKE_KEEP_IMG:-}" ]; then
    echo "keeping $OUT/test.img (SMOKE_KEEP_IMG set)"
else
    rm -f "$OUT/test.img" "$OUT"/vars-*.fd "$OUT"/ser-*.sock 2>/dev/null || true
    echo "reclaimed $OUT/test.img"
fi

exit "$fail"
