#!/bin/bash
# diag-session.sh NAME FW CTRL GPU SECONDS : run-diag + event logger + screenshots every 30 s; stops early when guest pauses on reset/shutdown
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; N=$1; FW=$2; CTRL=$3; GPU=$4; S=${5:-720}; T=$H/tests/$N; TAG=diag-$FW-$CTRL-$GPU
sudo pkill -f "vm/$N.qcow2"; sleep 1
sudo -b bash -c "MEM=${MEM:-4096} $H/scripts/run-diag.sh $N $FW $CTRL $GPU 6 > $T/$TAG-qemu.out 2>&1"
sleep 1; sudo -b bash -c "python3 $H/scripts/qmp-events.py /tmp/ohos-$N-ev.qmp $T/$TAG-events.log"
Q="sudo timeout 10 python3 $H/scripts/qmp.py /tmp/ohos-$N.qmp"
t=0; while [ $t -lt $S ]; do sleep 30; t=$((t+30)); $Q screendump $T/$TAG-$(printf %03d $t).png gpu0 >/dev/null 2>&1
  if grep -qE '"event": "(SHUTDOWN|RESET|GUEST_PANICKED)"' $T/$TAG-events.log 2>/dev/null; then echo "event at ~${t}s"; sleep 5; $Q screendump $T/$TAG-after-event.png gpu0 >/dev/null 2>&1; break; fi
  grep -q "boot completed, uninstall" $T/$TAG-serial.log 2>/dev/null && echo "boot completed seen at ~${t}s"
done
echo "== $TAG stopped after ${t}s"; $Q hmp "info status" 2>&1 | tail -2
$Q quit >/dev/null 2>&1; sleep 2; sudo pkill -f "vm/$N.qcow2"; sudo pkill -f "qmp-events.py /tmp/ohos-$N-ev"; true
