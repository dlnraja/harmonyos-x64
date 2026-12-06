#!/bin/bash
H=${H:-$(cd "$(dirname "$0")/.." && pwd)}; cd $H; export ISO=$H/output/openharmony-x86_64-installer-v2.iso
run() { echo "===== $* ($(date +%T))"; "$@"; }
chainA() { run scripts/test-install.sh v2a-uefi-ahci uefi ahci; run scripts/check-gpt.sh v2a-uefi-ahci
  run scripts/test-boot.sh v2a-uefi-ahci uefi ahci virtio 420; run scripts/check-gpt.sh v2a-uefi-ahci
  run scripts/test-boot.sh v2a-uefi-ahci uefi ahci std 420; run scripts/check-gpt.sh v2a-uefi-ahci; }
chainB() { run scripts/test-install.sh v2b-uefi-nvme uefi nvme; run scripts/check-gpt.sh v2b-uefi-nvme
  run scripts/test-boot.sh v2b-uefi-nvme uefi nvme virtio 420; run scripts/check-gpt.sh v2b-uefi-nvme
  run scripts/test-boot.sh v2b-uefi-nvme bios nvme virtio 420; run scripts/check-gpt.sh v2b-uefi-nvme; }
chainA > tests/matrix-v2-A.log 2>&1 & chainB > tests/matrix-v2-B.log 2>&1 & wait; echo "===== v2 done ($(date +%T))"
