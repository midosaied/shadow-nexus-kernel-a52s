#!/bin/sh
# Shadow Nexus Kernel - KernelSU-Next driver/manager compatibility guard.
# usage: sh tools/check_uapi.sh <path/to/uapi/supercall.h> [expected_manager_uapi]
# Prints the driver's KERNEL_SU_UAPI_VERSION. If an expected manager uapi is given and differs,
# exits 1: the manager hides its Superuser/Modules tabs when the two numbers are not equal.
H=$1; EXP=$2
[ -f "$H" ] || { echo "check_uapi: header not found: $H" >&2; exit 2; }
V=$(sed -n 's/^[[:space:]]*#define[[:space:]]\{1,\}KERNEL_SU_UAPI_VERSION[[:space:]]\{1,\}\([0-9]\{1,\}\).*/\1/p; s/^[[:space:]]*static const __u32 KERNEL_SU_UAPI_VERSION[[:space:]]*=[[:space:]]*\([0-9]\{1,\}\).*/\1/p' "$H" | head -1)
[ -n "$V" ] || { echo "check_uapi: KERNEL_SU_UAPI_VERSION not found in $H" >&2; exit 2; }
echo "driver uapi: $V"
if [ -n "$EXP" ] && [ "$EXP" != "$V" ]; then
  echo "MISMATCH: driver uapi is $V but the manager you plan to use is uapi $EXP." >&2
  echo "The manager would hide Superuser/Modules and show 'manager version too low'. Pick a ksun_ref whose uapi is $EXP (or set manager_uapi empty to skip)." >&2
  exit 1
fi
exit 0
