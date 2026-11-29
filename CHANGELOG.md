# Changelog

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
