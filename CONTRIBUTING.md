# Contributing

Thanks for helping. A few rules keep the kernel safe to flash:

1. **One change at a time.** Every new kernel option or patch goes behind a workflow input that defaults to **off**, so the tested build never changes silently.
2. **The ABI guard must pass.** Prebuilt vendor modules depend on exported-symbol CRCs. If your change makes the guard fail, do not hide the new fields from `genksyms` to get a pass: that only hides the problem. See [docs/ABI-GUARD.md](docs/ABI-GUARD.md).
3. **Say what was tested.** State the device, ROM, build date and what you ran ([docs/TESTING.md](docs/TESTING.md)). Do not claim performance or battery gains without before/after numbers.
4. **Keep scripts POSIX `sh`** and LF line endings (the repo enforces LF through `.gitattributes`). Run all self-tests before opening a PR: `for t in tests/test_*.sh; do sh "$t" || break; done` (ABI guard, tuning module, uapi guard, installer smoke test).
5. **Scope:** SM-A528B only. No root-hiding, SUSFS, attestation or anti-cheat bypasses.

Bug reports: use the issue template and attach the output of `snk-check.sh`.
