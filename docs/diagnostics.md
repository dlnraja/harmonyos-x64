# Diagnostics effectués (6 décembre 2026, heure de Paris)

## 1. Perte de données : le système reformatait tout le disque (corrigé en v2)
- Symptôme : après démarrage depuis un disque AHCI (`sdX`) ou NVMe, la GPT avait disparu (superbloc ext4 à l'offset 1024). Les disques virtio (`vdX`) n'étaient pas touchés.
- Cause : `vendor.img:/bin/qemu-init-setup.sh` (projet `ohos-qemu`), fonction `setup_external_storage` → `mount_external_block_dev` : monte `nvme0n1`, `mmcblk0` ou le premier `sd*` comme « stockage externe » et, si le montage échoue, exécute `mke2fs -t ext4 -F` sur le **disque entier**. Appelée depuis `/vendor/etc/init/qemu-regulatory.cfg` (pre-init, post-fs-data, boot), 5 tentatives.
- Correctif (`scripts/patch-qemu-init-setup.sh`, appliqué par `build-iso.sh`) : formatage automatique désactivé (`if false`), disques ayant déjà des partitions ignorés. Le build échoue si les motifs à patcher sont absents.
- Vérification : GPT intacte après installation + 2–3 démarrages sur disques AHCI et NVMe neufs (`tests-logs/matrix-v2*.log`, lignes `GPT-CHECK`).

## 2. Sans virtio-gpu : crash graphique
VGA standard / bochs / simpledrm n'offrent pas `/dev/dri/renderD128` → `foundation` plante (« critical service crashed ») → `init` déclenche un panic sysrq. Un lien `renderD128 → card0` (inclus, désactivable par `ohosiso.norendershim`) ne suffit pas. Noyau d'origine sans `DRM_VGEM` ni `BLK_DEV_DM`. **Non résolu** ; piste : noyau avec vgem + Mesa/pilotes (build HP).

## 3. Sorties silencieuses de VM en AHCI
Une VM isolée (6 vCPU, `-no-shutdown`, journal QMP, pvpanic, `-d cpu_reset`) atteint le bureau à ~510 s et reste active 12 min, sans événement SHUTDOWN/RESET/PANIC. Les sorties précédentes étaient dues à la contention CPU de deux VM TCG en parallèle (stalls RCU). Preuves : `tests-logs/v2a-uefi-ahci/`.

## 4. NVMe sous BIOS
SeaBIOS + q35 : au-delà de ~2,75 Go de RAM invitée, « Can not map memory bar over 4Gig » → disque NVMe non bootable. À 2048/2560 Mo : OK. Artefact QEMU/SeaBIOS (`tests-logs/v2b-uefi-nvme/seabios-nvme-debug*.log`). Sur PC réel, le boot NVMe en BIOS legacy dépend du firmware.

## 5. Noyau compilé depuis gitee master
Incompatibilité ABI `access_tokenid` avec l'espace utilisateur 7.0. Problèmes de build rencontrés : chemin relatif de config, `code_sign` sous GCC 14 (→ `-Wno-error=int-conversion -Wno-error=incompatible-pointer-types`), `PRODUCT_PATH`, champ `user_id` manquant dans `task_struct`, patches `x86_pfnmap_tracking`/`md_stop_writes` qui ne s'appliquent pas (ignorés).
