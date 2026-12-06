# Notices, licenses and source availability

## This repository

Own files (patches, scripts, workflow, docs, installer script): **GPL-2.0-only**, see [LICENSE](LICENSE). The logo and banner artwork were supplied by the project owner.

## What a release contains and where its source is

The flashable zip contains a compiled kernel image (`Image.gz`) plus the installer. Corresponding source for the kernel image:

- Kernel tree: `anhdat1024/android_kernel_samsung_sm7325`, branch `17.0`, commit `7a71935c393b24dbe23b3caf7eb37cdf64aa820b` (the commit used by the release; shown in the zip's `build-info.txt`). GPL-2.0.
- Our changes to it: the patches in [`patches/`](patches/), applied by the workflow.
- KernelSU-Next: fetched at the commit pinned by `ksun_ref` in `.github/workflows/build.yml`. GPL-2.0.
- Build configuration: the embedded kernel config is readable on a device via `/proc/config.gz`; the workflow shows every option it sets.
- Toolchain: Proton clang 13 (`kdrag0n/proton-clang`, commit pinned as `CLANG_SHA` in the workflow), fetched at build time. The installer bundles `magiskboot` and `busybox` from `osm0sis/AnyKernel3` at the commit pinned as `AK3_SHA`; both commits are listed in the zip's `build-info.txt`.

To rebuild, follow [docs/BUILDING.md](docs/BUILDING.md).

## Bundled third-party binaries

The installer bundles static binaries from the AnyKernel3 ecosystem so it can run inside a recovery:

| File | What | Licence (upstream) |
|---|---|---|
| `tools/busybox` | BusyBox | GPL-2.0 |
| `tools/magiskboot` | boot image tool from Magisk | GPL-3.0 |

They are separate programs distributed alongside the installer script, not linked into it. Upstream source: BusyBox (busybox.net) and Magisk (github.com/topjohnwu/Magisk). If you need the exact corresponding source for a binary in a release, open an issue.

## Optional Multi-Gen LRU patch

`patches/mglru-backport-5.4.patch` is derived from a squashed commit (`39289dde`) in the GPL-2.0 tree [ghost_kernel_a52s_5g](https://github.com/Astreele/ghost_kernel_a52s_5g), reduced to the kernel source files. Multi-Gen LRU itself was written by Yu Zhao and the upstream Linux contributors. It is research-only here and fails the ABI guard.

## Reference only

CrappyKernel was used only as a reference for the recovery-flashing experience; no code is taken from it.

## Trademarks

Samsung, Galaxy, Knox, Android, LineageOS and other names belong to their owners. This project is not affiliated with or endorsed by them.
