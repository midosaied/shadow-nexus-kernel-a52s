# FAQ

**Will it work on another ROM or on One UI?**
Unknown. Only Infinity-X (Android 17) is tested. The installer keeps your ramdisk and vendor modules, so a ROM whose prebuilt modules match this kernel may work, but that is not verified. One UI is a different vendor stack: not supported. If you try another ROM, keep a boot backup and report the result with the output of `snk-check.sh` ([COMPATIBILITY.md](COMPATIBILITY.md)).

**Does it hide root or the unlocked bootloader / pass Play Integrity?**
No, and it will not. There is no SUSFS and no attestation or anti-cheat workaround. An unlocked bootloader fails hardware-backed attestation regardless of the kernel.

**Does it improve battery life or performance?**
No claim is made. One idle test on one device showed a drop under the battery counter's resolution (under about 1% in 80 minutes), which says the kernel does not hurt idle drain, not that it improves anything. Measure yourself with [TESTING.md](TESTING.md).

**Why are there no Multi-Gen LRU, IFB or other big features?**
They change core kernel structures. The phone's prebuilt vendor modules are checked against exported-symbol CRCs, so such a kernel makes them refuse to load (bootloop). IFB caused a real bootloop here; MGLRU fails the ABI guard with 9,259 changed CRCs. Other projects can ship them because they replace the vendor modules too; this project deliberately keeps yours. See [HOW-IT-WORKS.md](HOW-IT-WORKS.md).

**Why is `uname -r` still `5.4.302-qgki-g7a71935c393b-dirty`?**
Vendor modules check that string. Renaming it would stop them from loading. The `-dirty` suffix only means the source tree is patched.

**Do I need Zygisk Next / Vector?**
No. KernelSU-Next works without them. They are verified to start automatically on this kernel, which was the original goal.

**Do I need the tuning module?**
No, it is optional. By default it only raises block-device read-ahead to 1024 KB.

**How do I go back to the old kernel?**
Restore the boot backup (see [INSTALL.md](INSTALL.md)) or flash your ROM's original boot image.

**My Wi-Fi / data is slow after flashing. Is it the kernel?**
Very probably not: the kernel cannot fix the last-mile link. Compare with `snk-net.sh` or an `iperf3` test to a PC on the same Wi-Fi, on the old and new kernel.

**Can I build it for another device?**
The patches are written for this 5.4.302 tree, and the installer checks for an A528. Other devices need their own work and testing.

## Which KernelSU-Next manager should I use?

The one whose uapi number matches the driver: compare the number after the dash on the manager's Home card (for example kernel card `33314-5` vs manager row `33355-5`). A lower manager number shows "manager version too low" and hides the Superuser/Modules tabs. Details, observed combinations and the rules: [MANAGER-COMPAT.md](MANAGER-COMPAT.md).

- The default driver pin is `465490a` (uapi 5), built to match manager v3.4.2 (33355-5). The previous pin `e5f5ec9` was uapi 6, newer than any released manager.
- The "New version available" card in the manager is only a notice; it does not change the driver in the kernel.
- Do not take the driver from the `dev` branch: it depends on kprobes, which did not work on this device.
- "Mount system: Meta | Not installed" only means no metamodule is installed; it is not an error.
