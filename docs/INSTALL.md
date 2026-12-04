# Install and restore

> Flashing a kernel can bootloop your phone. Make sure you can reach recovery/download mode and have a stock or known-good boot image.

## Before you start

- SM-A528B with unlocked bootloader and a custom recovery that can flash zips.
- Copy your current boot image somewhere safe (PC or cloud). From a root shell:

```sh
dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/my_boot_backup.img
```

## Download and verify

Download `ShadowNexus-A528B-<version>.zip` and `SHA256SUMS` from the Releases page, then check:

```powershell
# Windows PowerShell
Get-FileHash .\ShadowNexus-A528B-v1.0.1.zip -Algorithm SHA256
```
```sh
# Linux / Termux
sha256sum -c --ignore-missing SHA256SUMS
```
The hash must match the line in `SHA256SUMS`. A workflow artifact zip is itself the flashable zip (its content is the installer); do not unzip it again.

## Flash

1. Copy the zip to the phone.
2. Boot to recovery -> Install -> select the zip.
3. The installer prints the banner, checks the model, backs up boot to `/data/media/0/boot_backup_before_a52kernel.img`, writes, and verifies.
4. Reboot system.

## Verify

Best: run the health check from `tools/` (needs root):

```sh
su -c "sh /path/to/snk-check.sh"      # expect 0 FAIL
```
Or check by hand:

```sh
uname -r                      # 5.4.302-... with your build suffix
su -c 'ls /data/adb/modules'
su -c 'pidof zn-daemon'       # Zygisk Next daemon (process name is zn-daemon)
su -c 'sysctl net.ipv4.tcp_congestion_control'
su -c 'tc qdisc add dev lo root cake && tc qdisc del dev lo root'   # CAKE present
```

## Restore

From recovery (adb shell) or root shell:

```sh
dd if=/data/media/0/boot_backup_before_a52kernel.img of=/dev/block/bootdevice/by-name/boot
```

(or the path of your own backup). Or flash your ROM's original `boot.img` from recovery/fastboot.

## Tuning module (optional)

KernelSU-Next manager -> Modules -> Install from storage -> `ShadowNexus-Tuning-<version>.zip`, then reboot. If you previously installed the old `bossmido_tuning` module, remove it first. Log: `/data/local/tmp/shadownexus_tuning.log`.

## Updating

Flash a newer zip over the old one; the installer repacks whatever boot image is currently installed.
