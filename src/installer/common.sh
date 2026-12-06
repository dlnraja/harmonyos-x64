# Shared helpers for the OpenHarmony x86_64 installer/live initramfs (busybox ash)
export PATH=/inst/bin:/inst/sbin
LOG=/inst/install.log
msg() { echo "[ohos-iso] $*"; echo "[ohos-iso] $*" >> $LOG 2>/dev/null; [ -c /dev/ttyS0 ] && echo "[ohos-iso] $*" > /dev/ttyS0 2>/dev/null; }
die() { msg "ERROR: $*"; msg "Dropping to shell (type 'reboot -f' to restart)."; exec /inst/bin/sh; }
cmdline_get() { for w in $(cat /proc/cmdline); do case "$w" in "$1="*) echo "${w#*=}"; return 0;; esac; done; return 1; }

early_mounts() {
  [ -e /inst/bin/losetup ] || /inst/bin/busybox --install -s /inst/bin
  mkdir -p /proc /sys /dev /inst/iso /inst/rw /inst/mnt
  mount -t devtmpfs devtmpfs /dev
  mount -t proc proc /proc 2>/dev/null
  mount -t sysfs sysfs /sys 2>/dev/null
  mdev -s 2>/dev/null
}

# Hand PID 1 over to OpenHarmony init. OHOS MountBasicFs() skips mounting a tmpfs on /dev when
# "dev/null" already exists, and switch_root then loses every node ueventd created -> leave /dev EMPTY.
handoff_to_ohos() {
  umount /sys 2>/dev/null; umount /proc 2>/dev/null; umount -l /dev 2>/dev/null
  # from here on: NO "2>/dev/null" redirections (they would re-create /dev/null as a plain file)
  for f in /dev/* /dev/.[!.]*; do [ "$f" = /dev/console ] || rm -rf "$f"; done
  echo "[ohos-iso] handoff to OpenHarmony init: /dev = $(ls -A /dev | tr '\n' ' ')" > /dev/console
  exec /init "$@"
}

# Locate the medium carrying /ohos/OHOS_ISO_ID (CD, USB stick, any block dev)
find_iso() {
  i=0
  while [ $i -lt 30 ]; do
    for d in /dev/sr* /dev/sd* /dev/nvme*n* /dev/vd* /dev/hd* /dev/mmcblk*; do
      [ -b "$d" ] || continue
      if mount -t iso9660 -o ro "$d" /inst/iso 2>/dev/null || mount -o ro "$d" /inst/iso 2>/dev/null; then
        if [ -f /inst/iso/ohos/OHOS_ISO_ID ]; then ISO_DEV=$d; msg "Install medium found on $d"; return 0; fi
        umount /inst/iso 2>/dev/null
      fi
    done
    i=$((i+1)); sleep 1; mdev -s 2>/dev/null
  done
  return 1
}
