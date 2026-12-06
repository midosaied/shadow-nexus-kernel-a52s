# KernelSU-Next manager compatibility

The manager app and the driver inside the kernel talk through a versioned interface (**uapi**). The Home card of the manager shows both numbers:

- Kernel card: `Version: v3.4.0-legacy (33327-6)` -> the number after the dash (**6**) is the driver's uapi level.
- Manager row: `v3.4.2 (33355-5)` -> the number after the dash (**5**) is the manager's uapi level.

**Rule: the two numbers must be equal.** From the manager source (`Natives.isFullFeatured()` and `Home.kt`):

- manager uapi < driver uapi -> red/pink card "manager version N is too low, upgrade to version M" and the Superuser and Modules tabs are hidden (only Home and Settings remain).
- A manager that is too old can also fail to save app profiles: the driver rejects them (`Unsupported profile version` in `dmesg`).
- Root, `su` and installed modules (Zygisk Next, Vector) keep working; only the manager UI is limited.

## Observed on the tested device

| Driver (`ksun_ref`) | Driver uapi | Manager | Manager uapi | Result |
|---|---|---|---|---|
| `e5f5ec9` (2026-11-09, v3.4.0-legacy 33327) | 6 | v3.1.0-105 (33129) | 3 | Working, but app profile save fails (`Unsupported profile version: 3`) |
| `e5f5ec9` | 6 | v3.4.0 (33294-4) | 4 | Working, "manager too low" |
| `e5f5ec9` | 6 | v3.4.2 (33355-5) | 5 | Working, "manager too low", Superuser/Modules tabs hidden |
| `465490a` (2026-10-17, parent of the uapi 6 change) | 5 | v3.4.2 (33355-5) | 5 | **Working, no warning, Superuser/Modules tabs present, app profile saved.** Kernel card shows `33314-5` (verified on one device) |

Why uapi 6: commit `0b17f24` (2026-10-17, "module preinit") bumped the driver to 6 and no released manager had caught up at the time of writing. The default `ksun_ref` is therefore pinned to its parent `465490a` (uapi 5).

## Rules to keep it consistent

1. Before changing `ksun_ref`, read the new driver's `uapi/supercall.h` (`KERNEL_SU_UAPI_VERSION`) and make sure a released manager with that number exists.
2. The workflow enforces this: input `manager_uapi` (default `5`) fails the build if the driver differs. Set it to match the manager you run, or empty to skip the check.
3. `tools/check_uapi.sh <supercall.h> [expected]` does the same check by hand.
4. On v1.0.1 and older builds, **reboot once** after a manager update or reinstall: the Home card could stay on the red "Unsupported | Not integrated" card until the next boot (a driver bug). Builds with `manager_fix` (v1.0.2 and later, default on) re-register on their own; see [HOW-IT-WORKS.md](HOW-IT-WORKS.md).
5. Use the manager's "Main" build; do not take the driver from the `dev` branch (it depends on kprobes, which is not usable on this device).
6. Kernel bug fixes versus manager compatibility is a trade-off: `465490a` lacks the `legacy` fixes made after 2026-10-17 (for example SELinux policy locking, init.rc bind mounts, file reference balancing). Move to a newer `ksun_ref` when a manager release with the matching uapi exists, then re-run the ABI guard, boot test and `snk-check.sh`.
