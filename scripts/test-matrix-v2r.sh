#!/bin/bash
# round 2: second/third boots (reboot survival) with virtio-gpu, longer timeout
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; cd $H
run() { echo "===== $* ($(date +%T))"; "$@"; }
( run scripts/test-boot.sh v2a-uefi-ahci bios ahci virtio 600; run scripts/check-gpt.sh v2a-uefi-ahci ) > tests/matrix-v2r-A.log 2>&1 &
( run scripts/test-boot.sh v2b-uefi-nvme uefi nvme virtio 600; run scripts/check-gpt.sh v2b-uefi-nvme ) > tests/matrix-v2r-B.log 2>&1 &
wait; echo "===== v2r done ($(date +%T))"
