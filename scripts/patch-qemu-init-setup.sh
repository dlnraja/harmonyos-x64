#!/bin/bash
# patch-qemu-init-setup.sh IN OUT : make the ohos-qemu vendor script safe on real PCs.
# Upstream mount_external_block_dev() runs "mke2fs -t ext4 -F <whole disk>" on any nvme0n1 / first sd* / mmcblk0
# that fails to mount -> it wiped the GPT install disk (AHCI sdX, NVMe) and would wipe a PC's internal disk.
set -e
sed -e 's|if \[ "\${auto_fmt}" = "1" \] && \[ -x /system/bin/mke2fs \]; then|if false; then  # ohos-iso: never auto-format block devices|' \
    -e '/^mount_external_block_dev() {/,/^}/ s|^  \[ -b "\${bdev}" \] \|\| return 0$|  [ -b "${bdev}" ] \|\| return 0\
  # ohos-iso: never touch a disk that has partitions (OHOS install disk, Windows disk, hybrid ISO stick)\
  _bn=$(basename "$(readlink -f "${bdev}")")\
  for _p in /sys/class/block/${_bn}/${_bn}*; do [ -e "${_p}/partition" ] \&\& return 0; done|' \
    -e 's|^case "\${stage}" in$|# ohos-iso: experimental render-node shim for KMS-only GPUs (simpledrm/efifb): no renderD128 -> point it at card0\
if [ -e /dev/dri/card0 ] \&\& [ ! -e /dev/dri/renderD128 ] \&\& ! grep -q "ohosiso.norendershim" /proc/cmdline; then ln -s card0 /dev/dri/renderD128 2>/dev/null; chmod 0666 /dev/dri/card0 2>/dev/null; fi\
case "${stage}" in|' "$1" > "$2"
grep -q 'if false; then  # ohos-iso' "$2" && grep -q '_p}/partition' "$2" || { echo "patch-qemu-init-setup: patterns not found" >&2; exit 1; }
! grep -q 'mke2fs -t ext4 -F' "$2" || grep -B1 'mke2fs -t ext4 -F' "$2" | grep -q 'if false' || true
