#!/bin/sh
# self-test for tools/check_uapi.sh
set -u
D=$(cd "$(dirname "$0")/.." && pwd)
T=${TMPDIR:-/tmp}/snk-uapi.$$; mkdir -p "$T"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*"; exit 1; }
printf '// 6: x\n#define KERNEL_SU_UAPI_VERSION 6\n' > "$T/a.h"
printf 'static const __u32 KERNEL_SU_UAPI_VERSION = 5;\n' > "$T/b.h"
printf '#define SOMETHING 1\n' > "$T/c.h"
[ "$(sh "$D/tools/check_uapi.sh" "$T/a.h")" = "driver uapi: 6" ] || fail "define form"
[ "$(sh "$D/tools/check_uapi.sh" "$T/b.h")" = "driver uapi: 5" ] || fail "static const form"
sh "$D/tools/check_uapi.sh" "$T/a.h" 6 >/dev/null || fail "match should pass"
sh "$D/tools/check_uapi.sh" "$T/a.h" 5 >/dev/null 2>&1 && fail "mismatch should fail"
sh "$D/tools/check_uapi.sh" "$T/a.h" "" >/dev/null || fail "empty expected should skip"
sh "$D/tools/check_uapi.sh" "$T/c.h" >/dev/null 2>&1; [ $? -eq 2 ] || fail "missing define should exit 2"
sh "$D/tools/check_uapi.sh" "$T/none.h" >/dev/null 2>&1; [ $? -eq 2 ] || fail "missing file should exit 2"
# the pinned ksun_ref default must be a full 40-hex SHA
grep -A2 'ksun_ref:' "$D/.github/workflows/build.yml" | grep -qE 'default: "[0-9a-f]{40}"' || fail "ksun_ref default is not a 40-hex SHA"
# every patch the workflow applies to KernelSU-Next must exist
for p in $(grep -o 'patches/ksun-[a-z-]*\.patch' "$D/.github/workflows/build.yml" | sort -u); do
  [ -f "$D/$p" ] || fail "workflow references missing $p"
done
echo "ksun patch references: OK"
echo "check_uapi self-test: OK"
