# hp-build — build complet OpenHarmony 7.0 sous WSL2

Scripts exécutés dans Ubuntu-22.04 (WSL2), voir `../docs/hp-wsl2-build.md`.
- `wslconfig` → à copier en `%UserProfile%\.wslconfig` ; `wsl.conf` → `/etc/wsl.conf` dans la distro.
- `01-prereqs.sh`, `02-sync.sh` (repo init/sync/lfs/prébuilts), `03-build.sh` (patch config noyau + `build.sh`).
- `04-publish-results.sh` / `05-wait-and-publish.sh` : publication des journaux et des images, **sans jeton dans le dépôt** (`gh auth login` ou `GH_TOKEN`).
- `06-apply-fixes.sh` (appelé par `03-build.sh`, idempotent) : correctifs 7.0 — `/bin/sh` → bash (musl `porting.sh`, cible SDK `ohos_clang_cortex_m`) et rétroportage de la feature `drivers_peripheral_audio_vendor_alsa_path` (`patches/drivers_peripheral_audio-vendor_alsa_path.patch`, repris de `drivers_peripheral` master) ; F3 : installe les outils hôte manquants (`cmake` pour `libtiff`, etc.) ; F4 : `SETUPTOOLS_SCM_PRETEND_VERSION=7.0.0` dans `arkcompiler/taihe_ffi_gen/scripts/build` (tag `OpenHarmony-v7.0-Release` non PEP 440) ; F5 : `clang-retry.sh` en `prefix_command` ccache (`/etc/ccache.conf`), qui relance au plus 2 fois une compilation dont le compilateur plante (crash ponctuel de clang 15.0.4 du 7/12).

- `clang-retry.sh` : wrapper F5 (voir ci-dessus). `03-build.sh` relance aussi `build.sh` une fois en incrémental après un crash d'outil.
- F6 (fiabilité sous charge) : `03-build.sh` utilise `HP_JOBS` (défaut 6) comme `-j` du ninja produit, exporte `CMAKE_C/CXX_COMPILER_LAUNCHER=clang-retry.sh` pour les cmake imbriqués, et relance `build.sh` jusqu'à `HP_BUILD_RETRIES` (3) fois après un crash d'outil. `06-apply-fixes.sh` F6 limite le ninja imbriqué de LumeShaderCompiler à `NINJA_NESTED_JOBS` (4) et supprime une fois son cache CMake.
- F7 : `libfl-dev` (pour `/usr/include/FlexLexer.h`, utilisé par `gen_yacc` de l'updater) dans `01-prereqs.sh` et dans le contrôle F3/F7 de `06-apply-fixes.sh`.
- F8 : `03-build.sh` reconnaît les codes de signal de ninja (`SIG_CODES`, ex. 245 = SIGSEGV) et les échecs de lien par signal comme des crashs ; `HP_BUILD_RETRIES` vaut 6 par défaut.
- F9 : `06-apply-fixes.sh` remet dans `kernel/linux/linux-6.6` les versions upstream v6.6.101 des fichiers AMD trop récents (`kernel-6.6.101-amd/` : `amd.c`, `amd/pmc/pmc.c`, amdgpu `aqua_vanjaram.c`, `gfx_v9_4_3.c`, DC `link_dp_cts.c`) ; l'original est gardé en `*.ohos7`. `amd.c` garde la ligne `amd-fch.h` attendue par `x86_pfnmap_tracking.patch`. Sans ça, le noyau PC (AMD activé) ne compile pas.
- F9c : `03-build.sh` traite aussi comme crash (et relance) une passe en échec pendant laquelle `dmesg` a enregistré un nouveau GPF ou segfault, par exemple un plantage silencieux de `gn`.
- F10 : noyau sans debug info (`CONFIG_DEBUG_INFO_NONE=y` dans `pc_x86_64.fragment.config` et dans le `scripts/config` de `build_kernel.sh` via `03-build.sh`). En DWARF4, le `vmlinux.o` de ~1,9 Go faisait échouer `ld`/`objcopy` 2.38 (relocations `.debug_info`) ; sans debug info il fait 137 Mo.
