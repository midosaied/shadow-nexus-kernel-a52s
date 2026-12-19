#!/system/bin/sh
# Shadow Nexus Tuning - runs once after boot. Conservative by design:
# only touches settings that have a value in tuning.conf, logs every change,
# and never aborts the boot (every step is best-effort).

MODDIR=${0%/*}
ROOT=${SHADOWNEXUS_ROOT:-}                      # test hook: prefix for /sys and /proc
CONF=${SHADOWNEXUS_CONF:-/data/adb/shadownexus/tuning.conf}
LOG=${SHADOWNEXUS_LOG:-/data/local/tmp/shadownexus_tuning.log}
WAIT=${SHADOWNEXUS_WAIT:-1}                     # set to 0 in tests

log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

# write_val <file> <value> : write only if the node exists; log old -> new
write_val() {
  f="$1"; v="$2"
  [ -n "$v" ] || return 0
  if [ ! -e "$f" ]; then log "skip  $f (missing)"; return 0; fi
  old=$(cat "$f" 2>/dev/null)
  if echo "$v" > "$f" 2>/dev/null; then log "ok    $f: $old -> $(cat "$f" 2>/dev/null)"; else log "fail  $f (could not write $v)"; fi
}

# swapon with a priority: busybox swapon has no -p (seen on a real device), toybox has. Try both, then
# plain swapon, and always report whether the zram swap really ended up active.
SYS_SWAPON=${SHADOWNEXUS_SYS_SWAPON:-/system/bin/swapon}
zram_swapon() {  # $1 = priority (may be empty)
  if [ -n "$1" ]; then
    swapon -p "$1" /dev/block/zram0 2>/dev/null && return 0
    [ -x "$SYS_SWAPON" ] && "$SYS_SWAPON" -p "$1" /dev/block/zram0 2>/dev/null && return 0
    log "zram: swapon -p not accepted, using plain swapon"
  fi
  swapon /dev/block/zram0 >>"$LOG" 2>&1
}

is_uint() { case "$1" in ''|*[!0-9]*) return 1;; *) return 0;; esac; }

: > "$LOG"
log "Shadow Nexus Tuning start (kernel $(uname -r))"

# defaults (used when no user config exists)
READ_AHEAD_KB=1024; SWAPPINESS=; VFS_CACHE_PRESSURE=; ZRAM_ALGO=; ZRAM_MAX_USED_MB=300
ZRAM_SIZE_PCT=; ZRAM_MEM_LIMIT_PCT=
if [ -f "$CONF" ]; then
  # shellcheck disable=SC1090
  . "$CONF"
  log "config: $CONF"
else
  log "config: none ($CONF) - using safe defaults"
fi

is_uint "$ZRAM_MAX_USED_MB" || { log "bad ZRAM_MAX_USED_MB='$ZRAM_MAX_USED_MB', using 300"; ZRAM_MAX_USED_MB=300; }

# ---- zram (runs EARLY: right after the ROM turned zram on, before apps fill it) ----
# Re-creating zram needs swapoff, which must page everything back into RAM. That is only
# safe while little is swapped out, so this step must not wait for boot_completed.
want_zram=0
[ -n "$ZRAM_ALGO" ] && want_zram=1
[ -n "$ZRAM_SIZE_PCT" ] && want_zram=1
[ -n "$ZRAM_MEM_LIMIT_PCT" ] && want_zram=1

if [ "$want_zram" = "1" ]; then
  Z="$ROOT/sys/block/zram0"
  case "$ZRAM_ALGO" in ''|lzo|lzo-rle|lz4|zstd) ;; *) log "zram: unsupported algo '$ZRAM_ALGO' ignored"; ZRAM_ALGO= ;; esac
  if [ -n "$ZRAM_SIZE_PCT" ]; then
    if is_uint "$ZRAM_SIZE_PCT" && [ "$ZRAM_SIZE_PCT" -ge 25 ] && [ "$ZRAM_SIZE_PCT" -le 100 ]; then :
    else log "zram: bad ZRAM_SIZE_PCT='$ZRAM_SIZE_PCT' (allowed 25-100) ignored"; ZRAM_SIZE_PCT=; fi
  fi
  if [ -n "$ZRAM_MEM_LIMIT_PCT" ]; then
    if is_uint "$ZRAM_MEM_LIMIT_PCT" && [ "$ZRAM_MEM_LIMIT_PCT" -ge 10 ] && [ "$ZRAM_MEM_LIMIT_PCT" -le 80 ]; then :
    else log "zram: bad ZRAM_MEM_LIMIT_PCT='$ZRAM_MEM_LIMIT_PCT' (allowed 10-80) ignored"; ZRAM_MEM_LIMIT_PCT=; fi
  fi
fi

if [ "$want_zram" = "1" ] && { [ -n "$ZRAM_ALGO" ] || [ -n "$ZRAM_SIZE_PCT" ] || [ -n "$ZRAM_MEM_LIMIT_PCT" ]; }; then
  # wait (up to 90 s) until the ROM has enabled zram swap
  i=0
  while ! grep -q zram0 "$ROOT/proc/swaps" 2>/dev/null && [ "$WAIT" = "1" ] && [ $i -lt 90 ]; do sleep 1; i=$((i+1)); done
  cur=$(sed -n 's/.*\[\(.*\)\].*/\1/p' "$Z/comp_algorithm" 2>/dev/null)
  avail=$(cat "$Z/comp_algorithm" 2>/dev/null)
  old_size=$(cat "$Z/disksize" 2>/dev/null)
  used_kb=$(awk '/zram0/ {print $4}' "$ROOT/proc/swaps" 2>/dev/null)
  [ -n "$used_kb" ] || used_kb=0
  prio=$(awk '/zram0/ {print $5}' "$ROOT/proc/swaps" 2>/dev/null)
  mem_kb=$(awk '/^MemTotal:/ {print $2}' "$ROOT/proc/meminfo" 2>/dev/null)
  new_algo=${ZRAM_ALGO:-$cur}
  new_size=$old_size
  if [ -n "$ZRAM_SIZE_PCT" ] && is_uint "$mem_kb"; then new_size=$((mem_kb * 1024 / 100 * ZRAM_SIZE_PCT)); fi
  limit=0
  if [ -n "$ZRAM_MEM_LIMIT_PCT" ] && is_uint "$mem_kb"; then limit=$((mem_kb * 1024 / 100 * ZRAM_MEM_LIMIT_PCT)); fi
  # a limit below what the data needs would make writes fail: keep it above the disksize / 4
  if [ "$limit" -gt 0 ] && [ "$limit" -lt $((new_size / 4)) ]; then log "zram: mem limit $limit too small for size $new_size, limit ignored"; limit=0; fi

  if [ ! -d "$Z" ]; then log "zram: $Z missing, skipped"
  elif ! grep -q zram0 "$ROOT/proc/swaps" 2>/dev/null; then log "zram: swap never appeared, skipped"
  elif ! echo "$avail" | grep -qw "$new_algo"; then log "zram: kernel does not offer $new_algo ($avail), skipped"
  elif [ "$new_algo" = "$cur" ] && [ "$new_size" = "$old_size" ] && [ "$limit" = 0 ]; then log "zram: already as requested, nothing to do"
  elif [ "$used_kb" -gt $((ZRAM_MAX_USED_MB*1024)) ]; then log "zram: ${used_kb}KB swap in use > ${ZRAM_MAX_USED_MB}MB, skipped to avoid stalls"
  else
    log "zram: $cur/$old_size -> $new_algo/$new_size mem_limit=$limit (prio ${prio:-default}, ${used_kb}KB in use)"
    if swapoff /dev/block/zram0 2>>"$LOG"; then
      echo 1 > "$Z/reset"
      echo "$new_algo" > "$Z/comp_algorithm" 2>>"$LOG" || log "zram: could not set algorithm"
      [ "$limit" -gt 0 ] && { echo "$limit" > "$Z/mem_limit" 2>>"$LOG" || log "zram: could not set mem_limit"; }
      if ! echo "$new_size" > "$Z/disksize" 2>>"$LOG"; then
        log "zram: could not set size $new_size, restoring $old_size"
        echo "$old_size" > "$Z/disksize" 2>>"$LOG"
      fi
      mkswap /dev/block/zram0 >>"$LOG" 2>&1
      zram_swapon "$prio"
      if grep -q zram0 "$ROOT/proc/swaps" 2>/dev/null; then
        log "zram: now $(cat "$Z/comp_algorithm") size $(cat "$Z/disksize"), swap ACTIVE"
      else
        log "zram: WARNING swap is NOT active after swapon, retrying"
        swapon /dev/block/zram0 >>"$LOG" 2>&1
        grep -q zram0 "$ROOT/proc/swaps" 2>/dev/null && log "zram: swap ACTIVE after retry" || log "zram: ERROR swap still OFF: run  swapon /dev/block/zram0"
      fi
    else
      log "zram: swapoff failed, left untouched"
    fi
  fi
fi

# wait for the system to finish booting (up to ~3 min)
if [ "$WAIT" = "1" ]; then
  i=0
  while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 90 ]; do sleep 2; i=$((i+1)); done
  sleep 20
fi

# ---- read-ahead: physical disks AND the device that holds /data (dm-* on encrypted phones) ----
if is_uint "$READ_AHEAD_KB"; then
  for q in "$ROOT"/sys/block/sd*/queue/read_ahead_kb "$ROOT"/sys/block/mmcblk*/queue/read_ahead_kb; do
    [ -e "$q" ] && write_val "$q" "$READ_AHEAD_KB"
  done
  ddev=$(awk '$2=="/data" {print $1}' "$ROOT/proc/mounts" 2>/dev/null | head -1)
  ddev=${ddev##*/}
  if [ -n "$ddev" ] && [ -e "$ROOT/sys/block/$ddev/queue/read_ahead_kb" ]; then
    write_val "$ROOT/sys/block/$ddev/queue/read_ahead_kb" "$READ_AHEAD_KB"
  else
    log "read-ahead: no block queue found for /data device '${ddev:-?}'"
  fi
elif [ -n "$READ_AHEAD_KB" ]; then log "bad READ_AHEAD_KB='$READ_AHEAD_KB' ignored"; fi

# ---- vm sysctls ----
if is_uint "$SWAPPINESS"; then write_val "$ROOT/proc/sys/vm/swappiness" "$SWAPPINESS"
elif [ -n "$SWAPPINESS" ]; then log "bad SWAPPINESS='$SWAPPINESS' ignored"; fi
if is_uint "$VFS_CACHE_PRESSURE"; then write_val "$ROOT/proc/sys/vm/vfs_cache_pressure" "$VFS_CACHE_PRESSURE"
elif [ -n "$VFS_CACHE_PRESSURE" ]; then log "bad VFS_CACHE_PRESSURE='$VFS_CACHE_PRESSURE' ignored"; fi

log "done"
exit 0
