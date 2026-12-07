# Build complet OpenHarmony 7.0 sur un PC Windows (WSL2)

Machine de référence : portable Intel i7-1365U (12 threads), 31,6 Go RAM, Windows 11 Pro.

## Étapes (réalisées le 6/12/2026)
1. Distribution séparée **Ubuntu-22.04** : `wsl --install -d Ubuntu-22.04 --no-launch` (la distro « Ubuntu » 24.04 existante n'est pas touchée).
2. `%UserProfile%\.wslconfig` (voir `hp-build/wslconfig`) : `memory=24GB`, `swap=32GB`, `processors=12`, puis `wsl --shutdown`.
3. Dans Ubuntu-22.04, utilisateur `ohos` (sudo sans mot de passe), `/etc/wsl.conf` : `default=ohos`, `appendWindowsPath=false`. Sources **dans le disque Linux** (`/home/ohos/ohos`, pas `/mnt/c`).
4. `hp-build/01-prereqs.sh` : paquets de build (liste officielle OpenHarmony Ubuntu 22.04 + outils hôte appelés par les `install.sh` de `third_party` : `cmake`, `ninja-build`, `meson`, `libtool-bin`, `texinfo`, `nasm`, `yasm`, `gettext`, `autopoint`, `re2c`, `swig`…), `repo`, git-lfs, Python 3.10.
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

## Correctifs nécessaires pour OpenHarmony-v7.0-Release (6/12/2026)
Appliqués automatiquement par `hp-build/06-apply-fixes.sh` (appelé par `03-build.sh`) :
1. **`/bin/sh` doit être bash** (prérequis officiel OpenHarmony). Sous Ubuntu, `/bin/sh` → dash par défaut. `third_party/musl/scripts/porting.sh` n'a pas de shebang et utilise `[ "$ARCH" == "cortex_m" ]` : sous dash le test échoue (`unexpected operator`), le `crtplus.c` vide prévu pour Cortex-M n'est pas copié, la version Linux (destructeur `__on_dlclose_late` avec tables `.ARM.exidx`) se retrouve dans `crtn.o`, et le lien de `libc.so` (`ohos_clang_cortex_m`, sous-build SDK) échoue : `undefined symbol: __aeabi_unwind_cpp_pr0`. Correctif : `dpkg-reconfigure dash` → non (ou `ln -sf bash /bin/sh`), puis nettoyage unique de `out/sdk` (sorties générées sous dash suspectes ; ccache limite le coût).
2. **Feature `drivers_peripheral_audio_vendor_alsa_path`** : `vendor/ohemu/virt/virt_common*.json` (produit `x86_64_virt`) la positionne à `//device/qemu/common/virt_full/audio_alsa`, mais la part `drivers_peripheral_audio` de la 7.0 ne la déclare pas → erreur LOAD 2006. Rétroportage de `drivers_peripheral` master : déclaration dans `audio/bundle.json` et `audio/audio.gni`, utilisation dans `audio/hdi_service/supportlibs/BUILD.gn` (sources `vendor_capture.c` / `vendor_render.c` et include du dossier vendeur). L'audio ALSA reste donc actif. Patch : `hp-build/patches/drivers_peripheral_audio-vendor_alsa_path.patch`. Vérifié : `build.sh --build-only-gn` du produit passe (136 408 cibles GN).
3. **Outils hôte manquants** (échec du 6/12 19:53 CET à 12 200 / 117 096) : `third_party/libtiff/install.sh` lance `autogen.sh`, `configure` puis `cmake` du `PATH` → `cmake: command not found` (code 127). Le `prebuilts/cmake` d'OpenHarmony (3.28.2) n'est pas dans le `PATH`. Correctif : `apt install cmake` (et autres outils) ; `06-apply-fixes.sh` (F3) vérifie `command -v` pour chaque outil et installe ce qui manque.
4. **Version `setuptools_scm` de `taihe_ffi_gen`** (échec du 7/12 00:53 CET à 6 831 / 104 941, `//arkcompiler/taihe_ffi_gen:build_taihe`) : le tag de release `OpenHarmony-v7.0-Release` devient `v7.0-Release`, qui n'est pas une version PEP 440 (`packaging.version.InvalidVersion`) lors de `uv build --wheel`. Correctif F4 de `06-apply-fixes.sh` : `arkcompiler/taihe_ffi_gen/scripts/build` positionne `SETUPTOOLS_SCM_PRETEND_VERSION` (par défaut `7.0.0`, réglable par `TAIHE_PRETEND_VERSION`) pour lui-même et ses sous-processus. Le tag officiel n'est pas modifié. Pour tester l'action seule, il faut le PATH de `build.sh` : `export PATH=$HOME/ohos/prebuilts/python/linux-x86/current/bin:$PATH` (Python 3.12 + `uv` + `typing_extensions`).
5. **Crash ponctuel de clang++ 15.0.4** (échec du 7/12 04:33 CET à 12 655 / 98 247, `ace_engine/.../text_field_modifier.o`, SIGSEGV dans Sema) : ce n'est pas un OOM, et le crash ne se reproduit pas (la commande exacte et le reproducteur clang réussissent à froid). Contournement F5 : `hp-build/clang-retry.sh` sert de `prefix_command` ccache (`/etc/ccache.conf`, posé par `06-apply-fixes.sh`) et relance une compilation au plus 2 fois quand le compilateur plante. `03-build.sh` relance aussi `build.sh` une fois en incrémental après un crash d'outil. Journal : `~/ohos-logs/clang-retry.log`. Pour désactiver : retirer la ligne `prefix_command` de `/etc/ccache.conf`.
