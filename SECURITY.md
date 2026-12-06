# Security policy

## Scope

This project is a kernel build recipe and installer for one device. Security-relevant reports include: an installer that can write the wrong partition, a patch that weakens kernel protections beyond what KernelSU-Next requires, supply-chain problems in the workflow (unpinned downloads, unverified binaries; the KernelSU-Next driver, kernel source, Proton clang, AnyKernel3 binaries and the release action are pinned to commits), or anything that could harm a user's device or data.

## Reporting

Use GitHub's **Security -> Report a vulnerability** (private) on this repository. If that is not available, open an issue titled "Security: please contact me" **without** technical details, and a private channel will be arranged.

## What this project will not do

- No root-hiding, SUSFS, attestation or anti-cheat bypasses.
- No support for kernels flashed on devices other than SM-A528B.

## Supported versions

Only the latest release is supported.
