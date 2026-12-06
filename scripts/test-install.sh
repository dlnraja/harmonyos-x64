#!/bin/bash
# test-install.sh NAME FW CTRL : boot ISO, drive the installer via QMP sendkey, wait for completion, power off.
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; N=$1; FW=$2; CTRL=$3; T=$H/tests/$N
sudo pkill -f "vm/$N.qcow2" 2>/dev/null; sleep 1   # never run two VMs on one disk
rm -f $H/vm/$N.qcow2 $H/vm/$N.vars.fd; mkdir -p $T; sudo rm -f $T/serial-cd.log
sudo -b env ISO="${ISO:-$H/output/openharmony-x86_64-installer.iso}" bash -c "$H/scripts/run-vm.sh $N $FW $CTRL cd std > $T/qemu-cd.out 2>&1"
Q="sudo timeout 10 python3 $H/scripts/qmp.py /tmp/ohos-$N.qmp"
sleep 4; $Q screendump $T/01-firmware-or-grub.png gpu0 >/dev/null; sleep 4; $Q screendump $T/02-grub.png gpu0 >/dev/null
for i in $(seq 1 60); do grep -q "Install medium found" $T/serial-cd.log 2>/dev/null && break; sleep 2; done
sleep 3; $Q screendump $T/03-disklist.png gpu0 >/dev/null
$Q sendkey 1 >/dev/null; $Q sendkey ret >/dev/null; sleep 1
$Q sendkey shift y >/dev/null; $Q sendkey shift e >/dev/null; $Q sendkey shift s >/dev/null; $Q sendkey ret >/dev/null
for i in $(seq 1 120); do grep -qE "Installation finished|ERROR" $T/serial-cd.log && break; sleep 3; done
sleep 2; $Q screendump $T/04-install-done.png gpu0 >/dev/null
grep ohos-iso $T/serial-cd.log
$Q quit >/dev/null; sleep 2
sudo pkill -f "vm/$N.qcow2" 2>/dev/null; true
