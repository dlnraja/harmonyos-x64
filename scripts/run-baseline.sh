#!/bin/bash
# Baseline: boot community x86_64_virt prebuilt as-is (direct kernel boot, virtio-blk), headless.
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; IMG=$H/prebuilt/openharmony-qemu-x86_64-x86_64_virt-2in1/images; V=$H/vm; OUT=$H/tests/baseline
mkdir -p $OUT
ARGS="oemmode=rd loglevel=7 buildvariant=eng developer_mode=1 console=ttyS0,115200 sn=0123456789 init=/bin/init hardware=virt root=/dev/ram0 rw ip=dhcp ohos.boot.hardware=virt ohos.required_mount.system=/dev/block/vdb@/usr@ext4@ro,barrier=1@wait,required ohos.required_mount.vendor=/dev/block/vdc@/vendor@ext4@ro,barrier=1@wait,required ohos.required_mount.sys_prod=/dev/block/vdd@/sys_prod@ext4@rw,barrier=1@wait,required ohos.required_mount.chip_prod=/dev/block/vde@/chip_prod@ext4@rw,barrier=1@wait,required ohos.required_mount.data=/dev/block/vdf@/data@f2fs@nosuid,nodev,noatime,usrquota,grpquota,prjquota@wait,required,reservedsize=104857600"
exec qemu-system-x86_64 -machine q35 -accel tcg,thread=multi,tb-size=1024 -cpu max -smp 4 -m 4096 \
 -kernel $IMG/bzImage -initrd $IMG/ramdisk.img \
 -vga none -device virtio-gpu-pci,id=gpu0,xres=1280,yres=800 -display none -vnc 127.0.0.1:21 \
 -device virtio-tablet-pci -device virtio-keyboard-pci \
 -netdev user,id=net0,hostfwd=tcp::5555-:5555 -device virtio-net-pci,netdev=net0 \
 -drive if=none,file=$V/base-updater.qcow2,id=updater -device virtio-blk-pci,drive=updater,serial=updater \
 -drive if=none,file=$V/base-system.qcow2,id=system -device virtio-blk-pci,drive=system,serial=system \
 -drive if=none,file=$V/base-vendor.qcow2,id=vendor -device virtio-blk-pci,drive=vendor,serial=vendor \
 -drive if=none,file=$V/base-sys_prod.qcow2,id=sys_prod -device virtio-blk-pci,drive=sys_prod,serial=sys_prod \
 -drive if=none,file=$V/base-chip_prod.qcow2,id=chip_prod -device virtio-blk-pci,drive=chip_prod,serial=chip_prod \
 -drive if=none,file=$V/base-userdata.qcow2,id=userdata -device virtio-blk-pci,drive=userdata,serial=userdata \
 -serial file:$OUT/serial.log -qmp unix:/tmp/ohos-baseline.qmp,server,nowait -append "$ARGS"
