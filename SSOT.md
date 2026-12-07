# SSOT — source unique de vérité (harmonyos-x64)

**Dernière synchronisation du dépôt :** 2026-12-07 03:52 CET
Heures en Europe/Paris (CET, UTC+1). Détails historiques : `docs/NOTES-STATUS.md`.

## 1. Objectif et périmètre
ISO **OpenHarmony 7.0 x86_64** installable, démarrant en **BIOS et UEFI**, d'abord en VM, puis sur PC courants (pilotes génériques/anciens). Base : OpenHarmony (open source) et **non** HarmonyOS commercial (pas d'image publique, sources/licence fermées ; aucune image commerciale téléchargée ni redistribuée).

## 2. État actuel (6 décembre 2026)
| Élément | État |
|---|---|
| ISO publiée | `v2-preview` (pré-release, **VM uniquement**) : ISO 2 436 816 896 octets, SHA256 `7c2033bd6797321a5590def4880d7ed795ed86d3a60beeecff3b7ea97b6ed05d`. Fichier recommandé : `.iso.xz` 801 842 428 octets, SHA256 `36abb64748f8471dcd6ac1329624fdd1cfee0cb064b6dd35b95ff4395e8a32e8`. Parties `.part-00/01` conservées en repli. |
| Contenu ISO | images `x86_64_virt` de `harmony-contrib/ohos-qemu v20261204` (SHA256 de l'archive `036366455a1818cf88615aea8edcc8acaeb897d8c4c5cdbbd802c9a0af90e2e9`), noyau Linux 6.6.101 d'origine, GRUB 2 hybride, installateur busybox |
| Correctif sécurité | formatage automatique des disques AHCI/NVMe désactivé (`scripts/patch-qemu-init-setup.sh`) |
| Noyau « PC générique » | **non utilisable** (ABI `access_tokenid` ≠ userspace 7.0) ; à refaire avec le noyau exact de la release 7.0 via le build complet |
| Test sur PC réel | **jamais fait** |
| Release | https://github.com/dlnraja/harmonyos-x64/releases/tag/v2-preview (pré-release, `.xz` recommandé + parties + SHA256SUMS) |
| Miroir IA | https://archive.org/details/harmonyos-x64-v2-preview (disponible, 6/12/2026) |
| Miroir SourceForge | https://sourceforge.net/projects/harmonyos-x64/files/v2-preview/ (disponible, 6/12/2026) |
| Workflows | `kernel-and-iso.yml` (runner GitHub, non validé en conditions réelles ; se déclenche par `workflow_dispatch` ou par tag `build-v*` — le tag `v2-preview` a déclenché un run par erreur, annulé, déclencheur corrigé) ; `full-ohos-build-selfhosted.yml` (runner auto-hébergé **non enregistré**, TODO des patches remplacé par `apply-ohos-qemu-patches.sh`, non testé) |
| Build complet 7.0 | **en cours** — relancé le 2026-12-07 à 02:02 CET (incrémental, SDK conservé) après correctif F4 (`taihe_ffi_gen` : version `setuptools_scm` invalide `v7.0-Release`). Échecs précédents : 2026-12-06 19:53 CET (`cmake` absent, `build-results/20261206-1954/`) et 2026-12-07 00:53 CET (`build_taihe`, `build-results/20261207-0055/`). Progression : voir §7. |

## 3. Versions
- OpenHarmony : 7.0-Release (tag `OpenHarmony-v7.0-Release`), manifeste `https://gitcode.com/openharmony/manifest.git` (le manifeste 7.0 n'existe pas sur gitee). Verrou ohos-qemu : manifeste `f079c4ad9848f9cc4a9a4b3a3613ad8fbb142549`, 519 projets.
- Noyau livré : Linux 6.6.101 (build OHOS d'origine) ; noyau exact 7.0 : commit `14c77f15` (à récupérer par `repo sync`).
- ohos-qemu : release `v20261204` (MIT).
- Hôte de test : QEMU en TCG (KVM indisponible) ; OVMF (UEFI) et SeaBIOS (BIOS).

## 4. Matrice de tests (ISO v2, VM, TCG)
| Firmware | Disque | GPU | Résultat |
|---|---|---|---|
| UEFI | AHCI | virtio-gpu | ✅ bureau ~510 s, stable 12 min, GPT intacte |
| UEFI | NVMe | virtio-gpu | ✅ bureau au 2ᵉ démarrage (~600 s), GPT intacte |
| BIOS | NVMe | virtio-gpu | ✅ bureau (RAM ≤ 2560 Mo) |
| BIOS | virtio-blk | virtio-gpu | ✅ bureau (test initial v1) |
| BIOS | AHCI | virtio-gpu | ❔ pas de résultat propre |
| UEFI/BIOS | AHCI/NVMe | VGA standard | ❌ pas de `renderD128` → crash `foundation` → panic |
| PC réel | — | — | ⛔ non testé |
Preuves : `docs/img/`, `tests-logs/`.

## 5. Bugs connus
1. **Sans virtio-gpu, pas d'interface graphique** (`/dev/dri/renderD128` absent). Non résolu ; piste : noyau avec vgem + pilotes DRM + Mesa.
2. **Noyau PC (gitee master)** incompatible ABI avec userspace 7.0.
3. **NVMe sous SeaBIOS** : échec si RAM invitée ≥ ~2,75 Go (artefact QEMU/SeaBIOS) ; sur PC réel dépend du firmware.
4. **Lenteur** : 8–10 min jusqu'au bureau en TCG ; deux VM en parallèle provoquent des stalls RCU / sorties silencieuses (artefact d'hôte).
5. **Corrigé (v2)** : l'image d'origine reformatait tout disque AHCI/NVMe (voir `docs/diagnostics.md`). Corrigé et vérifié en VM seulement.
6. L'installateur efface le disque choisi : jamais hors VM / disque jetable.

## 6. Décisions (datées)
- **2026-12-06 (matin)** : base OpenHarmony, pas HarmonyOS commercial (pas d'image publique x86_64 ; on ne télécharge/redistribue pas d'images commerciales).
- **2026-12-06** : utiliser les images communautaires ohos-qemu v20261204 comme première base, avec ISO hybride GRUB maison.
- **2026-12-06 07:35** : neutraliser `mke2fs` automatique de `qemu-init-setup.sh` (cause de l'effacement des disques).
- **2026-12-06** : abandon du noyau gitee master 6.6.101 (ABI) ; noyau exact 7.0 via build complet.
- **2026-12-06 12:20** : build complet sur PC HP sous WSL2 Ubuntu-22.04 (distro séparée), sources dans le disque Linux, manifeste gitcode.
- **2026-12-06 13:xx** : dépôt **public**, licence Apache-2.0 (cohérent avec OpenHarmony), ISO en pré-release découpée en parties < 2 GiB.
- **2026-12-06 13:41** : relance du build après sync `default,ohos:standard` ; keepalive WSL+tmux ; publication auto à la fin si succès.
- **2026-12-06 13:43** : ISO v2 aussi publiée en un seul `.xz` < 2 GiB (recommandé) ; les `.part-*` restent en repli.
- **2026-12-06 14:01** : miroir Internet Archive en ligne (item `harmonyos-x64-v2-preview`). SourceForge en ligne (projet `harmonyos-x64`, dossier `v2-preview`). Les workflows/04-publish poussent vers IA si les secrets `IA_ACCESS_KEY` / `IA_SECRET_KEY` sont définis (à créer à la main, voir `docs/mirrors.md`).
- **2026-12-07 02:00** : correctif F4 dans `06-apply-fixes.sh` : `arkcompiler/taihe_ffi_gen/scripts/build` force `SETUPTOOLS_SCM_PRETEND_VERSION=7.0.0` (tag de release `OpenHarmony-v7.0-Release` non conforme PEP 440). Tag officiel inchangé.
- **2026-12-06 23:20** : outils hôte ajoutés (`cmake`, `ninja-build`, `meson`, `libtool-bin`, `texinfo`, `nasm`, `yasm`, `gettext`/`autopoint`, `help2man`, `re2c`, `swig`, `device-tree-compiler`, `xxd`, `default-jdk`… + liste officielle Ubuntu 22.04 d'OpenHarmony) dans `01-prereqs.sh` ; contrôle/installation automatique des outils manquants dans `06-apply-fixes.sh` (F3).
- **2026-12-06 17:05** : correctifs build 7.0 (`hp-build/06-apply-fixes.sh`) : `/bin/sh` → bash (cause de l'échec musl Cortex-M) et rétroportage de la feature audio `drivers_peripheral_audio_vendor_alsa_path` depuis `drivers_peripheral` master (audio ALSA conservé, pas désactivé). `out/sdk` nettoyé une fois, ccache conservé.
- Pas de runner auto-hébergé enregistré sans accord explicite du propriétaire.

## 7. Build complet sur le HP (WSL2)
**Statut HP au 2026-12-07 03:52 Europe/Paris :** **build en cours** (relance 02:02:05 CET, incrémental, SDK conservé). Ninja du produit `x86_64_virt` : 7 596 / 98 247 à 03:52 CET (~7,7 %), contre 774 à 02:09. Aucune ligne `FAILED` / `[OHOS ERROR]` depuis la relance. Un seul `05-wait-and-publish` en attente ; keepalive WSL et anti-veille actifs. Échec précédent (00:53:52 CET, `build_taihe`) décrit ci-dessous.
- Sync initiale le **6/12/2026 à 12:30** (tag `OpenHarmony-v7.0-Release`) ; succès avant 13:03 ; LFS 13:03–13:15 ; prébuilts OK, `SYNC_DONE` 13:24. Sync du groupe complémentaire : `GROUP_SYNC_DONE` 13:46.
- **Échec 13:26** : `./build.sh --product-name x86_64_virt` (le nom de produit est **correct** : `vendor/ohemu/qemu_x86_64_linux_full/config.json` définit `product_name=x86_64_virt`). Erreur LOAD : `find component harfbuzz failed` (puis, pour le sous-build `ohos-sdk`, `ace_engine_lite`). Cause : `repo init -g ohos:standard` **exclut le groupe `default`**, donc `third_party/harfbuzz` et `foundation/arkui/ace_engine_lite` (groupes `default,ohos:mini,ohos:small` uniquement) n'avaient pas été synchronisés. `03-build.sh` avait en plus enregistré `BUILD_EXIT=0` alors que le journal contenait `=====build error=====` (`build.sh` renvoie 0 même en échec ; pas d'images).
- **Correctifs** : `repo init -g default,ohos:standard` puis `repo sync` (harfbuzz et ace_engine_lite présents) ; `03-build.sh` écrit le vrai statut dans `~/ohos-logs/build.exit` (journal + présence de `system.img`) ; 04/05 ne publient d'images qu'en cas de succès.
- **Relance 13:41–13:46 CET** dans une session `tmux` `ohos` (fenêtres keep / build / publish), plus `wsl.exe … sleep infinity` (`ohos-keepalive`) et `wsl-keepalive.ps1` pour que la distro ne s'arrête plus sans session. Nouveau `build start` 13:46:43.
- **Compilation constatée 14:51** : `ninja -C out/sdk build_ohos_sdk` en cours (26 702 cibles, ~8 430 déjà faites à 14:51, contre ~4 400 à 13:51). Le produit `x86_64_virt` devait suivre. Journal : `~/ohos-logs/build.log`.
- **Échec 15:14 CET** : le sous-build SDK a échoué à 20 560 / 26 702 cibles (~77 %) lors du `SOLINK` de `libc.so` pour la cible `ohos_clang_cortex_m` (ARM Cortex-M33 / LiteOS) : `ld.lld: error: undefined symbol: __aeabi_unwind_cpp_pr0` (référencé depuis `crtn.o` / `crtplus.c` de musl). Détail : `out/sdk/error.log`. Le chargement du produit `x86_64_virt` a ensuite échoué (code 2006) : la feature `drivers_peripheral_audio_vendor_alsa_path` n'est pas supportée par la part `drivers_peripheral_audio`. Pas d'images produites. Le waiter de publication a déposé les journaux dans `build-results/20261206-1515/` (15:16 CET) puis s'est arrêté.
- **Causes (analyse 17:00 CET)** : (1) `/bin/sh` était **dash** ; `third_party/musl/scripts/porting.sh` (sans shebang) teste `[ "$ARCH" == "cortex_m" ]`, ce qui échoue sous dash : le `crtplus.c` vide prévu pour Cortex-M n'était pas copié et la version Linux (avec tables `.ARM.exidx` → `__aeabi_unwind_cpp_pr0`) finissait dans `crtn.o`. (2) `vendor/ohemu/virt/virt_common*.json` utilise `drivers_peripheral_audio_vendor_alsa_path` (code vendeur ALSA dans `device/qemu/common/virt_full/audio_alsa`), feature présente sur `drivers_peripheral` master mais absente de la part 7.0.
- **Correctifs** : `hp-build/06-apply-fixes.sh` (idempotent, appelé par `03-build.sh`) ; patch audio `hp-build/patches/drivers_peripheral_audio-vendor_alsa_path.patch` ; `01-prereqs.sh` configure aussi `/bin/sh` → bash ; `03-build.sh` ne vide plus `out/sdk` à chaque relance (seulement une fois après passage de dash à bash, ou `CLEAN_SDK=1`) et supprime l'ancien `build.exit` dès son démarrage. Vérifié avant relance : `build.sh --build-only-gn` du produit `x86_64_virt` réussit (LOAD + GN, 136 408 cibles) ; `porting.sh` produit maintenant un `crtplus.c` Cortex-M vide.
- **Relance 17:07:51 CET** (tmux `ohos`, keepalive WSL et anti-veille actifs). `05-wait-and-publish` démarré trop tôt a republié à 17:07 les journaux de l'échec de 15:14 (`build-results/20261206-1707`, supprimé ensuite car doublon) ; relancé à 17:22 CET, il attend le vrai résultat (images publiées seulement si succès). À 17:20 CET : SDK à 19 556 / 26 702, aucune erreur.
- **Suivi 17:49 CET** : `ninja -C out/sdk build_ohos_sdk` toujours actif (environ 39 min), avec `./build.sh --product-name x86_64_virt --ccache` et `03-build.sh` dans tmux `ohos` (fenêtres keep / build / publish). Progression SDK **20 636 / 26 702** (~77 %), au-delà des 20 560 cibles où le build de 15:14 avait échoué. clang++ actif ; pas de `build.exit` ; pas d'images ; pas de nouvelle erreur `FAILED` / `[OHOS ERROR]` depuis la relance (les erreurs encore présentes dans le journal datent de 15:14). Disque WSL : 15 % utilisés, 822 Go libres sur 1 007 Go.
- **Échec 19:53 CET** : le sous-build SDK a réussi (`[26702/26702] STAMP …/build_ohos_sdk.stamp`). Le ninja du produit `x86_64_virt` (117 096 cibles) a ensuite échoué à **12 200 / 117 096** sur `ACTION //third_party/libtiff:libtiff_configure` : `FAILED: [code=127]`, `third_party/libtiff/install.sh` ligne 19 : `cmake: command not found`. Détail : `out/x86_64_virt/error.log`. Pas d'images. Le waiter de publication a déposé les journaux dans `build-results/20261206-1954/` (19:54 CET) puis s'est arrêté.
- **Correctif 23:20 CET** : `cmake` absent de l'hôte (OpenHarmony livre `prebuilts/cmake/linux-x86/bin/cmake` 3.28.2, mais hors `PATH`, et `third_party/libtiff/install.sh` appelle `cmake` du `PATH`). Installé via apt (`cmake` 3.22.1) avec les autres outils hôte manquants (`ninja`, `meson`, `libtool`, `makeinfo`, `nasm`, `yasm`, `msgfmt`, `autopoint`, `help2man`, `re2c`, `swig`, `dtc`, `xxd`) et la liste officielle de paquets Ubuntu 22.04. Vérifié : `ninja … obj/third_party/libtiff/libtiff_configure.stamp` seul réussit (autogen + configure + cmake). Scan des scripts `.sh` appelés par le graphe ninja du produit : plus aucun outil hôte manquant identifié.
- **Relance 23:23:07 CET** via `start-persistent-build.sh` (`START_PUBLISH=1`) : tmux `ohos` (keep / build / publish), un seul `05-wait-and-publish`, keepalive WSL et anti-veille actifs. À 23:33 CET : ninja produit 898 / 104 941, aucune ligne `FAILED`.
- **Suivi 00:00 CET le 7/12** : ninja produit toujours actif (~37 min), avec `./build.sh --product-name x86_64_virt --ccache` (PID 269875) et ninja PID 275939 (`ninja -C out/x86_64_virt images`). Progression **2 418 / 104 941** (~2,3 %), contre 898 à 23:33. Compilation en cours dans `arkcompiler/runtime_core`. Pas de `build.exit` ; pas d'images (répertoire `out/x86_64_virt/packages/phone/images/` encore absent) ; 0 ligne `FAILED` / `[OHOS ERROR]` depuis la relance. Disque WSL : 15 % utilisés, 814 Go libres sur 1 007 Go. `cmake` est présent dans le PATH (`/usr/bin/cmake`). tmux `ohos` : keep / build / publish.
- **Échec 00:53:52 CET le 7/12** : le ninja du produit `x86_64_virt` a échoué à **6 831 / 104 941** sur `ACTION //arkcompiler/taihe_ffi_gen:build_taihe` (`ninja -C out/x86_64_virt images`). La commande `../../arkcompiler/taihe_ffi_gen/scripts/build --output …/taihe_ffi_gen/dist --strip_version` a lancé `uv build --wheel`, et setuptools_scm a échoué en lisant le tag git `OpenHarmony-v7.0-Release` : `packaging.version.InvalidVersion: Invalid version: 'v7.0-Release'`. `build.sh` s'est arrêté (`BUILD_EXIT=1`). Pas d'images (`out/x86_64_virt/packages/phone/images/` absent). ninja et `build.sh` ne tournent plus ; tmux `ohos` (keep / build / publish) et le keepalive WSL sont toujours là. Disque WSL : 16 % utilisés, 811 Go libres sur 1 007 Go. Le waiter de publication a déposé les journaux dans `build-results/20261207-0055/` (00:55 CET) puis s'est arrêté.
- **Correctif F4 (2026-12-07 02:00 CET)** : l'action `//arkcompiler/taihe_ffi_gen:build_taihe` exécute `scripts/build`, qui lance `uv build --wheel` (backend setuptools, version dynamique `setuptools_scm` d'après `pyproject.toml`) et `compiler/build.py` (`setuptools_scm.get_version` pour `taihe/_version.py`). Le dépôt est sur le tag `OpenHarmony-v7.0-Release` ; le `tag_regex` par défaut retire le préfixe `OpenHarmony-` et garde `v7.0-Release`, refusé par `packaging` (`InvalidVersion`). Le `fallback_version` ne sert pas, car un tag est bien trouvé. Correctif local sans retag : `06-apply-fixes.sh` (F4, idempotent) ajoute dans `scripts/build` `os.environ.setdefault("SETUPTOOLS_SCM_PRETEND_VERSION", TAIHE_PRETEND_VERSION ou "7.0.0")`. La variable ne vaut que pour cette action et ses sous-processus, et le wheel comme `_version.py` reçoivent `7.0.0`. Vérifié seul (PATH de `build.sh` : `prebuilts/python/linux-x86/current/bin`, qui contient `uv`) : `ninja -w dupbuild=warn -C out/x86_64_virt obj/arkcompiler/taihe_ffi_gen/dist/taihe-linux-x86_64.tar.gz` réussit (`taihe-7.0.0-py3-none-any.whl` et 4 archives, `taihec 7.0.0`). Correctif équivalent sur master non vérifié (lecture brute gitee/gitcode sans contenu depuis la box). Autre `pyproject` avec `setuptools_scm` : `arkcompiler/runtime_core/taihe`, mais son `BUILD.gn` ne fait qu'une copie (`process_sdk_files.py`), sans `uv build`.
- **Relance 02:02:05 CET** via `start-persistent-build.sh` (`START_PUBLISH=1`) : tmux `ohos` (keep / build / publish), un seul `05-wait-and-publish`.
- **Suivi 03:52 CET le 7/12** : ninja produit toujours actif (~1 h 48), avec `./build.sh --product-name x86_64_virt --ccache` (PID 297438, démarré 02:02:04) et ninja PID 303493 (`ninja -C out/x86_64_virt images`, démarré 02:04:29). Progression **7 596 / 98 247** (~7,7 %), contre 774 à 02:09. Compilation en cours dans `third_party/icu` (après `arkcompiler/ets_runtime`). Pas de `build.exit` ; pas d'images (répertoire `out/x86_64_virt/packages/phone/images/` encore absent) ; 0 ligne `FAILED` / `[OHOS ERROR]` depuis la relance. Disque WSL : 17 % utilisés, 803 Go libres sur 1 007 Go. tmux `ohos` : keep / build / publish.
- Arrêt keepalive WSL : créer `C:\Users\HP\ohos-build-logs\STOP-WSL`.

## 8. Prochaines étapes
1. Corriger l'échec `taihe_ffi_gen` (`Invalid version: 'v7.0-Release'`, setuptools_scm / `uv build --wheel` sur le tag `OpenHarmony-v7.0-Release`), relancer le ninja du produit, récupérer les images et le noyau exact, regarder si `renderD128` est possible avec vgem/i915/amdgpu.
2. Reconstruire l'ISO avec ce noyau (+ correctif anti-formatage, à reporter dans le `vendor` si le build l'embarque), retester la matrice.
3. Authentifier `gh` sur le HP pour publier journaux et images ; **accord du propriétaire requis** avant d'enregistrer un runner auto-hébergé (`full-ohos-build-selfhosted.yml`).
4. Valider `kernel-and-iso.yml` en exécution réelle sur GitHub Actions.
5. Tests sur PC réel **uniquement** sur matériel jetable, après revue de sécurité de l'installateur.
6. Compléter le tableau de compatibilité matérielle avec les retours de la communauté.
