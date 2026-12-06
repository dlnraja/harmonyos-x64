# Architecture

## Vue d'ensemble
```
ISO hybride (xorriso) ── BIOS : GRUB i386-pc (El Torito) ┐
                      └─ UEFI : GRUB x86_64-efi (ESP FAT) ┘→ menu GRUB
   /boot/grub/grub.cfg (src/grub/iso-grub.cfg.in)
   /ohos/bzImage + /ohos/initramfs (busybox, src/installer/*)
   /images/{system,vendor,sys_prod,chip_prod,...}.img  (images x86_64_virt OpenHarmony 7.0)
```
- **Base logicielle** : release communautaire `harmony-contrib/ohos-qemu v20261204`, asset `x86_64_virt-2in1.tar.gz` (SHA256 `036366455a1818cf88615aea8edcc8acaeb897d8c4c5cdbbd802c9a0af90e2e9`), noyau Linux 6.6.101 d'origine.
- **Construction** : `scripts/build-iso.sh <images_dir> <out.iso> [bzImage]` (dépend de `src/`).
- **Modifications apportées aux images** (par `debugfs`, sans reconstruire les images) :
  1. `vendor.img` : `/etc/fstab.virt` remplacé (`src/vendor-overlay/fstab.virt`) → partitions exposées comme `/dev/block/loop0..4`.
  2. `vendor.img` : `/bin/qemu-init-setup.sh` corrigé par `scripts/patch-qemu-init-setup.sh` (voir `diagnostics.md`).
- **Démarrage OHOS** : le script initramfs (`disk-init` / `live-init`) trouve les partitions par leur nom GPT, les attache en loop, puis passe `ohos.required_mount.*=/dev/block/loopN` au `init` d'OpenHarmony.
- **Graphisme** : la pile graphique OHOS exige `/dev/dri/renderD128` ; en pratique il faut virtio-gpu (ou un GPU avec nœud de rendu + Mesa), voir `diagnostics.md`.

## Noyau « PC générique » (en cours)
`kernel/pc_x86_64.fragment.config` (+ `kernel/build-kernel-pc.sh`) vise : AHCI/NVMe, USB/HID, i915, amdgpu, simpledrm, vgem, réseau courant, support CPU AMD. Le noyau compilé depuis gitee master 6.6.101 est **inutilisable** : incompatibilité ABI de l'ioctl `access_tokenid` avec l'espace utilisateur 7.0 (« magic fail, TYPE=84 » → `foundation` plante). Il faut le noyau exact de la release 7.0 (commit `14c77f15`), obtenu par `repo sync` sur le HP.
