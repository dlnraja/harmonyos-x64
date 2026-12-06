#!/bin/bash
# run-vm.sh NAME FW(bios|uefi) CTRL(virtio|ahci|nvme|ide) MODE(cd|disk) [GPU(virtio|std|vmware|cirrus|qxl)] [MEM]
# Disk image: vm/NAME.qcow2 (created 32G if missing). ISO: output/openharmony-x86_64-installer.iso
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; N=$1; FW=$2; CTRL=$3; MODE=$4; GPU=${5:-std}; MEM=${6:-4096}
OUTD=$H/tests/$N; mkdir -p $OUTD; D=$H/vm/$N.qcow2
[ -f $D ] || qemu-img create -q -f qcow2 $D 32G
case $FW in
  uefi) cp -n /usr/share/OVMF/OVMF_VARS_4M.fd $H/vm/$N.vars.fd 2>/dev/null
        FWARGS="-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file=$H/vm/$N.vars.fd";;
  *) FWARGS="";;
esac
case $CTRL in
  virtio) DISK="-drive if=none,id=hd0,file=$D -device virtio-blk-pci,drive=hd0,bootindex=2";;
  ahci)   DISK="-drive if=none,id=hd0,file=$D -device ide-hd,drive=hd0,bus=ide.0,bootindex=2";;   # q35 ICH9 AHCI
  nvme)   DISK="-drive if=none,id=hd0,file=$D -device nvme,drive=hd0,serial=ohosnvme0,bootindex=2";;
esac
CD="-drive if=none,id=cd0,media=cdrom,readonly=on,file=${ISO:-$H/output/openharmony-x86_64-installer.iso} -device ide-cd,drive=cd0,bus=ide.1,bootindex=1"
[ "$MODE" = disk ] && CD=""
case $GPU in
  virtio) G="-vga none -device virtio-gpu-pci,id=gpu0,xres=1280,yres=800";;
  std) G="-vga none -device VGA,id=gpu0,vgamem_mb=32";;
  vmware) G="-vga none -device vmware-svga,id=gpu0";;
  cirrus) G="-vga none -device cirrus-vga,id=gpu0";;
  qxl) G="-vga none -device qxl-vga,id=gpu0";;
esac
exec qemu-system-x86_64 -machine q35 -accel tcg,thread=multi,tb-size=1024 -cpu max -smp 4 -m $MEM $FWARGS \
  $DISK $CD $G -display none -vnc unix:/tmp/ohos-$N.vnc \
  -device qemu-xhci,id=xhci -device usb-kbd -device usb-tablet \
  -netdev user,id=n0 -device e1000e,netdev=n0 \
  -serial file:$OUTD/serial-$MODE.log -qmp unix:/tmp/ohos-$N.qmp,server,nowait -no-reboot
