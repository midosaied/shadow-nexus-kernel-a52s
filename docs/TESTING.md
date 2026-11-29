# Testing and measuring

Nothing here makes a claim by itself. Every "better" must come from running the same test before and after.

## 1. Health check (after every flash)

```sh
su -c "sh snk-check.sh"
```
Prints PASS / WARN / FAIL for: kernel version, KernelSU-Next manual-hook symbols, daemons, module ABI errors in `dmesg`, TCP/BBR/CAKE, Wi-Fi interface, zram/read-ahead/governors, tuning-module log. Any FAIL: do not keep using the build; restore your boot backup.

It cannot test camera, audio, mobile data or fingerprint: check those by hand and reboot twice.

## 2. Network (Termux, no root)

```sh
pkg install curl iputils
sh snk-net.sh before     # on the old kernel
sh snk-net.sh after      # on the new kernel
```
Run each label 3 times and compare medians (results are appended to `~/snk-net-results.txt`). Compare: idle latency, **latency under load** (bufferbloat), packet loss, download speed. Test the same place, same time of day, same network.

## 3. Idle battery drain

```sh
su -c "sh snk-battery.sh start"     # unplugged, then screen off
# wait 60+ minutes without touching the phone
su -c "sh snk-battery.sh stop"      # prints mAh per hour
```
Same conditions every time (Wi-Fi/data state, apps, brightness). Repeat 3 times. Differences under roughly 5-10% are within noise.

## 4. Performance

Use the same app, cold start, 5 repetitions after a fresh reboot:
```sh
su -c "am force-stop <package>; am start -W -n <package>/<activity>" | grep -E "TotalTime|WaitTime"
```
Also watch memory pressure: `cat /proc/pressure/memory`.
