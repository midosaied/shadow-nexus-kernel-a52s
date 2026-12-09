#!/system/bin/sh
# Shadow Nexus Kernel - memory / zram / storage probe (read-only) + optional read-ahead benchmark.
# Run as root:
#   su -c "sh snk-mem-probe.sh"          prints facts only, changes nothing
#   su -c "sh snk-mem-probe.sh bench"    also benchmarks read-ahead values on the partition that holds /data
#                                        (writes one 256 MB temp file in /data/local/tmp, then deletes it,
#                                         and restores the original read-ahead value)
# Send the whole output back so the zram / read-ahead tuning can be designed from real numbers.

MODE="$1"
say()  { echo "$*"; }
sect() { echo; echo "== $1 =="; }
rd()   { cat "$1" 2>/dev/null || echo "?"; }

say "Shadow Nexus Kernel memory/storage probe"
say "kernel: $(uname -r)   date: $(date '+%F %T')"

sect "RAM"
grep -E "^(MemTotal|MemFree|MemAvailable|Cached|SwapTotal|SwapFree|Zram|Shmem|Active\(file\)|Inactive\(file\)):" /proc/meminfo 2>/dev/null
say "swappiness          : $(rd /proc/sys/vm/swappiness)"
say "page-cluster        : $(rd /proc/sys/vm/page-cluster)"
say "vfs_cache_pressure  : $(rd /proc/sys/vm/vfs_cache_pressure)"
say "min_free_kbytes     : $(rd /proc/sys/vm/min_free_kbytes)"
say "watermark_scale     : $(rd /proc/sys/vm/watermark_scale_factor)"
say "extra_free_kbytes   : $(rd /proc/sys/vm/extra_free_kbytes)"

sect "Swap devices (/proc/swaps)"
cat /proc/swaps 2>/dev/null || say "?"

sect "zram"
for z in /sys/block/zram*; do
  [ -d "$z" ] || continue
  say "-- $(basename "$z")"
  say "disksize        : $(rd "$z/disksize") bytes"
  say "comp_algorithm  : $(rd "$z/comp_algorithm")"
  say "backing_dev     : $(rd "$z/backing_dev")"
  say "mem_limit       : $(rd "$z/mem_limit")"
  say "mm_stat         : $(rd "$z/mm_stat")"
  say "  (orig_data_size compr_data_size mem_used_total mem_limit mem_used_max same_pages pages_compacted huge_pages)"
  say "read_ahead_kb   : $(rd "$z/queue/read_ahead_kb")"
  say "stat            : $(rd "$z/stat")"
done
MM=$(cat /sys/block/zram0/mm_stat 2>/dev/null)
if [ -n "$MM" ]; then
  set -- $MM
  awk -v o="$1" -v c="$2" -v m="$3" 'BEGIN{ if (c>0) printf "compression ratio (orig/compressed): %.2f   RAM used by zram: %.0f MB   stored: %.0f MB\n", o/c, m/1048576, o/1048576 }'
fi
say "ZRAM config:"
zcat /proc/config.gz 2>/dev/null | grep -E "^CONFIG_(ZRAM|ZSMALLOC|CRYPTO_(LZ4|ZSTD|LZO)|SWAP|PSI|MEMCG_SWAP|INCREASE_MAXIMUM_SWAPPINESS)[A-Z_]*="
say "zram props:"
getprop 2>/dev/null | grep -iE "zram|swap|ram_plus|lmkd|low_ram|ro.config.low"
say "fstab zram lines:"
grep -hE "zram|swap" /vendor/etc/fstab.* /system/etc/fstab.* /fstab.* 2>/dev/null | head -10

sect "Storage (/data)"
DEV=$(awk '$2=="/data"{print $1}' /proc/mounts 2>/dev/null | head -1)
FS=$(awk '$2=="/data"{print $3}' /proc/mounts 2>/dev/null | head -1)
say "/data device    : ${DEV:-?}   fs: ${FS:-?}"
B=$(basename "${DEV:-x}")
N=/sys/class/block/$B
if [ -e "$N" ] && [ ! -e "$N/queue" ]; then N=$(dirname "$(readlink -f "$N")"); fi
say "queue node      : $N"
say "read_ahead_kb   : $(rd "$N/queue/read_ahead_kb")"
say "scheduler       : $(rd "$N/queue/scheduler")"
say "nr_requests     : $(rd "$N/queue/nr_requests")"
say "rotational      : $(rd "$N/queue/rotational")"
say "all read_ahead_kb values:"
for f in /sys/block/*/queue/read_ahead_kb; do [ -e "$f" ] && say "  $(echo "$f" | cut -d/ -f4): $(cat "$f")"; done
say "free space      : $(df -h /data 2>/dev/null | awk 'NR==2{print $2" total, "$3" used, "$4" free, "$5" used"}')"

sect "Pressure (PSI)"
for p in memory io cpu; do say "$p: $(rd /proc/pressure/$p | tr '\n' ' ')"; done

sect "Top memory users (swap)"
for f in /proc/[0-9]*/status; do
  awk '/^Name:/{n=$2} /^VmSwap:/{s=$2} END{if (s>20000) printf "%8d kB  %s\n", s, n}' "$f" 2>/dev/null
done | sort -rn | head -8

if [ "$MODE" = "bench" ]; then
  sect "Read-ahead benchmark (sequential read, cold cache)"
  [ "$(id -u)" = "0" ] || { say "needs root"; exit 1; }
  [ -w "$N/queue/read_ahead_kb" ] || { say "cannot write $N/queue/read_ahead_kb"; exit 1; }
  ORIG=$(cat "$N/queue/read_ahead_kb")
  T=/data/local/tmp/snk-bench.bin
  say "creating 256 MB test file..."
  dd if=/dev/urandom of="$T" bs=1M count=256 2>/dev/null
  sync
  for RA in 128 256 512 1024 2048; do
    echo "$RA" > "$N/queue/read_ahead_kb"
    for run in 1 2 3; do
      sync; echo 3 > /proc/sys/vm/drop_caches
      S=$(date +%s%N 2>/dev/null)
      dd if="$T" of=/dev/null bs=1M 2>/dev/null
      E=$(date +%s%N 2>/dev/null)
      awk -v s="$S" -v e="$E" -v ra="$RA" -v r="$run" 'BEGIN{ d=(e-s)/1e9; if (d>0) printf "read_ahead_kb=%-5d run %d: %.2f s  (%.0f MB/s)\n", ra, r, d, 256/d; else print "no ns clock" }'
    done
  done
  echo "$ORIG" > "$N/queue/read_ahead_kb"
  rm -f "$T"
  say "restored read_ahead_kb to $ORIG, temp file deleted"
  say "NOTE: sequential speed only. App launch and small random reads depend little on read-ahead."
fi

echo
say "done"
