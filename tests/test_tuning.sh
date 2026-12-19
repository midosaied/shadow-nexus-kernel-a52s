#!/bin/sh
# Self-test for module/shadownexus_tuning/service.sh against a fake /sys and /proc tree.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
svc="$here/../module/shadownexus_tuning/service.sh"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

mkfake() {
  rm -rf "$tmp/root"; mkdir -p "$tmp/root/sys/block/sda/queue" "$tmp/root/sys/block/zram0" "$tmp/root/sys/block/dm-44/queue" "$tmp/root/proc/sys/vm" "$tmp/bin"
  echo 128 > "$tmp/root/sys/block/sda/queue/read_ahead_kb"
  echo 128 > "$tmp/root/sys/block/dm-44/queue/read_ahead_kb"
  echo "/dev/block/dm-44 /data f2fs rw 0 0" > "$tmp/root/proc/mounts"
  printf 'MemTotal:        7528552 kB\nMemFree: 100 kB\n' > "$tmp/root/proc/meminfo"
  echo 60  > "$tmp/root/proc/sys/vm/swappiness"
  echo 100 > "$tmp/root/proc/sys/vm/vfs_cache_pressure"
  echo "lzo [lzo-rle] lz4 zstd" > "$tmp/root/sys/block/zram0/comp_algorithm"
  echo 3854651392 > "$tmp/root/sys/block/zram0/disksize"
  echo 0 > "$tmp/root/sys/block/zram0/reset"
  printf 'Filename Type Size Used Priority\n/dev/block/zram0 partition 3763932 %s 32758\n' "${1:-1000}" > "$tmp/root/proc/swaps"
  for c in swapoff mkswap swapon; do printf '#!/bin/sh\necho "%s $*" >> "%s/cmds"\n' "$c" "$tmp" > "$tmp/bin/$c"; chmod +x "$tmp/bin/$c"; done
  printf '#!/bin/sh\necho 1\n' > "$tmp/bin/getprop"; chmod +x "$tmp/bin/getprop"
  : > "$tmp/cmds"
}
run() { SHADOWNEXUS_SYS_SWAPON="$tmp/none" PATH="$tmp/bin:$PATH" SHADOWNEXUS_ROOT="$tmp/root" SHADOWNEXUS_CONF="$tmp/conf" SHADOWNEXUS_LOG="$tmp/log" SHADOWNEXUS_WAIT=0 sh "$svc"; }
val() { cat "$tmp/root/$1"; }
fail() { echo "FAIL: $1"; cat "$tmp/log"; exit 1; }

# 1) no config -> only safe default read-ahead 1024, nothing else touched
mkfake; rm -f "$tmp/conf"; run
[ "$(val sys/block/sda/queue/read_ahead_kb)" = 1024 ] || fail "default read_ahead"
[ "$(val sys/block/dm-44/queue/read_ahead_kb)" = 1024 ] || fail "read_ahead must reach the /data device (dm-44)"
[ "$(val proc/sys/vm/swappiness)" = 60 ] || fail "swappiness must be untouched"
[ ! -s "$tmp/cmds" ] || fail "no swap commands expected"

# 2) config sets sysctls
mkfake; printf 'READ_AHEAD_KB=256\nSWAPPINESS=100\nVFS_CACHE_PRESSURE=50\n' > "$tmp/conf"; run
[ "$(val sys/block/sda/queue/read_ahead_kb)" = 256 ] || fail "read_ahead 256"
[ "$(val proc/sys/vm/swappiness)" = 100 ] || fail "swappiness 100"
[ "$(val proc/sys/vm/vfs_cache_pressure)" = 50 ] || fail "vfs 50"

# 3) bad values are ignored
mkfake; printf 'READ_AHEAD_KB=abc\nSWAPPINESS=-5\n' > "$tmp/conf"; run
[ "$(val sys/block/sda/queue/read_ahead_kb)" = 128 ] || fail "bad read_ahead must be ignored"
[ "$(val proc/sys/vm/swappiness)" = 60 ] || fail "bad swappiness must be ignored"

# 4) zram algo change runs the full sequence
mkfake; printf 'READ_AHEAD_KB=\nZRAM_ALGO=lz4\n' > "$tmp/conf"; run
grep -q '^swapoff /dev/block/zram0' "$tmp/cmds" || fail "swapoff expected"
grep -q '^mkswap /dev/block/zram0' "$tmp/cmds" || fail "mkswap expected"
grep -q '^swapon -p 32758 /dev/block/zram0' "$tmp/cmds" || fail "swapon with original priority expected"
[ "$(val sys/block/zram0/comp_algorithm)" = lz4 ] || fail "algorithm must be written"

# 5) too much swap in use -> skipped
mkfake 900000; printf 'ZRAM_ALGO=lz4\nZRAM_MAX_USED_MB=300\n' > "$tmp/conf"; run
[ ! -s "$tmp/cmds" ] || fail "zram change must be skipped when swap is busy"

# 6) unsupported algorithm -> skipped
mkfake; printf 'ZRAM_ALGO=deflate\n' > "$tmp/conf"; run
[ ! -s "$tmp/cmds" ] || fail "unsupported algo must be skipped"

# 7) algorithm not offered by kernel -> skipped
mkfake; echo "lzo [lzo-rle]" > "$tmp/root/sys/block/zram0/comp_algorithm"; printf 'ZRAM_ALGO=zstd\n' > "$tmp/conf"; run
[ ! -s "$tmp/cmds" ] || fail "unavailable algo must be skipped"

# 8) zram size 75% + mem limit 40%: disksize and mem_limit written, priority kept
mkfake; printf 'READ_AHEAD_KB=\nZRAM_SIZE_PCT=75\nZRAM_MEM_LIMIT_PCT=40\n' > "$tmp/conf"; run
WANT=$((7528552 * 1024 / 100 * 75)); LIM=$((7528552 * 1024 / 100 * 40))
[ "$(val sys/block/zram0/disksize)" = "$WANT" ] || fail "disksize must be 75% of RAM ($WANT)"
[ "$(val sys/block/zram0/mem_limit)" = "$LIM" ] || fail "mem_limit must be 40% of RAM ($LIM)"
[ "$(val sys/block/zram0/comp_algorithm)" = "lzo-rle" ] || fail "current algorithm must be re-applied after reset when ZRAM_ALGO is empty"
grep -q '^swapon -p 32758 /dev/block/zram0' "$tmp/cmds" || fail "swapon with original priority expected"

# 9) out-of-range percentages are ignored (nothing runs)
mkfake; printf 'READ_AHEAD_KB=\nZRAM_SIZE_PCT=500\nZRAM_MEM_LIMIT_PCT=5\n' > "$tmp/conf"; run
[ ! -s "$tmp/cmds" ] || fail "bad percentages must not touch zram"

# 10) mem limit too small for the disksize is dropped, size still applied
mkfake; printf 'READ_AHEAD_KB=\nZRAM_SIZE_PCT=100\nZRAM_MEM_LIMIT_PCT=10\n' > "$tmp/conf"; run
[ ! -e "$tmp/root/sys/block/zram0/mem_limit" ] || fail "too-small mem_limit must be ignored"
[ "$(val sys/block/zram0/disksize)" = "$((7528552 * 1024 / 100 * 100))" ] || fail "size 100% expected"

# 11) swap never appears -> skipped, boot not blocked
mkfake; : > "$tmp/root/proc/swaps"; printf 'READ_AHEAD_KB=\nZRAM_SIZE_PCT=75\n' > "$tmp/conf"; run
[ ! -s "$tmp/cmds" ] || fail "no zram swap -> nothing to do"

# 12) busybox-style swapon without -p (real device): falls back to plain swapon and swap is verified
mkfake; printf 'READ_AHEAD_KB=\nZRAM_ALGO=lz4\n' > "$tmp/conf"
printf '#!/bin/sh\necho "swapon $*" >> "%s/cmds"\ncase "$1" in -p) exit 1;; esac\nexit 0\n' "$tmp" > "$tmp/bin/swapon"; chmod +x "$tmp/bin/swapon"
run
grep -qx 'swapon /dev/block/zram0' "$tmp/cmds" || fail "plain swapon fallback expected"
grep -q 'swap ACTIVE' "$tmp/log" || fail "log must confirm the swap is active"

# 13) swapon never succeeds -> loud error in the log
mkfake; printf 'READ_AHEAD_KB=\nZRAM_ALGO=lz4\n' > "$tmp/conf"; : > "$tmp/root/proc/swaps.new"
printf '#!/bin/sh\necho "swapon $*" >> "%s/cmds"\nexit 1\n' "$tmp" > "$tmp/bin/swapon"; chmod +x "$tmp/bin/swapon"
printf '#!/bin/sh\nsed -i /zram0/d "%s/root/proc/swaps"\necho "swapoff $*" >> "%s/cmds"\n' "$tmp" "$tmp" > "$tmp/bin/swapoff"; chmod +x "$tmp/bin/swapoff"
run
grep -q 'swap still OFF' "$tmp/log" || fail "failed swapon must be reported loudly"

echo "tuning self-test: OK"
