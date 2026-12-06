# Build complet OpenHarmony 7.0 sur un PC Windows (WSL2)

Machine de référence : portable Intel i7-1365U (12 threads), 31,6 Go RAM, Windows 11 Pro.

## Étapes (réalisées le 6/12/2026)
1. Distribution séparée **Ubuntu-22.04** : `wsl --install -d Ubuntu-22.04 --no-launch` (la distro « Ubuntu » 24.04 existante n'est pas touchée).
2. `%UserProfile%\.wslconfig` (voir `hp-build/wslconfig`) : `memory=24GB`, `swap=32GB`, `processors=12`, puis `wsl --shutdown`.
3. Dans Ubuntu-22.04, utilisateur `ohos` (sudo sans mot de passe), `/etc/wsl.conf` : `default=ohos`, `appendWindowsPath=false`. Sources **dans le disque Linux** (`/home/ohos/ohos`, pas `/mnt/c`).
4. `hp-build/01-prereqs.sh` : paquets de build, `repo`, git-lfs, Python 3.10.
5. `hp-build/02-sync.sh` : `repo init -u https://gitcode.com/openharmony/manifest.git -b refs/tags/OpenHarmony-v7.0-Release -g ohos:standard`, `repo sync -c -j8`, `git lfs pull`, `build/prebuilts_download.sh`. Lancement :
   ```powershell
   Start-Process -WindowStyle Hidden wsl.exe -d Ubuntu-22.04 -u ohos -- bash -lc "URL=https://gitcode.com/openharmony/manifest.git TAG=OpenHarmony-v7.0-Release nohup bash /home/ohos/hp-build/02-sync.sh > /home/ohos/sync-driver.log 2>&1"
   ```
6. `hp-build/03-build.sh` : attend `SYNC_DONE`, sauvegarde (`.orig`) et modifie `device/qemu/common/virt_full/kernel/x86_64_virt_defconfig` (ajoute `kernel/pc_x86_64.fragment.config` + `CONFIG_DRM_VGEM=y`) et `build_kernel.sh` (ne désactive plus AMD/Hygon), puis `./build.sh --product-name x86_64_virt --ccache`.
7. `hp-build/04-publish-results.sh` : à la fin du build, pousse journaux + résumé vers le dépôt et, si un jeton est disponible, publie les images en release (voir ci-dessous). **Non lancé automatiquement.**

## Journaux (dans Ubuntu-22.04)
`~/ohos-logs/{sync,lfs,prebuilts,build}.log`, `~/sync-driver.log`, `~/build-driver.log`. Images attendues : `~/ohos/out/x86_64_virt/packages/phone/images/`.
Lecture depuis Windows : `wsl -d Ubuntu-22.04 -u ohos -- tail ~/ohos-logs/sync.log`.

## Publication depuis le HP
Le HP n'a **aucune authentification GitHub** (pas de `gh`, pas de jeton ; git configuré avec une identité locale seulement). Il faut, au choix :
- installer `gh` dans Ubuntu-22.04 et lancer `gh auth login` (ou `gh auth login --with-token` depuis un fichier **hors dépôt**), ou
- créer un *fine-grained PAT* limité à ce seul dépôt (Contents: read/write) et l'exporter dans `GH_TOKEN` avant `04-publish-results.sh`.
Prérequis pour la publication : `sudo apt install gh zstd` dans Ubuntu-22.04 (non installés au 6/12 13:20). Aucun jeton ne doit être commité.

## Précautions
Laisser le HP sur secteur, empêcher la veille (un script keep-awake est utilisé), ≥ 300 Go libres dans le VHD, ne jamais écrire d'image sur le disque physique.
