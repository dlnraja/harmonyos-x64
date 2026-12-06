#!/bin/bash
# Build the OpenHarmony linux-6.6 kernel for generic x86_64 PCs + hypervisors.
# Mirrors device/qemu/common/virt_full/kernel/build_kernel.sh (HDF links, common_modules, device patches)
# but: keeps AMD/Hygon CPU support, merges pc_x86_64.fragment.config, builds with host gcc or clang.
# Usage: build-kernel-pc.sh <OHOS_SOURCE_ROOT> <OUT_DIR> [BASE_CONFIG] [OHOS_QEMU_PATCHES_DIR]
#   OHOS_SOURCE_ROOT needs: kernel/linux/linux-6.6 drivers/hdf_core third_party/bounds_checking_function
#                           third_party/FreeBSD/sys/dev/evdev kernel/linux/common_modules device/qemu vendor/ohemu
set -euo pipefail
SRC=$(readlink -f "${1:?OHOS source root}"); OUT=$(readlink -f -m "${2:?out dir}")
HERE=$(cd "$(dirname "$0")" && pwd)
BASE=$(readlink -f "${3:-$SRC/device/qemu/common/virt_full/kernel/x86_64_virt_defconfig}")
QPATCH=${4:+$(readlink -f "$4")}
KB=$OUT/kernel-obj; PATCHDIR=$SRC/device/qemu/common/virt_full/kernel/patch
export PRODUCT_PATH=vendor/ohemu/virt KERNEL_VERSION=x86_64_virt OUT_DIR=$OUT
JOBS=${JOBS:-$(nproc)}
echo "[*] copying kernel tree -> $KB"
rm -rf "$KB"; mkdir -p "$OUT"; cp -rL "$SRC/kernel/linux/linux-6.6" "$KB"; rm -rf "$KB/.git"
cd "$KB"
mkdir -p drivers/hdf
ln -sf "$SRC/drivers/hdf_core/adapter/khdf/linux" drivers/hdf/khdf
ln -sf "$SRC/drivers/hdf_core/framework" drivers/hdf/framework
ln -sf "$SRC/drivers/hdf_core/interfaces/inner_api" drivers/hdf/inner_api
ln -sf "$SRC/drivers/hdf_core/framework/include" include/hdf
cp -arfL "$SRC/third_party/bounds_checking_function" ./
cp -arfL "$SRC/third_party/FreeBSD/sys/dev/evdev" drivers/hdf/
cp include/linux/stdarg.h bounds_checking_function/include/
cp -arfL "$SRC/kernel/linux/common_modules/memory_security" fs/proc
cp -arfL "$SRC/kernel/linux/common_modules/code_sign" fs
cp -arfL "$SRC/kernel/linux/common_modules/dec" fs
for p in hdf virt x86_pfnmap_tracking drivers_staging_android virtio_gpu es1370 power pwm_free md_stop_writes; do
  # all-or-nothing except virt (big multi-file patch whose fs/kvm hunks are irrelevant/obsolete on newer 6.6 trees)
  if [ "$p" != virt ] && ! patch -p1 --forward -s --dry-run < "$PATCHDIR/$p.patch" > "$OUT/patch-$p.log" 2>&1; then
    echo "  patch $p: SKIPPED (does not apply cleanly; likely already upstream in this tree, see $OUT/patch-$p.log)"; continue; fi
  if patch -p1 --forward -s < "$PATCHDIR/$p.patch" > "$OUT/patch-$p.log" 2>&1; then echo "  patch $p: ok"; else echo "  patch $p: partial (see $OUT/patch-$p.log)"; fi
done
# virt.patch removes code_sign/dec from fs/Kconfig+Makefile; on trees where the hunk context differs, do it directly
# compat: common_modules master vs kernel 6.6.101 (missing implicit include)
grep -q "linux/fs.h" fs/code_sign/code_sign_misc.c || sed -i "s|#include <linux/module.h>|#include <linux/module.h>\n#include <linux/fs.h>|" fs/code_sign/code_sign_misc.c
# (virt.patch's fs/Kconfig hunk may not apply on newer trees; the shipped 7.0 kernel keeps SECURITY_CODE_SIGN=y, so leave fs/ as is)
# optional: ohos-qemu kernel fixes (access token ABI, binder, ...), paths are a/kernel/linux/linux-6.6/...
if [ -n "$QPATCH" ] && [ -d "$QPATCH/common/kernel/linux/linux_6_6" ]; then
  for f in $(ls "$QPATCH"/common/kernel/linux/linux_6_6/*/0*.patch | sort); do
    if patch -p4 --forward -s < "$f" >> "$OUT/patch-ohos-qemu.log" 2>&1; then echo "  ohos-qemu $(basename $(dirname $f))/$(basename $f): ok"; else echo "  ohos-qemu $(basename $f): FAILED"; fi
  done
fi
# compat: ohos-qemu access_tokenid patch (7.0 ABI) expects task_struct->user_id, absent in gitee master 6.6.101
grep -q "user_id;" include/linux/sched.h || sed -i '0,/^\tu64\t\t\t\tftoken;/s//\tu64\t\t\t\tftoken;\n\tu32\t\t\t\tuser_id;/' include/linux/sched.h
echo "[*] config: $BASE + pc_x86_64.fragment.config (AMD CPU support kept ON)"
cp "$BASE" .config
make ARCH=x86_64 olddefconfig >/dev/null
scripts/kconfig/merge_config.sh -m .config "$HERE/pc_x86_64.fragment.config" > "$OUT/merge_config.log" 2>&1
make ARCH=x86_64 olddefconfig >/dev/null
"$HERE/check-fragment.sh" .config > "$OUT/fragment-unmet.txt" || true
echo "    fragment options not satisfied after olddefconfig (deps missing): $(wc -l < "$OUT/fragment-unmet.txt")"
cp .config "$OUT/kernel.config"
echo "[*] make -j$JOBS bzImage modules"
export PRODUCT_PATH=${PRODUCT_PATH:-vendor/ohemu/virt}
make ARCH=x86_64 -j"$JOBS" KCFLAGS="-Wno-error=int-conversion -Wno-error=incompatible-pointer-types" ${KMAKE_EXTRA:-} bzImage modules > "$OUT/kbuild.log" 2>&1 || { tail -40 "$OUT/kbuild.log"; exit 1; }
cp arch/x86/boot/bzImage "$OUT/bzImage"
mkdir -p "$OUT/modules"; find . -name '*.ko' -exec cp {} "$OUT/modules/" \;
ls -la "$OUT/bzImage"; file "$OUT/bzImage"
