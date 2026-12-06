#!/bin/bash
# Shallow-fetch the exact revisions used by the ohos-qemu x86_64_virt v20261204 kernel
set -u
DEST=${1:-$PWD}; mkdir -p "$DEST"; cd "$DEST"
fetch() { # name path rev [tag]
  mkdir -p "$2"; cd "$2"; [ -d .git ] || git init -q; git remote add origin https://github.com/openharmony/$1.git 2>/dev/null
  if git fetch -q --depth 1 origin "$3" 2>/dev/null; then git checkout -q FETCH_HEAD && echo "OK $1 $3"
  elif [ -n "${4:-}" ] && git fetch -q --depth 1 origin "refs/tags/$4:refs/tags/$4"; then git checkout -q "$4" && echo "OK(tag) $1 $4 ($(git rev-parse HEAD))"
  else echo "FAIL $1"; fi; cd - >/dev/null; }
fetch device_qemu device/qemu b017aee8e2dfc97e45aeb508facc1527c3d06f4b
fetch vendor_ohemu vendor/ohemu b56c5a95ec590543691278b85afe9fe228744163
fetch drivers_hdf_core drivers/hdf_core 6abd61d562bf683f7fe02667401891a1d3f65149
fetch kernel_linux_build kernel/linux/build 84d533f5b11e7efbc8285ed33ea4d8ebb27bd860
fetch kernel_linux_common_modules kernel/linux/common_modules b76d914d0f09fa3d4abfa124048c56fa150b57e3
fetch kernel_linux_config kernel/linux/config 2f85a471bee806afe8bd71e923c992a2f54b603a
fetch kernel_linux_patches kernel/linux/patches 4a74180ee538b08acc8f1bc7f13649ceb82ed51f
fetch third_party_bounds_checking_function third_party/bounds_checking_function 61baa7a3eb9347efca58397d1d0504faa96d79f0
fetch third_party_FreeBSD third_party/FreeBSD 74f76933ab3dc7a4ce27aa44d3335f7c42d19c3a
# kernel 6.6: exact 7.0 revision 14c77f15 is not reachable on github/gitee from CI; fall back to gitee master (6.6.101)
mkdir -p kernel/linux
if [ ! -d kernel/linux/linux-6.6/.git ]; then
  git clone -q --depth 1 https://github.com/openharmony/kernel_linux_6.6.git kernel/linux/linux-6.6 2>/dev/null && [ -f kernel/linux/linux-6.6/Makefile ] \
  || { rm -rf kernel/linux/linux-6.6; git clone -q --depth 1 https://gitee.com/openharmony/kernel_linux_6.6.git kernel/linux/linux-6.6; }
fi
echo "kernel: $(git -C kernel/linux/linux-6.6 log --oneline -1)"
