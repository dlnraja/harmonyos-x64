#!/bin/bash
# harmonyos-x64 F5: ccache prefix_command wrapper. Re-runs a compiler invocation when the compiler
# itself crashes (clang "PLEASE submit a bug report" / "frontend command failed ... exit code 13x").
# Real compile errors are passed through unchanged (no retry). Max retries: CLANG_RETRY_MAX (default 2).
# Log: ~/ohos-logs/clang-retry.log
max=${CLANG_RETRY_MAX:-2}
n=0
err=$(mktemp "${TMPDIR:-/tmp}/clang-retry.XXXXXX")
while :; do
  "$@" 2>"$err"
  rc=$?
  if [ "$rc" -ne 0 ] && [ "$n" -lt "$max" ] && \
     grep -qE "PLEASE submit a bug report|frontend command failed with exit code (13[0-9]|1[4-9][0-9])|Segmentation fault|Bus error" "$err"; then
    n=$((n+1))
    out=$(printf '%s\n' "$@" | grep -A1 -x -- '-o' | tail -1)
    echo "[$(date '+%F %T')] compiler crash rc=$rc, retry $n/$max: ${out:-?}" >> "$HOME/ohos-logs/clang-retry.log" 2>/dev/null
    sleep 2
    continue
  fi
  cat "$err" >&2
  rm -f "$err"
  exit "$rc"
done
