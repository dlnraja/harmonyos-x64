#!/bin/bash
# Waits for 02-sync.sh, ensures default+standard groups (harfbuzz etc.), applies PC kernel config, then builds.
# Records the REAL status in ~/ohos-logs/build.exit and BUILD_EXIT= in the log (OpenHarmony build.sh often exits 0 on error).
# Product: x86_64_virt (vendor/ohemu/qemu_x86_64_linux_full). Logs: ~/ohos-logs/build.log
set -u
ROOT=$HOME/ohos
LOG=$HOME/ohos-logs
mkdir -p "$LOG"
cd "$ROOT"
URL=${URL:-https://gitcode.com/openharmony/manifest.git}
TAG=${TAG:-OpenHarmony-v7.0-Release}

# drop the previous result at once so 05-wait-and-publish cannot pick up a stale build.exit
rm -f $LOG/build.exit
echo "[$(date)] 03-build waiting for SYNC_DONE" >> $LOG/build.log
until grep -q SYNC_DONE $LOG/sync.log 2>/dev/null; do sleep 120; done
if ! grep -q PREBUILTS_OK $LOG/sync.log; then
  echo "[$(date)] prebuilts not OK, not building" >> $LOG/build.log
  echo 1 > $LOG/build.exit
  exit 1
fi

# repo init -g ohos:standard alone dropped the default group, so components
# listed by the standard product (e.g. third_party/harfbuzz, ace_engine_lite) were missing.
if [ ! -d third_party/harfbuzz ] || [ ! -d foundation/arkui/ace_engine_lite ]; then
  echo "[$(date)] syncing default+standard groups (harfbuzz / ace_engine_lite missing)" >> $LOG/build.log
  repo init -u "$URL" -b "refs/tags/$TAG" --no-repo-verify -g default,ohos:standard >> $LOG/sync.log 2>&1
  repo sync -c -j8 --no-tags --optimized-fetch --force-sync >> $LOG/sync.log 2>&1
  repo forall -c 'git lfs pull' >> $LOG/lfs.log 2>&1 || true
  echo "[$(date)] GROUP_SYNC_DONE" >> $LOG/sync.log
fi
if [ ! -d third_party/harfbuzz ]; then
  echo "[$(date)] still missing third_party/harfbuzz after sync, aborting" >> $LOG/build.log
  echo 1 > $LOG/build.exit
  exit 1
fi

K=device/qemu/common/virt_full/kernel
[ -f $K/x86_64_virt_defconfig.orig ] || cp $K/x86_64_virt_defconfig $K/x86_64_virt_defconfig.orig
[ -f $K/build_kernel.sh.orig ] || cp $K/build_kernel.sh $K/build_kernel.sh.orig
cp $K/x86_64_virt_defconfig.orig $K/x86_64_virt_defconfig
{ echo
  echo "# ---- generic PC additions (harmony-iso pc_x86_64.fragment.config) ----"
  cat $HOME/hp-build/pc_x86_64.fragment.config
  echo "CONFIG_DRM_VGEM=y"
} >> $K/x86_64_virt_defconfig
cp $K/build_kernel.sh.orig $K/build_kernel.sh
sed -i -e '/CPU_SUP_AMD\$/s/^/true #pc# /' -e '/CPU_SUP_HYGON\$/s/^/true #pc# /' -e '/obj-\\\$(CONFIG_CPU_SUP_AMD)/s/^/true #pc# /' $K/build_kernel.sh
# F10: also force DEBUG_INFO off after olddefconfig (huge DWARF4 vmlinux.o broke ld/objcopy .debug_info relocs).
sed -i -e 's/--disable CPU_SUP_HYGON/--enable CPU_SUP_HYGON/' -e 's/--disable CPU_SUP_AMD/--enable CPU_SUP_AMD --enable DRM_VGEM --disable DEBUG_INFO_DWARF4 --disable DEBUG_INFO_DWARF5 --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT --enable DEBUG_INFO_NONE --disable DEBUG_INFO/' $K/build_kernel.sh
diff -u $K/build_kernel.sh.orig $K/build_kernel.sh >> $LOG/build.log || true

# 7.0 fixes: /bin/sh=bash (musl porting.sh) + drivers_peripheral_audio vendor_alsa_path feature
bash $HOME/hp-build/06-apply-fixes.sh >> $LOG/build.log 2>&1 || { echo "[$(date)] 06-apply-fixes failed" >> $LOG/build.log; echo 1 > $LOG/build.exit; exit 1; }

# preloader/build_configs are regenerated at each LOAD. out/sdk is kept (ccache + ninja incremental)
# unless 06 switched /bin/sh away from dash (outputs made under dash are suspect) or CLEAN_SDK=1.
rm -rf out/preloader out/x86_64_virt/build_configs || true
if [ -f $LOG/.clean-sdk-once ] || [ "${CLEAN_SDK:-0}" = 1 ]; then
  echo "[$(date)] cleaning out/sdk (generated with /bin/sh=dash)" >> $LOG/build.log
  rm -rf out/sdk && rm -f $LOG/.clean-sdk-once
fi

# F6: reliability under load (repeated clang/lld SIGSEGV/SIGBUS + one in-memory corrupted read on 7/12).
#  - HP_JOBS: product ninja parallelism (default 6; hb default is nproc+2 = 14). Change with HP_JOBS=N.
#  - NINJA_NESTED_JOBS: -j of nested ninja in LumeShaderCompiler/build.sh (patched by 06 F6, default 4).
#  - every nested cmake compile goes through clang-retry.sh (CMAKE_*_COMPILER_LAUNCHER).
HP_JOBS=${HP_JOBS:-6}
export NINJA_NESTED_JOBS=${NINJA_NESTED_JOBS:-4}
export CMAKE_C_COMPILER_LAUNCHER=$HOME/hp-build/clang-retry.sh
export CMAKE_CXX_COMPILER_LAUNCHER=$HOME/hp-build/clang-retry.sh
HP_BUILD_RETRIES=${HP_BUILD_RETRIES:-6}
# F8: ninja/hb report a child killed by a signal as 256-N (SIGSEGV 11 -> 245, SIGBUS 249, SIGABRT 250,
# SIGILL 252, SIGFPE 248, SIGKILL 247) or 128+N (139/135/134/132/136/137), often with no LLVM backtrace
# (e.g. gcc_solink_wrapper.py / ld.lld GPF at 17:12 on 7/12 -> "FAILED: [code=245]", "ret_code: 245").
SIG_CODES='245|247|248|249|250|252|132|134|135|136|137|139'
CRASH_RE="PLEASE submit a bug report|frontend command failed with exit code 1[3-9][0-9]|Segmentation fault|Bus error|general protection|SyntaxError: Invalid or unexpected token|FAILED: \\[code=($SIG_CODES)\\]|ret_code: ($SIG_CODES)\\b|Killed signal|terminated by signal|failed due to signal|unable to execute command: (Segmentation|Bus|Aborted|Illegal)"
echo "[$(date)] build start (HP_JOBS=$HP_JOBS NINJA_NESTED_JOBS=$NINJA_NESTED_JOBS retries=$HP_BUILD_RETRIES)" >> $LOG/build.log
rm -f $LOG/build.exit
ulimit -n 4096 || true
# F9c: some tools die without any message in the log (gn GPF at 20:22 on 7/12: "[GN] command failed",
# nothing else). Count new user-space GPF/segfault lines in the kernel log during a pass as a crash too.
dm_crashes() { sudo -n dmesg 2>/dev/null | grep -cE 'traps: .*general protection|segfault at' || true; }
set +e
dm0=$(dm_crashes)
./build.sh --product-name x86_64_virt --ccache --ninja-args=-j$HP_JOBS >> $LOG/build.log 2>&1
ec=$?
# F5/F6 (2nd layer): when a pass fails with a tool crash signature, re-run build.sh incrementally,
# up to HP_BUILD_RETRIES times. Errors of a retried pass are renamed so only the last pass counts.
last_start=$(grep -n "build start" $LOG/build.log | tail -1 | cut -d: -f1)
pass_start=$last_start
try=0
while [ "$try" -lt "$HP_BUILD_RETRIES" ] && \
      tail -n +$pass_start $LOG/build.log | grep -qE "=====build[[:space:]]+error=====" && \
      { tail -n +$pass_start $LOG/build.log | grep -qE "$CRASH_RE" || [ "$(dm_crashes)" -gt "${dm0:-0}" ]; }; do
  try=$((try+1))
  sed -i "${pass_start},\$ s/=====build[[:space:]]\+error=====/=====build error (retried)=====/" $LOG/build.log
  echo "[$(date)] tool crash detected: incremental re-run $try/$HP_BUILD_RETRIES of build.sh" >> $LOG/build.log
  echo "[$(date)] build retry $try" >> $LOG/build.log
  pass_start=$(grep -n "build retry $try" $LOG/build.log | tail -1 | cut -d: -f1)
  sleep 30
  dm0=$(dm_crashes)
  ./build.sh --product-name x86_64_virt --ccache --ninja-args=-j$HP_JOBS >> $LOG/build.log 2>&1
  ec=$?
done
set -e
# build.sh often returns 0 even on failure: believe the log and the images.
if grep -E "=====build[[:space:]]+error=====" $LOG/build.log | tail -1 | grep -q error; then
  # only count an error AFTER this run's "build start"
  last_start=$(grep -n "build start" $LOG/build.log | tail -1 | cut -d: -f1)
  if tail -n +$last_start $LOG/build.log | grep -qE "=====build[[:space:]]+error====="; then
    echo "[$(date)] build.sh exit=$ec but log contains build error" >> $LOG/build.log
    ec=1
  fi
fi
if [ "$ec" -eq 0 ] && ! ls out/*/packages/phone/images/system.img >/dev/null 2>&1; then
  echo "[$(date)] build.sh exit=0 but no system.img" >> $LOG/build.log
  ec=1
fi
echo "[$(date)] BUILD_EXIT=$ec" >> $LOG/build.log
ls -la out/*/packages/phone/images/ >> $LOG/build.log 2>&1 || true
echo "$ec" > $LOG/build.exit
exit $ec
