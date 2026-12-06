# Troubleshooting

| Symptom | Likely cause | What to do |
|---|---|---|
| Bootloop right after flashing | Vendor module ABI mismatch (e.g. IFB / changed struct layout) | Restore backup boot; rebuild without the change; use the [ABI guard](ABI-GUARD.md) |
| Build: `implicit declaration of ksu_handle_*` | extern inside a disabled `#ifdef` | Use the provided patch unmodified |
| Link: `undefined symbol: path_umount` | Missing backport | Patch must include `fs/namespace.c` and `fs/internal.h` parts |
| Zygisk Next / Vector not running after reboot | Built with kprobes instead of manual hooks, or KSU modules disabled | Check `CONFIG_KSU_MANUAL_HOOK=y`; `su -c 'pidof zn-daemon'` (the process is `zn-daemon`, not `zn-daemon64`) |
| Manager shows red "Unsupported / Not integrated" but root works, after uninstalling/reinstalling the manager | Older builds (without `manager_fix`) cached the manager apk path before verifying it, so a reinstall that raced with the package scan stayed unregistered until reboot | Builds with `manager_fix` (default on, v1.0.2 and later) re-register on their own. On older builds: reboot once and reopen the manager. Check `su -c "/data/adb/ksud debug version"` answers |
| Pink card "manager version N is too low", Superuser/Modules tabs missing, or "Failed to update App Profile" (`dmesg`: `Unsupported profile version`) | Manager uapi is lower than the driver's uapi | Compare the numbers after the dash on the Home card and use a manager that matches; see [MANAGER-COMPAT.md](MANAGER-COMPAT.md). Check: `su -c "dmesg \| grep -i profile"` |
| Installer says device mismatch | Not an A528 | Do not flash |
| Installer prints "WRITE FAILED" or "VERIFY FAILED" | The write or the read-back check failed, so the boot partition may be damaged | **Do not reboot.** Flash your backup boot image (or the ROM's stock `boot.img`) from recovery, then retry |
| Installer prints "could not save a backup" | `/data` is not mounted or is encrypted in this recovery | The flash still proceeds. Make sure you have your own boot image or stock firmware before rebooting |
| Play Integrity fails / "Lock bootloader" message | Unlocked bootloader | Expected. Not solvable by the kernel, and not something this project supports bypassing |
| A game crashes at launch | Usually app-side detection or ROM issues | Test on stock boot first; if it crashes there too it is not the kernel |
| Phone did not boot for several minutes after flash | First boot after a repack can be slow | Wait; if still nothing, hold power + volume down into recovery and restore |

Useful logs: `dmesg`, `logcat -b crash`, `/data/local/tmp/shadownexus_tuning.log`.
