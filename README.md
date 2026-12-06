# harmonyos-x64 — ISO OpenHarmony x86_64 installable (BIOS + UEFI)

> ⚠️ **ATTENTION — PROTOTYPE POUR MACHINES VIRTUELLES UNIQUEMENT.**
> Ne bootez **pas** cette ISO sur un PC réel, et ne la lancez jamais sur une machine dont le disque interne contient des données.
> L'option « Install » **efface entièrement le disque choisi** (`sgdisk --zap-all`). Aucun test sur matériel réel n'a été fait.
> Dans la version 1 de l'ISO, le système lui-même **reformatait tout disque AHCI/NVMe** qu'il voyait (voir `docs/diagnostics.md`) ; ce bug est corrigé dans la v2, mais seulement vérifié en VM.

**État courant : voir [`SSOT.md`](SSOT.md)** (source unique de vérité).

## Objectif

Produire une ISO **installable** d'un système **OpenHarmony 7.0 x86_64**, qui :
- démarre en **BIOS (legacy) et UEFI** (ISO hybride GRUB, copiable sur clé USB avec `dd`) ;
- tourne en VM (QEMU) puis, à terme, sur des PC courants grâce à des pilotes génériques/anciens (AHCI, NVMe, i915, amdgpu, simpledrm…) ;
- est reconstruite automatiquement via GitHub Actions.

## Pourquoi OpenHarmony et pas « HarmonyOS » commercial ?

- **HarmonyOS (Huawei, commercial / HarmonyOS NEXT)** : pas d'image x86_64 publique installable sur PC, sources fermées et licence propriétaire ; on ne télécharge ni ne redistribue d'images commerciales.
- **OpenHarmony** (fondation OpenAtom, Apache-2.0 en grande partie) : sources ouvertes, cible `x86_64_virt` existante. Les fichiers de base utilisés ici viennent du build communautaire [`harmony-contrib/ohos-qemu`](https://github.com/harmony-contrib/ohos-qemu) (release `v20261204`, MIT) ; la construction complète depuis les sources se prépare sur un PC Windows/WSL2 (voir `docs/hp-wsl2-build.md`).
- Le dépôt `manifest` 7.0 est sur **gitcode** (`https://gitcode.com/openharmony/manifest.git`, tag `OpenHarmony-v7.0-Release`), pas sur gitee.

## Matrice de tests (VM QEMU/TCG, ISO v2, noyau OHOS 6.6.101 d'origine)

| Firmware | Disque | GPU | Résultat | Preuve |
|---|---|---|---|---|
| UEFI | AHCI (SATA) | virtio-gpu | ✅ bureau à ~510 s, stable 12 min, GPT intact | `docs/img/uefi-ahci-virtio-desktop.png`, `tests-logs/v2a-uefi-ahci/` |
| UEFI | NVMe | virtio-gpu | ✅ bureau au 2ᵉ démarrage (~600 s), GPT intact | `docs/img/uefi-nvme-virtio-desktop.png` |
| BIOS | NVMe | virtio-gpu | ✅ bureau (RAM invitée ≤ 2560 Mo, voir limite SeaBIOS) | `docs/img/bios-nvme-virtio-desktop.png` |
| BIOS | virtio-blk | virtio-gpu | ✅ bureau (test initial v1) | `docs/img/bios-virtio-desktop.png` |
| BIOS | AHCI | virtio-gpu | ❔ pas de résultat propre (boot lancé sous forte contention CPU) | `tests-logs/v2a-uefi-ahci/` |
| UEFI | AHCI | VGA standard (sans virtio-gpu) | ❌ `/dev/dri/renderD128` absent → crash de `foundation` → panic sysrq | `tests-logs/v2a-uefi-ahci/serial-disk-uefi-ahci-std.log` |
| BIOS | NVMe | VGA standard | ❌ même cause | `tests-logs/v2b-uefi-nvme/` |
| PC réel | — | — | ⛔ non testé | — |

Remarques : KVM est cassé sur la machine de test → tout est en émulation TCG (lent, 8–10 min jusqu'au bureau). Les sorties « silencieuses » vues en AHCI venaient de la contention CPU de deux VM en parallèle, pas du système invité.

## Compatibilité matérielle (retours de la communauté)

Aucun test sur PC réel n'a été fait pour l'instant : **tout retour est précieux**. Si vous testez (en VM ou sur un disque dédié jetable), ouvrez une issue avec le modèle « Hardware compatibility report ». Le tableau ci-dessous sera tenu à jour à partir de ces rapports.

| Machine / hyperviseur | Firmware | Stockage | GPU | Version ISO | Résultat | Rapport |
|---|---|---|---|---|---|---|
| QEMU/TCG (q35) | UEFI (OVMF) | AHCI | virtio-gpu | v2-preview | ✅ bureau | ce dépôt |
| QEMU/TCG (q35) | UEFI (OVMF) | NVMe | virtio-gpu | v2-preview | ✅ bureau | ce dépôt |
| QEMU/TCG (q35) | BIOS (SeaBIOS) | NVMe | virtio-gpu | v2-preview | ✅ bureau (RAM ≤ 2,5 Go) | ce dépôt |
| _vos tests ici_ | | | | | | |

Pour contribuer : voir [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Contenu du dépôt

| Chemin | Rôle |
|---|---|
| `SSOT.md` | état, versions, matrice, bugs connus, décisions datées, build HP, prochaines étapes |
| `scripts/` | construction de l'ISO (`build-iso.sh`), correctif anti-formatage (`patch-qemu-init-setup.sh`), scripts de test QEMU, `sync-repo.sh` |
| `src/` | initramfs d'installation (busybox), configs GRUB, overlay `fstab` |
| `kernel/` | configuration noyau « PC générique » et scripts de build (pas de binaire) |
| `.github/workflows/` | `kernel-and-iso.yml` (runner hébergé GitHub), `full-ohos-build-selfhosted.yml` (runner auto-hébergé, **non enregistré**) |
| `hp-build/` | scripts du build complet sur le HP (WSL2) + `.wslconfig` |
| `docs/` | architecture, installateur, partitionnement, diagnostics, build HP |
| `tests-logs/` | journaux texte des tests (les captures choisies sont dans `docs/img/`) |

## Téléchargements

Les ISO ne sont **pas** dans git. Pré-version **v2-preview**, **machines virtuelles uniquement** (ne pas installer sur un PC réel).

| Source | État | Lien |
|---|---|---|
| GitHub Releases | disponible | [v2-preview](https://github.com/dlnraja/harmonyos-x64/releases/tag/v2-preview) |
| Internet Archive | disponible | [harmonyos-x64-v2-preview](https://archive.org/details/harmonyos-x64-v2-preview) (fichier recommandé : [`.iso.xz`](https://archive.org/download/harmonyos-x64-v2-preview/openharmony-x86_64-installer-v2.iso.xz)) |
| SourceForge | disponible | [harmonyos-x64 / v2-preview](https://sourceforge.net/projects/harmonyos-x64/files/v2-preview/) |

**Fichier recommandé :** [`openharmony-x86_64-installer-v2.iso.xz`](https://github.com/dlnraja/harmonyos-x64/releases/download/v2-preview/openharmony-x86_64-installer-v2.iso.xz) — 801 842 428 octets (765 Mio), SHA256 `36abb64748f8471dcd6ac1329624fdd1cfee0cb064b6dd35b95ff4395e8a32e8`.

```bash
# Linux
unxz openharmony-x86_64-installer-v2.iso.xz          # ou : xz -d …
sha256sum -c SHA256SUMS
```

- **balenaEtcher** peut écrire un `.xz` directement sur une clé, sans décompression manuelle.
- **Windows :** 7-Zip (ou PeaZip) décompresse le `.xz` ou le `.zst` ; ensuite Rufus ou Ventoy sur le `.iso`.
- **Linux :** `unxz` / `xz -d` pour le `.xz`, `zstd -d` pour le `.zst`.

**Repli** (si vous ne pouvez pas décompresser) : les parties `.part-00` + `.part-01`.

```bash
cat openharmony-x86_64-installer-v2.iso.part-* > openharmony-x86_64-installer-v2.iso
sha256sum -c SHA256SUMS
```

SHA256 de l'ISO reconstituée : `7c2033bd6797321a5590def4880d7ed795ed86d3a60beeecff3b7ea97b6ed05d` (2 436 816 896 octets).

Test en VM (exemple UEFI + virtio-gpu) : voir `scripts/run-vm.sh`.

## Licences

Scripts de ce dépôt : Apache-2.0 (voir `LICENSE` et `NOTICE`). Les composants OpenHarmony gardent leurs licences d'origine (Apache-2.0, GPL pour le noyau Linux…) ; `ohos-qemu` est MIT.
