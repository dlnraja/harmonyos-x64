# harmony-iso — status (2026-12-06, Europe/Paris)
ISO: output/openharmony-x86_64-installer.iso (2,436,812,800 bytes; hybrid BIOS+UEFI, El Torito + GPT/MBR, dd-able to USB)
Build: WORK=work/isostage scripts/build-iso.sh <images_dir> <out.iso> [bzImage]
Tests: scripts/test-matrix.sh -> tests/matrix.log, tests/<name>/*.png, serial-*.log (TCG only: KVM broken on box)
Kernel: kernel/build-kernel-pc.sh + kernel/pc_x86_64.fragment.config (generic PC, AMD on); sources via kernel/fetch-kernel-src.sh
  - inputs pinned to ohos-qemu 7.0 source lock; linux-6.6 = gitee master 6.6.101 (exact 14c77f15 unreachable)
  - GCC 14 needs KCFLAGS=-Wno-error=int-conversion (code_sign module); x86_pfnmap_tracking + md_stop_writes skipped (don't apply)
Workflows: .github/workflows/kernel-and-iso.yml (GitHub-hosted, free-disk tricks, split release assets <2GiB)
           .github/workflows/full-ohos-build-selfhosted.yml (runner labels self-hosted,linux,wsl2; ohos-qemu per-repo patches = TODO)
Upstream ref: upstream-ohos-qemu/ (harmony-contrib/ohos-qemu, MIT)

## 07:25 findings (Europe/Paris)
- DATA-LOSS BUG: when booted from AHCI (sdX) or NVMe disks, the running OpenHarmony system reformats the WHOLE disk as ext4
  (GPT gone; ext4 superblock at offset 1024 on p1/p2/t2 disks). virtio (vdX) disks untouched. Storage daemon probes
  the whole-disk node as an "external volume" (exFAT/F2FS probe at ~17s in serial logs). Do NOT boot on a PC with data disks.
- std VGA / no virtio-gpu: no /dev/dri/renderD128 -> graphics services fail -> "critical service crashed foundation" -> init sysrq panic.
- PC kernel (gitee master 6.6.101): access_tokenid ioctl ABI mismatch with 7.0 userspace ("magic fail, TYPE=84") -> foundation crash.
  Needs exact 7.0 kernel revision 14c77f15 (or port its access_tokenid driver).

## 07:35 wipe root cause + fix
- Culprit: vendor.img /bin/qemu-init-setup.sh (ohos-qemu), setup_external_storage() -> mount_external_block_dev():
  mounts /dev/nvme0n1, mmcblk0 or the first /dev/sd* as "external storage"; if mount fails it runs
  `/system/bin/mke2fs -t ext4 -F <whole disk>` (called from qemu-regulatory.cfg at post-fs-data and boot, retried 5x).
- Fix (scripts/patch-qemu-init-setup.sh, applied by build-iso.sh via debugfs): auto-format disabled (`if false`),
  and disks that have partitions are skipped entirely. Plus experimental renderD128 -> card0 shim for KMS-only GPUs
  (disable with kernel arg ohosiso.norendershim).
- New ISO: output/openharmony-x86_64-installer-v2.iso (original OHOS 6.6.101 kernel). Tests: tests/matrix-v2*.log
- 08:00 results: v2 ISO, GPT intact after install + 2-3 boots on fresh AHCI and NVMe disks (tests/matrix-v2*.log, GPT-CHECK lines).
  UEFI+NVMe+virtio-gpu 2nd boot -> desktop at 600s (tests/v2b-uefi-nvme/boot-uefi-nvme-virtio-600.png).
  AHCI+virtio-gpu boots: VM exits silently at ~150-210s (no panic in serial; cause unknown, heavy TCG contention, RCU stalls).
  std VGA: renderD128 shim makes the node exist but foundation still crashes -> graphics without virtio-gpu still unsolved.

## 08:30 diagnostics
- Isolated AHCI boot (v2 ISO, UEFI + virtio-gpu, 6 vCPU, -no-reboot -no-shutdown, QMP event log, pvpanic, -d cpu_reset):
  desktop at ~510 s, ran 720 s, VM status running, no SHUTDOWN/RESET/GUEST_PANICKED events, CPU-reset count frozen at 47
  (boot-time AP resets only), GPT intact. => earlier silent exits = host CPU contention artefact (RCU stalls), not a guest bug.
  EFI pstore (OVMF vars) only holds a dump from the 07:43 CET std-VGA sysrq panic; nothing from the silent exits.
- SeaBIOS + NVMe "could not read the boot disk": QEMU/SeaBIOS artefact. With guest RAM above the q35 low-memory limit
  (>= ~2.75 GB), SeaBIOS logs "Can not map memory bar over 4Gig" and skips the NVMe 64-bit BAR. -m 2048/2560 boots fine.
  (Real legacy-BIOS PCs: NVMe boot under CSM is firmware-dependent; many cannot boot NVMe in legacy mode at all.)
- Scripts: scripts/run-diag.sh, scripts/diag-session.sh, scripts/qmp-events.py, scripts/check-gpt.sh
