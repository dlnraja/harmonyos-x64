#!/bin/bash
# test-boot.sh NAME FW CTRL GPU [SECONDS] : boot the installed disk, collect screenshots + serial log.
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; N=$1; FW=$2; CTRL=$3; GPU=$4; S=${5:-420}; T=$H/tests/$N; TAG=$FW-$CTRL-$GPU
sudo pkill -f "vm/$N.qcow2" 2>/dev/null; sleep 1   # never run two VMs on one disk
sudo rm -f $T/serial-disk.log
sudo -b bash -c "$H/scripts/run-vm.sh $N $FW $CTRL disk $GPU > $T/qemu-disk.out 2>&1"
Q="sudo timeout 10 python3 $H/scripts/qmp.py /tmp/ohos-$N.qmp"
sleep 3; $Q screendump $T/boot-$TAG-00-grub.png gpu0 >/dev/null
t=0; while [ $t -lt $S ]; do sleep 30; t=$((t+30)); $Q screendump $T/boot-$TAG-$(printf %03d $t).png gpu0 >/dev/null
  pgrep -f "vm/$N.qcow2" >/dev/null || { echo "!! VM exited (guest reboot/poweroff with -no-reboot, or crash) before ${t}s"; break; }
  grep -q "boot completed, uninstall" $T/serial-disk.log && { sleep 30; $Q sendkey spc >/dev/null; sleep 30; $Q screendump $T/boot-$TAG-final.png gpu0 >/dev/null; break; }
done
$Q screendump $T/boot-$TAG-final.png gpu0 >/dev/null
sudo cp $T/serial-disk.log $T/serial-disk-$TAG.log; sudo chown box $T/*.log
echo "== $TAG after ${t}s"; grep -E "ohos-iso|Mount .*(succe|fail)|required.*fail|Kernel panic|boot completed, uninstall" $T/serial-disk.log | cut -c1-200 | head -20
$Q quit >/dev/null; sleep 2
sudo pkill -f "vm/$N.qcow2" 2>/dev/null; true
