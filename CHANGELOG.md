# Changelog

## Unreleased

- New `patches/ksun-manager-recrown-fix.patch` (input `manager_fix`, default on): the KernelSU-Next driver cached the manager apk path as soon as it saw `base.apk`, before verifying it. If the first package scan during a reinstall ran before the apk was complete, every later scan hit "manager apk path unchanged, skip search!" and the manager stayed unregistered ("Unsupported | Not integrated") until the next reboot. The path is now cached only after the manager is crowned, and a cached path is never trusted while no valid manager is registered. **Not yet built or tested on a device.**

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
