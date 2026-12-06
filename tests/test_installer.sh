#!/bin/sh
# Smoke test for installer/update-binary with stub tools (no device, no real boot image).
# Covers: device check, success path (backup + verify), missing-backup warning, write failure message.
set -u
D=$(cd "$(dirname "$0")/.." && pwd)
T=${TMPDIR:-/tmp}/snk-inst.$$; mkdir -p "$T/bin" "$T/zipsrc/tools" "$T/bk"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*"; echo "--- output ---"; cat "$T/out" 2>/dev/null; exit 1; }

# stubs
cat > "$T/bin/getprop" <<'S'
#!/bin/sh
echo "${FAKE_BOOTLOADER:-A528BXXU1AVA1}"
S
cat > "$T/bin/dd" <<'S'
#!/bin/sh
# fail only when writing to the fake boot partition and FAIL_WRITE=1
case " $* " in *" of=$FAKE_BOOT "*) [ "${FAIL_WRITE:-0}" = 1 ] && exit 1;; esac
exec /bin/dd "$@" 2>/dev/null
S
cat > "$T/zipsrc/tools/busybox" <<'S'
#!/bin/sh
# passthrough; CORRUPT_MD5=1 makes the stdin form of md5sum (hash of what was read back) disagree
if [ "$1" = md5sum ] && [ $# -eq 1 ] && [ "${CORRUPT_MD5:-0}" = 1 ]; then cat >/dev/null; echo "deadbeef  -"; exit 0; fi
exec "$@"
S
cat > "$T/zipsrc/tools/magiskboot" <<'S'
#!/bin/sh
case "$1" in
  unpack) echo oldkernel > kernel;;
  repack) { printf 'ANDROID!'; cat kernel; } > "$3";;
esac
S
chmod +x "$T/bin/"* "$T/zipsrc/tools/"*
echo "BANNER LINE" > "$T/zipsrc/banner"; echo "fake-kernel-image" > "$T/zipsrc/Image.gz"
(cd "$T/zipsrc" && zip -qr "$T/test.zip" .) || fail "zip not available"

run() {  # run <bootfile> [env...]
  FAKE_BOOT="$1"; export FAKE_BOOT; shift
  : > "$T/out"
  env PATH="$T/bin:$PATH" BOOTPART_OVERRIDE="$FAKE_BOOT" WORK_OVERRIDE="$T/work" "$@" \
    sh "$D/installer/update-binary" 1 3 "$T/test.zip" 3>"$T/out"
  echo $?
}
fresh_boot() { head -c 4096 /dev/zero | tr '\0' 'B' > "$T/boot.img"; }

# 1) wrong device -> abort, nothing written
fresh_boot; cp "$T/boot.img" "$T/boot.before"
rc=$(run "$T/boot.img" FAKE_BOOTLOADER=G991B BACKUP_DIRS="$T/bk")
[ "$rc" = 1 ] || fail "wrong device should exit 1 (got $rc)"
grep -q "Unsupported device" "$T/out" || fail "no unsupported-device message"
cmp -s "$T/boot.img" "$T/boot.before" || fail "boot changed on wrong device"

# 2) success: backup saved, written and verified
fresh_boot
rc=$(run "$T/boot.img" BACKUP_DIRS="$T/bk")
[ "$rc" = 0 ] || fail "success path should exit 0 (got $rc)"
grep -q "Verified OK" "$T/out" || fail "no verify message"
grep -q "Backup saved" "$T/out" || fail "no backup message"
[ -s "$T/bk/boot_backup_before_a52kernel.img" ] || fail "backup file missing"
[ "$(head -c 8 "$T/boot.img")" = "ANDROID!" ] || fail "boot not rewritten"
grep -q "fake-kernel-image" "$T/boot.img" || fail "new kernel not in boot image"

# 3) no usable backup dir -> visible warning, flash still completes
fresh_boot
rc=$(run "$T/boot.img" BACKUP_DIRS="$T/does-not-exist")
[ "$rc" = 0 ] || fail "no-backup path should still exit 0 (got $rc)"
grep -q "WARNING: could not save a backup" "$T/out" || fail "missing no-backup warning"

# 4) write failure -> honest message, non-zero, never says 'Nothing was written'
fresh_boot
rc=$(run "$T/boot.img" BACKUP_DIRS="$T/bk" FAIL_WRITE=1)
[ "$rc" = 1 ] || fail "write failure should exit 1 (got $rc)"
grep -q "WRITE FAILED" "$T/out" || fail "missing WRITE FAILED message"
grep -q "Nothing was written" "$T/out" && fail "claims nothing was written after a failed write"

# 5) read-back verification mismatch -> VERIFY FAILED, non-zero, told not to reboot
fresh_boot
rc=$(run "$T/boot.img" BACKUP_DIRS="$T/bk" CORRUPT_MD5=1)
[ "$rc" = 1 ] || fail "verify mismatch should exit 1 (got $rc)"
grep -q "VERIFY FAILED" "$T/out" || fail "missing VERIFY FAILED message"
grep -q "installed successfully" "$T/out" && fail "reports success after a failed verify"

echo "installer smoke test: OK"
