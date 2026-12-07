#!/bin/bash
# harmonyos-x64 F5/F6: compiler retry wrapper. Used as
#   - ccache prefix_command (/etc/ccache.conf)                      -> GN/ninja compiles via ccache
#   - CMAKE_C/CXX_COMPILER_LAUNCHER (exported by 03-build.sh)       -> nested cmake sub-builds
#     (LumeShaderCompiler / SPIRV-Tools-opt, libtiff, flatbuffers...) that call the prebuilt clang directly
# Re-runs a compiler invocation only when the tool itself crashes (SIGSEGV/SIGBUS/GPF, clang
# "PLEASE submit a bug report", "frontend command failed with exit code 13x"). Real compile errors
# pass through unchanged. Max retries: CLANG_RETRY_MAX (default 3). Log: ~/ohos-logs/clang-retry.log
if [ -n "${CLANG_RETRY_ACTIVE:-}" ]; then exec "$@"; fi   # never stack two retry layers
export CLANG_RETRY_ACTIVE=1
max=${CLANG_RETRY_MAX:-3}
n=0
err=$(mktemp "${TMPDIR:-/tmp}/clang-retry.XXXXXX")
while :; do
  "$@" 2>"$err"
  rc=$?
  if [ "$rc" -ne 0 ] && [ "$n" -lt "$max" ] && { [ "$rc" -ge 128 ] || \
     grep -qE "PLEASE submit a bug report|frontend command failed with exit code (13[0-9]|1[4-9][0-9])|Segmentation fault|Bus error|general protection|Illegal instruction|failed due to signal" "$err"; }; then
    n=$((n+1))
    out=$(printf '%s\n' "$@" | grep -A1 -x -- '-o' | tail -1)
    echo "[$(date '+%F %T')] tool crash rc=$rc, retry $n/$max: ${out:-$1}" >> "$HOME/ohos-logs/clang-retry.log" 2>/dev/null
    sleep $((2*n))
    continue
  fi
  cat "$err" >&2
  rm -f "$err"
  exit "$rc"
done
