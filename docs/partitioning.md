# Partitionnement du disque installé (GPT)

| N° | Nom GPT | Taille | Type | Rôle |
|---|---|---|---|---|
| 1 | `bios_grub` | 1 MiB | EF02 | `core.img` GRUB pour boot BIOS sur GPT |
| 2 | `ESP` | 300 MiB | EF00 | FAT32 `OHOS_ESP`, GRUB UEFI + noyau + initramfs (attribut BIOS-bootable posé) |
| 3 | `updater` | 64 MiB | 8300 | réservé |
| 4 | `system` | taille de `system.img` + 256 MiB | 8300 | ext4, monté sur `/usr` |
| 5 | `vendor` | taille de `vendor.img` + 128 MiB | 8300 | ext4 |
| 6 | `sys_prod` | 64 MiB | 8300 | ext4 |
| 7 | `chip_prod` | 64 MiB | 8300 | ext4 |
| 8 | `userdata` | reste du disque | 8300 | f2fs, monté sur `/data` |

Les partitions sont retrouvées par **nom GPT** (PARTNAME) et attachées en `loop0..4` (system, vendor, sys_prod, chip_prod, userdata) ; `fstab.virt` pointe vers ces loops.
Vérification : `scripts/check-gpt.sh <disque|image>` (utilisé par les tests pour prouver que la GPT survit aux démarrages).
Noms de nœuds : `p<N>` pour `nvme*`/`mmcblk*`/`loop*`, sinon `<N>` simple.
