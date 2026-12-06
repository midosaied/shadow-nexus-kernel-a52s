#!/system/bin/sh
# Shadow Nexus Kernel - idle battery drain test.
# Run as root:  su -c "sh snk-battery.sh start"   ... later ...   su -c "sh snk-battery.sh stop"
#
# Procedure (keep it identical for every kernel you compare):
#   1. Unplug the charger. Same Wi-Fi/mobile-data state, same apps, same brightness every time.
#   2. Run "start", turn the screen OFF, leave the phone alone for at least 60 minutes (2-3 hours is better).
#   3. Wake the screen and run "stop".
# Result = mAh drained per hour while idle. Compare the same test on the old and new kernel.
# A single run is noisy: repeat 3 times and compare the medians.

B=${SNK_BATT:-/sys/class/power_supply/battery}
S=${SNK_STATE:-/data/local/tmp/snk-battery.state}
now() { cat /proc/uptime 2>/dev/null | cut -d' ' -f1 | cut -d. -f1; }
cc()  { cat $B/charge_counter 2>/dev/null; }   # microamp-hours on most Qualcomm devices

case "$1" in
  start)
    st=$(cat $B/status 2>/dev/null)
    [ "$st" = "Discharging" ] || { echo "Battery status is '$st': unplug the charger first."; exit 1; }
    [ -n "$(cc)" ] || { echo "charge_counter not available on this device."; exit 1; }
    echo "$(now) $(cc) $(cat $B/capacity) $(uname -r)" > "$S"
    echo "Started at $(cat $B/capacity)%. Turn the screen off now and wait at least 60 minutes."
    ;;
  stop)
    [ -f "$S" ] || { echo "No start recorded. Run: sh $0 start"; exit 1; }
    set -- $(cat "$S"); t0=$1; c0=$2; p0=$3; k0=$4
    t1=$(now); c1=$(cc); p1=$(cat $B/capacity)
    dt=$((t1 - t0))
    st=$(cat $B/status 2>/dev/null)
    if [ "$c1" -ge "$c0" ] || [ "$p1" -gt "$p0" ]; then
      echo "INVALID: the battery level/charge went UP ($p0% -> $p1%). The charger was connected at some point."
      echo "Run 'start' again, keep the phone unplugged, and run 'stop' after 1-3 hours."
      rm -f "$S"; exit 1
    fi
    [ "$dt" -le 21600 ] || echo "WARNING: more than 6 hours elapsed; the phone was probably used in between."
    [ "$st" = "Discharging" ] || echo "WARNING: status is '$st' now (charger connected?)."
    [ "$dt" -ge 1800 ] || echo "WARNING: only $((dt/60)) min elapsed; results will be very noisy."
    awk -v dt="$dt" -v c0="$c0" -v c1="$c1" -v p0="$p0" -v p1="$p1" -v k="$(uname -r)" -v k0="$k0" 'BEGIN{
      h=dt/3600; d=(c0-c1)/1000;
      printf "Elapsed       : %.2f h\n", h;
      printf "Level         : %d%% -> %d%%\n", p0, p1;
      printf "Drained       : %.1f mAh  =>  %.1f mAh/hour idle\n", d, (h>0?d/h:0);
      if (k!=k0) printf "NOTE: kernel changed during the test (%s -> %s)\n", k0, k;
    }'
    echo "$(date '+%F %T') kernel=$(uname -r) elapsed_s=$dt drained_uAh=$((c0-c1))" >> /data/local/tmp/snk-battery-results.txt
    ;;
  *)
    echo "usage: sh $0 start|stop"; exit 2;;
esac
