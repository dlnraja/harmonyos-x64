#!/bin/bash
# New-kernel (generic PC config) matrix; two VM chains in parallel. ISO via env ISO.
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; cd $H; export ISO=$H/output/openharmony-x86_64-installer-pckernel.iso
run() { echo "===== $* ($(date +%T))"; "$@"; }
chainA() { run scripts/test-install.sh p1-uefi-ahci uefi ahci; run scripts/test-boot.sh p1-uefi-ahci uefi ahci std 480; run scripts/test-boot.sh p1-uefi-ahci bios ahci virtio 420; }
chainB() { run scripts/test-install.sh p2-uefi-nvme uefi nvme; run scripts/test-boot.sh p2-uefi-nvme uefi nvme virtio 420; run scripts/test-install.sh p3-bios-virtio bios virtio; run scripts/test-boot.sh p3-bios-virtio bios virtio std 480; }
chainA > tests/matrix-pck-A.log 2>&1 & chainB > tests/matrix-pck-B.log 2>&1 & wait
echo "===== pck matrix done ($(date +%T))"
