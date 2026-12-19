# Changelog

## Unreleased (tuning module)

- `shadownexus_tuning`: read-ahead is now also written to the block device that holds `/data` (resolved from `/proc/mounts`; `dm-*` on encrypted phones). Before, only `sd*`/`mmcblk*` were touched, and on the tested device `/data` is `dm-44`, so reads of app data were not affected. Probe output from the device: `dm-44` and all `sd*` were at 128.
- New zram options (all off by default): `ZRAM_SIZE_PCT` (25-100 % of RAM), `ZRAM_MEM_LIMIT_PCT` (10-80 %, hard cap on RAM used by zram), existing `ZRAM_ALGO`. zram is now re-created **early** (right after the ROM enables it, before boot completes) instead of after boot, so the swap-in-use guard no longer skips it by default. After `reset` the current algorithm is re-applied, and if the new size cannot be set the old size is restored so the device never ends up without swap.
- Fix found on the first device run: busybox `swapon` has no `-p`, so after the zram re-create the swap stayed OFF while the log said "now ...". The module now tries `swapon -p` (busybox, then `/system/bin/swapon`), falls back to plain `swapon`, verifies that zram is in `/proc/swaps` and logs `swap ACTIVE` or a loud `ERROR swap still OFF`. Tests 12 and 13 cover it.
- Default `READ_AHEAD_KB` is now **1024** (was 512). Device benchmark (sequential, 256 MB, median of 3): 128 = 650 MB/s, 512 = 644 (no gain), 1024 = 737, 2048 = 832. Random reads were not measured, so 2048 is not the default.
- `tools/snk-mem-probe.sh`: read-only probe of RAM, swap, zram, `/data` device and PSI, plus an optional `bench` mode that measures sequential read speed for several read-ahead values and restores the original value.
- `tests/test_tuning.sh`: cases for the `/data` read-ahead, size and mem-limit percentages, out-of-range values, mem-limit too small, swap not present.

## v1.0.2

- **Manager re-registration fix** (`patches/ksun-manager-recrown-fix.patch`, input `manager_fix`, default on): the KernelSU-Next driver cached the manager apk path as soon as it saw `base.apk`, before verifying it. If the first package scan during a reinstall ran before the apk was complete, every later scan hit "manager apk path unchanged, skip search!" and the manager stayed unregistered ("Unsupported | Not integrated") until the next reboot. The path is now cached only after the manager is crowned, and a cached path is never trusted while no valid manager is registered. Verified on one device: uninstalling and reinstalling the manager no longer needs a reboot (v1.0.2-test build).
- Installer: a failed write no longer claims "Nothing was written to your boot partition" (it now says the partition may be damaged and not to reboot); a visible warning when no boot backup could be saved.
- Workflow hardening: inputs are validated before use (`ksun_ref` must be a full 40-char SHA), `curl -f` + `pipefail` for the KernelSU-Next setup script, Proton clang, AnyKernel3 (magiskboot/busybox) and the release action are pinned to commits and recorded in `build-info.txt`, `timeout-minutes`, `concurrency`, `fail_on_unmatched_files`, `test_check_uapi.sh` in the build self-tests.
- Checks workflow: new step that fetches the pinned KernelSU-Next commit and verifies its driver uapi equals the default `manager_uapi` and that the manager patch still applies, so a bad pin is caught on push instead of at the next build.
- `snk-check.sh`: warns on KernelSU app-profile errors in `dmesg` (manager older than driver); layout fix.
- `snk-net.sh` / docs: wrong `iputils` package hint replaced.
- New `tests/test_installer.sh` (stub-tool smoke test of the recovery installer: wrong device, success, missing backup, write failure, verify mismatch), run by both workflows. The installer got small test hooks (`WORK_OVERRIDE`, `BACKUP_DIRS`).
- New `.gitattributes` (LF for scripts/docs, `-text` for patches) — CONTRIBUTING already claimed it existed. Docs corrected: installer failure behaviour, FAQ example numbers, contributor test command.

## v1.0.1

- **Default `ksun_ref` moved from `e5f5ec9` (driver uapi 6) to `465490a` (uapi 5)** so the released manager v3.4.2 (33355-5) matches the driver. With uapi 6 the manager showed "manager version too low" and hid the Superuser/Modules tabs. Trade-off: later `legacy` fixes (2026-10-28 .. 2026-11-09) are not included. Verified on one device: boots, manager v3.4.2 shows Working with matching uapi (`33314-5` / `33355-5`), Superuser/Modules tabs present, App Profile saved for a module app, `snk-check.sh` 22 pass / 0 warn / 0 fail.
- New workflow input `manager_uapi` (default `5`) and `tools/check_uapi.sh`: the build fails if the driver's uapi differs from the manager's. Driver uapi is recorded in `build-info.txt` and the release notes. New self-test `tests/test_check_uapi.sh`, run by the Checks workflow.
- New [docs/MANAGER-COMPAT.md](docs/MANAGER-COMPAT.md); FAQ and troubleshooting rewritten around the uapi rule.
- `snk-check.sh` now verifies the KernelSU driver answers (`ksud debug version`).
- Docs: troubleshooting entry for the manager "Unsupported / Not integrated" card; FAQ on manager versions and the `legacy` vs `dev` driver lines.

## v1.0

First public release.

- KernelSU-Next (legacy branch) with **manual hooks** for Linux 5.4.302, plus a `path_umount` backport; Zygisk Next and Vector start automatically after a normal reboot.
- BBR + fq_codel defaults, CAKE, TTL/HL iptables targets, Samsung USB VID/PID option.
- Recovery-flashable zip: repacks your existing boot image, backs it up, verifies the write.
- ABI guard with a shipped baseline (13,940 exported symbols) taken from a booted build; CI checks pass with no differences.
- Kernel source and KernelSU-Next are pinned by commit (`kernel_commit`, `ksun_ref`).
- `shadownexus_tuning` module (read-ahead), verified on one device.
- Health-check and measurement scripts (`snk-check.sh`, `snk-net.sh`, `snk-battery.sh`).
- Branding: Shadow Nexus Kernel, SNK v1.0, codename OBSIDIAN.
- Research-only, off by default: `mglru` (fails the ABI guard), `wq_power_efficient`, `disable_userfaultfd`, `usb_extra`.
- Not included: IFB (breaks the vendor ABI), SUSFS / root hiding (out of scope).
