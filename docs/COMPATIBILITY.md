# Compatibility

## Tested

| Device | ROM | Android | Build | Result |
|---|---|---|---|---|
| Galaxy A52s 5G (SM-A528B) | Infinity-X (LineageOS-based) | 17 | v1.0 (built 2026-11-22; kernel commit `7a71935c3`) | Works. `snk-check.sh`: 22 pass / 0 warn / 0 fail |

## Not supported

- Any other device or model.
- Samsung One UI firmware.
- Kernels with a different vendor-module set than the one this kernel was built against.

## Adding your result

If you tried another ROM, open an issue (use the bug template or title it "Compatibility report") with:

1. ROM name and Android version.
2. The zip you flashed.
3. Full output of `su -c "sh snk-check.sh"`.
4. Whether Wi-Fi, mobile data, camera, audio, fingerprint and a second reboot work.

Only results with that information are added to the table above.

## How to try safely

1. Back up your boot image and make sure you can reach recovery.
2. Flash the zip, reboot, run the health check.
3. If `snk-check.sh` shows any FAIL, or Wi-Fi/camera is missing, restore the backup.
