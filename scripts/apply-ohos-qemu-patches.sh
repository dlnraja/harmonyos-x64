#!/bin/bash
# apply-ohos-qemu-patches.sh <OHOS_ROOT> <ohos-qemu checkout>
# Applies harmony-contrib/ohos-qemu patches/common/**.patch (paths are relative to the OHOS source root),
# same strategy as their build_standard_qemu_in_docker.sh: apply, else apply ignoring whitespace,
# else skip if already applied (reverse check), else record as failed. Prints a summary; exit 1 if any failed.
set -u
ROOT=$(readlink -f "$1"); Q=$(readlink -f "$2"); ok=0; skip=0; fail=0; FAILED=()
cd "$ROOT"
while IFS= read -r p; do
  if git apply --check "$p" 2>/dev/null; then git apply --whitespace=nowarn "$p"; ok=$((ok+1))
  elif git apply --check --ignore-space-change "$p" 2>/dev/null; then git apply --ignore-space-change --whitespace=nowarn "$p"; ok=$((ok+1))
  elif git apply --check --reverse "$p" 2>/dev/null || git apply --check --reverse --ignore-space-change "$p" 2>/dev/null; then skip=$((skip+1))
  else fail=$((fail+1)); FAILED+=("${p#$Q/}"); fi
done < <(find "$Q/patches/common" -name '*.patch' -not -path '*/legacy/*' | sort)
echo "ohos-qemu patches: applied=$ok already=$skip failed=$fail"
printf '  FAILED %s\n' "${FAILED[@]+"${FAILED[@]}"}"
[ $fail -eq 0 ]
