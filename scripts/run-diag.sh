#!/bin/bash
# run-diag.sh NAME FW CTRL GPU SMP : boot installed disk with -no-reboot -no-shutdown (guest stays paused on reset/shutdown),
# QMP event log, pvpanic, cpu_reset/guest_errors log. Outputs in tests/NAME/diag-*
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; N=$1; FW=$2; CTRL=$3; GPU=$4; SMP=${5:-6}; MEM=${MEM:-4096}; T=$H/tests/$N; D=$H/vm/$N.qcow2; TAG=diag-$FW-$CTRL-$GPU
case $FW in uefi) FWARGS="-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd -drive if=pflash,format=raw,file=$H/vm/$N.vars.fd";; *) FWARGS="";; esac
case $CTRL in
  ahci) DISK="-drive if=none,id=hd0,file=$D -device ide-hd,drive=hd0,bus=ide.0,bootindex=2";;
  nvme) DISK="-drive if=none,id=hd0,file=$D -device nvme,drive=hd0,serial=ohosnvme0,bootindex=2";;
  virtio) DISK="-drive if=none,id=hd0,file=$D -device virtio-blk-pci,drive=hd0,bootindex=2";;
esac
case $GPU in virtio) G="-vga none -device virtio-gpu-pci,id=gpu0,xres=1280,yres=800";; *) G="-vga none -device VGA,id=gpu0,vgamem_mb=32";; esac
rm -f $T/$TAG-*
exec qemu-system-x86_64 -machine q35 -accel tcg,thread=multi,tb-size=1024 -cpu max -smp $SMP -m $MEM $FWARGS $DISK $G \
  -display none -vnc unix:/tmp/ohos-$N.vnc -device qemu-xhci,id=xhci -device usb-kbd -device usb-tablet \
  -netdev user,id=n0 -device e1000e,netdev=n0 -device pvpanic -chardev file,id=sb,path=$T/$TAG-seabios.log -device isa-debugcon,iobase=0x402,chardev=sb \
  -serial file:$T/$TAG-serial.log -qmp unix:/tmp/ohos-$N.qmp,server,nowait -qmp unix:/tmp/ohos-$N-ev.qmp,server,nowait \
  -d cpu_reset,guest_errors,unimp -D $T/$TAG-qemu-debug.log -no-reboot -no-shutdown
