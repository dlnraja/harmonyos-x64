# Installateur

Entrées GRUB (`src/grub/iso-grub.cfg.in`) :
1. **Install OpenHarmony to disk (ERASES the selected disk)**
2. Try live (RAM, rien écrit sur disque) ; 3. Live mode VM (`ip=dhcp`, pour `hdc` sous QEMU user-net)
4. Rescue shell ; UEFI firmware settings ; Reboot ; Power off.

Fonctionnement de `src/installer/install-init` :
- liste les disques ≥ 8 GiB (hors périphériques amovibles de taille 0) ;
- demande le disque cible puis **« Type YES to erase … »** (sauf `ohosiso.auto=1` + `ohosiso.target=/dev/...`, réservé aux tests automatisés) ;
- partitionne (`sgdisk --zap-all` puis création), copie les images (`dd`), crée l'ESP FAT32 et installe GRUB en BIOS **et** UEFI (chemin `EFI/BOOT/BOOTX64.EFI` de repli, donc sans écriture NVRAM obligatoire).
- Prérequis réels PC : SATA en mode **AHCI** (pas RAID/RST/VMD) ; NVMe sous BIOS legacy dépend du firmware.

⚠️ L'installateur ne doit être lancé que dans une VM ou sur un disque dédié jetable.
