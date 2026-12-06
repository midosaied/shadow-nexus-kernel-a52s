<div align="center">

<img src="assets/banner.png" alt="Shadow Nexus Kernel" width="100%">

# Shadow Nexus Kernel

**SNK v1.0.2 · Codename OBSIDIAN · by Shadow Engineering**

A KernelSU-Next ready Linux 5.4 kernel for the **Samsung Galaxy A52s 5G (`SM-A528B` / `a52sxq`)**,
with Zygisk Next + Vector working after a normal reboot, BBR/CAKE networking, TTL/HL tools and a recovery-flashable zip.

![License](https://img.shields.io/badge/license-GPL--2.0-red)
![Device](https://img.shields.io/badge/device-SM--A528B-lightgrey)
![Kernel](https://img.shields.io/badge/linux-5.4.302-blue)
![Root](https://img.shields.io/badge/root-KernelSU--Next-orange)

[English](README.md) · [العربية](README.ar.md) · [Releases](https://github.com/midosaied/shadow-nexus-kernel-a52s/releases) · [FAQ](docs/FAQ.md)

</div>

---

## Identity

| | |
|---|---|
| Brand | SHADOW NEXUS |
| Kernel | Shadow Nexus Kernel (SNK v1.0.2, codename OBSIDIAN) |
| Developer | Shadow Engineering |
| Repository | `shadow-nexus-kernel-a52s` |
| Flashable ZIP | `ShadowNexus-A528B-v1.0.2.zip` |

The banner slogans are branding, not measurements: the status table below says what is actually verified. The kernel release string (`uname -r`) is intentionally **not** renamed: vendor modules check it and would refuse to load.

## What is this?

A build recipe + patch set + CI workflow (not a fork of the whole kernel tree) that produces a flashable kernel for the Galaxy A52s 5G on a LineageOS-based ROM.

The problem it solves: with the usual KernelSU-Next **kprobes** hooking, boot-stage module execution did not work on this device/kernel, so Zygisk Next and Vector (Xposed) never started after a reboot. Building with **manual hooks** fixed it. Details: [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

## Highlights

| Feature | What you get |
|---|---|
| KernelSU-Next (legacy branch), **manual hooks** | Root manager works; modules run at boot; Zygisk Next daemon and Vector start automatically |
| BBR + fq_codel (default, `tweaks` input) | Congestion control and queue discipline defaults |
| CAKE qdisc | Available for tethering / hotspot shaping |
| `TTL` / `HL` iptables targets | Change TTL / hop-limit for tethering |
| Samsung USB VID/PID option | Maps the generic Google ADB/MTP IDs to Samsung's at UDC bind |
| ABI guard | CI refuses a build whose exported-symbol CRCs differ from a known-good baseline (protects prebuilt vendor modules) |
| Manager re-register fix | Uninstalling and reinstalling the KernelSU-Next manager registers it again without a reboot (`manager_fix`, see [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md)) |
| `shadownexus_tuning` module | Optional, best-effort runtime tuning (read-ahead) |
| Recovery installer | Repacks your **existing** boot image, backs it up first, verifies the write |
| Health-check and measurement scripts | `tools/snk-check.sh`, `snk-net.sh`, `snk-battery.sh` ([docs/TESTING.md](docs/TESTING.md)) |

## Status: what is verified and what is not

| Item | Status |
|---|---|
| Boot, KernelSU-Next manager, manual-hook symbols and live hook activity | Verified on one device |
| Zygisk Next + Vector start after a normal reboot | Verified on one device |
| Manager uninstall + reinstall without a reboot | Verified on one device with a v1.0.2-test build (`manager_fix`) |
| Manager/driver match (uapi) | Previous pin `e5f5ec9` (uapi 6) did **not** match released manager v3.4.2 (uapi 5): Superuser/Modules tabs hidden. New default pin `465490a` (uapi 5): booted, manager v3.4.2 shows Working with matching uapi (33314-5 / 33355-5), Superuser/Modules tabs present, app profile saved, `snk-check.sh` 22 pass / 0 warn / 0 fail. Verified on one device. See [docs/MANAGER-COMPAT.md](docs/MANAGER-COMPAT.md) |
| BBR default, CAKE / TTL / HL compiled in, Samsung VID/PID option | Verified on one device (config and runtime) |
| Recovery installer (backup, repack, verify) | Verified on one device |
| `snk-check.sh` health check | 23 pass / 0 warn / 0 fail with the v1.0.1 script on the v1.0.1 release build (the count changes as checks are added) |
| CI build | Ran successfully on GitHub Actions; the resulting build boots on the device |
| ABI baseline + guard | Baseline exported from a booted build; later CI runs passed with 0 changed / 0 removed / 0 added symbols |
| Tuning module | Verified on one device: read-ahead 128 -> 512 on `sda`-`sdf`, no errors. Swappiness / VFS pressure / zram options are empty by default and **untested** |
| Idle battery | One 80-minute screen-off test: drop below the battery counter's resolution (under about 1%). **One test, one device: not a benchmark** |
| Network speed / latency | **No claim.** A first measurement was dominated by an unstable link and is inconclusive |
| Multi-Gen LRU (`mglru` input) | **Research only: fails the ABI guard** (9,259 of 13,940 symbol CRCs change). Do not flash |
| Other devices, other ROMs, One UI | **Not supported, not tested** |
| Performance / battery improvements | **None claimed. Not measured.** |

## Supported

- Device: Samsung Galaxy A52s 5G, `SM-A528B` / `a52sxq`
- Kernel: Linux `5.4.302` (qgki / sm7325 source tree)
- ROM tested: Infinity-X (LineageOS-based, Android 17), bootloader unlocked

See [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

## Install (short version)

1. **Back up your current boot image** (the installer also does, but keep your own copy).
2. Download `ShadowNexus-A528B-v1.0.2.zip` and `SHA256SUMS` from [Releases](https://github.com/midosaied/shadow-nexus-kernel-a52s/releases) and check the checksum.
3. Reboot to a custom recovery, flash the zip, reboot.
4. Run the health check: `su -c "sh snk-check.sh"`.

Full steps, verification and restore: [docs/INSTALL.md](docs/INSTALL.md).

## Build it yourself

Fork this repo and run **Actions -> Build Shadow Nexus Kernel (a52sxq) -> Run workflow**. The kernel source and KernelSU-Next are pinned by commit. See [docs/BUILDING.md](docs/BUILDING.md).

## Documentation

- [How it works](docs/HOW-IT-WORKS.md): manual hooks, `path_umount`, VID/PID, why IFB and MGLRU are not enabled
- [Install / restore](docs/INSTALL.md)
- [Building](docs/BUILDING.md)
- [Testing and measuring](docs/TESTING.md)
- [Compatibility](docs/COMPATIBILITY.md)
- [FAQ](docs/FAQ.md)
- [Manager compatibility](docs/MANAGER-COMPAT.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [ABI guard](docs/ABI-GUARD.md)
- [Tuning module](docs/TUNING-MODULE.md)
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Notices and licenses](NOTICE.md)

## Known limitations

- **The KernelSU-Next driver is pinned to `465490a` (2026-10-17, uapi 5)** so that the released manager matches; later `legacy` fixes are not included until a manager with the newer uapi is released ([docs/MANAGER-COMPAT.md](docs/MANAGER-COMPAT.md)).
- **IFB is intentionally not enabled**: it changes `struct sk_buff` and breaks prebuilt vendor modules (bootloop).
- **No root hiding, no SUSFS, no attestation tricks.** The bootloader stays unlocked; Play Integrity strong/device verdicts and apps with strict anti-cheat will not pass. This project does not help bypass them.
- The Knox warranty bit is already tripped by unlocking and cannot be restored.
- Flashing a kernel can bootloop or brick a device. You do it at your own risk.

## Credits and licenses

Short version: Linux and KernelSU-Next are GPL-2.0, this repository's own files are GPL-2.0, and the installer bundles third-party binaries. Full list, source locations and the optional ghost-derived patch attribution: [NOTICE.md](NOTICE.md).

## Disclaimer

Provided as-is, with no warranty. Not affiliated with Samsung, LineageOS, or the KernelSU-Next project.
