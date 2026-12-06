#!/bin/bash
# Sequential test matrix (TCG; KVM is broken on this box). Results in tests/<name>/
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; cd $H
run() { echo "===== $* ($(date +%T))"; "$@"; }
run scripts/test-install.sh t1-bios-virtio bios virtio
run scripts/test-boot.sh t1-bios-virtio bios virtio virtio 420
run scripts/test-boot.sh t1-bios-virtio uefi virtio std 420
run scripts/test-install.sh t2-uefi-ahci uefi ahci
run scripts/test-boot.sh t2-uefi-ahci uefi ahci virtio 420
run scripts/test-install.sh t3-uefi-nvme uefi nvme
run scripts/test-boot.sh t3-uefi-nvme uefi nvme std 420
run scripts/test-boot.sh t2-uefi-ahci bios ahci std 360
echo "===== matrix done ($(date +%T))"
