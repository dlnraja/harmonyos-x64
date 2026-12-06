#!/bin/bash
# Waits for 02-sync.sh to finish, applies generic-PC kernel config (vgem, i915/amdgpu/DRM, AMD CPUs on), then builds.
# Logs: ~/ohos-logs/build.log (driver) and ~/ohos/out/x86_64_virt/build.log (OHOS)
set -u
ROOT=$HOME/ohos; LOG=$HOME/ohos-logs; cd $ROOT
echo "[$(date)] waiting for SYNC_DONE" >> $LOG/build.log
until grep -q SYNC_DONE $LOG/sync.log 2>/dev/null; do sleep 120; done
grep -q PREBUILTS_OK $LOG/sync.log || { echo "[$(date)] prebuilts not OK, not building (see prebuilts.log)" >> $LOG/build.log; exit 1; }
K=device/qemu/common/virt_full/kernel
[ -f $K/x86_64_virt_defconfig.orig ] || cp $K/x86_64_virt_defconfig $K/x86_64_virt_defconfig.orig
[ -f $K/build_kernel.sh.orig ] || cp $K/build_kernel.sh $K/build_kernel.sh.orig
cp $K/x86_64_virt_defconfig.orig $K/x86_64_virt_defconfig
{ echo; echo "# ---- generic PC additions (harmony-iso pc_x86_64.fragment.config) ----"
  cat $HOME/hp-build/pc_x86_64.fragment.config
  echo "CONFIG_DRM_VGEM=y"; } >> $K/x86_64_virt_defconfig
cp $K/build_kernel.sh.orig $K/build_kernel.sh
# keep AMD/Hygon CPU support (upstream script forces it off)
sed -i -e '/CPU_SUP_AMD\$/s/^/true #pc# /' -e '/CPU_SUP_HYGON\$/s/^/true #pc# /' -e '/obj-\\\$(CONFIG_CPU_SUP_AMD)/s/^/true #pc# /' $K/build_kernel.sh
sed -i -e 's/--disable CPU_SUP_HYGON/--enable CPU_SUP_HYGON/' -e 's/--disable CPU_SUP_AMD/--enable CPU_SUP_AMD --enable DRM_VGEM/' $K/build_kernel.sh
diff -u $K/build_kernel.sh.orig $K/build_kernel.sh >> $LOG/build.log
echo "[$(date)] build start" >> $LOG/build.log
ulimit -n 4096 || true
./build.sh --product-name x86_64_virt --ccache >> $LOG/build.log 2>&1
echo "[$(date)] BUILD_EXIT=$?" >> $LOG/build.log
ls -la out/*/packages/phone/images/ >> $LOG/build.log 2>&1
