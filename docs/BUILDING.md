# Building

All building is done by GitHub Actions: `.github/workflows/build.yml`.

## Run it

1. Fork this repository.
2. **Actions -> Build Shadow Nexus Kernel (a52sxq) -> Run workflow**.
3. Fill the inputs (defaults are the tested configuration):

| Input | Default | Meaning |
|---|---|---|
| `version` | `v1.0.2` | Version string used in file names |
| `kernel_repo` / `kernel_branch` | LineageOS-based sm7325 tree | Kernel source to build |
| `kernel_commit` | pinned full SHA `7a71935c...` | Pins the kernel source to the commit the tested build used, so a later upstream push cannot silently change your build. Empty = branch tip |
| `ksun_ref` | pinned commit `465490a...` (driver uapi 5) | KernelSU-Next **full 40-char SHA** (branch names are rejected). setup.sh silently falls back to the default branch if the ref can't be checked out, so the workflow verifies the pin afterwards |
| `manager_uapi` | `5` | uapi level of the manager you run (number after the dash, e.g. `33355-5`). The build fails if the driver differs; empty skips. See [MANAGER-COMPAT.md](MANAGER-COMPAT.md) |
| `manager_fix` | `true` | Applies `patches/ksun-manager-recrown-fix.patch` to KernelSU-Next (re-register the manager after uninstall/reinstall without a reboot). The workflow checks the patch applies cleanly |
| `tweaks` | `true` | BBR + fq_codel default |
| `disable_userfaultfd` | `false` | Optional |
| `usb_extra` | `false` | Plain RNDIS + ECM |
| `wq_power_efficient` | `false` | **Experimental**, not in the tested build |
| `allow_abi_change` | `false` | Let the build pass even if the ABI guard fails (do not flash such a build blindly) |
| `publish_release` / `release_tag` | `false` | Publish a GitHub Release with the zips |

4. Download artifacts: the flashable kernel zip content, `ShadowNexus-Tuning-<ver>.zip`, `SHA256SUMS`, and `abi-files`.

## What the workflow does

validate inputs -> self-tests -> dependencies -> clone kernel -> cache Proton clang (pinned) -> apply patch -> add KernelSU-Next, verify pin and driver/manager uapi -> configure -> build -> ABI guard -> package -> upload (-> release).

On a compile failure the log prints the first errors with context.

## Notes

- The workflow ran successfully on GitHub's runners and the builds were booted on the tested device (v1.0, v1.0.1, v1.0.2-test).
- Inputs are validated before use. Third-party sources are pinned: Proton clang, AnyKernel3 (the installer's `magiskboot` and `busybox`) and the release action are fixed to commits, which `build-info.txt` records. Bump them deliberately (env `CLANG_SHA`, `AK3_SHA` in `build.yml`) and re-test the installer.
- The Checks workflow fetches the pinned KernelSU-Next commit and verifies that its uapi equals the default `manager_uapi` and that the manager patch applies.
- Your kernel source repo must be one you are allowed to build; this repo never pushes to it.
