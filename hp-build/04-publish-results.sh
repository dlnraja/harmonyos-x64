#!/bin/bash
# Publie les résultats du build complet (journaux + résumé) dans le dépôt, et les images en pré-release si possible.
# NE DÉMARRE PAS le build. À lancer À LA MAIN (ou via 05-wait-and-publish.sh) une fois `BUILD_EXIT=` présent dans build.log.
#
# Authentification (rien n'est stocké dans le dépôt) :
#   - soit `gh auth login` déjà fait dans cette distribution,
#   - soit GH_TOKEN exporté (PAT fine-grained limité au dépôt, Contents: read/write).
# Sans authentification, le script écrit seulement le résumé en local (~/ohos-logs/publish/) et s'arrête proprement.
set -u
REPO=${REPO:-dlnraja/harmonyos-x64}
LOG=$HOME/ohos-logs; OUT=$HOME/ohos/out/x86_64_virt; STAMP=$(date +%Y%m%d-%H%M)
W=$LOG/publish; mkdir -p "$W"; SUM=$W/summary-$STAMP.md

# 1) Résumé
{
  echo "# Résultat du build complet x86_64_virt — $(date '+%Y-%m-%d %H:%M %Z')"
  echo; echo '```'; grep -E 'BUILD_EXIT=|build start|SYNC_DONE|PREBUILTS_' "$LOG"/build.log "$LOG"/sync.log 2>/dev/null; echo '```'
  echo; echo "## Révision du manifeste"; (cd "$HOME/ohos" && repo manifest -r 2>/dev/null | grep -E '<project name="(kernel/linux/linux-6.6|device_qemu|device/qemu)"' | head -5)
  echo; echo "## Images produites"; echo '```'; ls -la "$OUT"/packages/phone/images/ 2>&1; echo '```'
  echo; echo "## Dernières lignes du journal de build"; echo '```'; tail -n 40 "$LOG"/build.log | sed -E 's/(ghp|gho|github_pat)_[A-Za-z0-9_]+/[REDACTED]/g'; echo '```'
} > "$SUM"
echo "résumé : $SUM"

# 2) Authentification disponible ?
if [ -z "${GH_TOKEN:-}" ] && ! gh auth status >/dev/null 2>&1; then
  echo "Pas d'authentification GitHub (ni GH_TOKEN, ni gh auth login) : rien n'est poussé. Résumé local seulement."; exit 0
fi
command -v gh >/dev/null || { echo "gh absent : sudo apt install gh (ou voir docs/hp-wsl2-build.md)"; exit 0; }

# 3) Journaux + résumé -> dépôt (dossier build-results/<date>/)
D=$HOME/harmonyos-x64-publish
[ -d "$D/.git" ] || gh repo clone "$REPO" "$D" || exit 1
cd "$D" && git pull -q --rebase
mkdir -p build-results/$STAMP
cp "$SUM" build-results/$STAMP/summary.md
for f in sync build; do tail -n 3000 "$LOG/$f.log" | sed -E 's/(ghp|gho|github_pat)_[A-Za-z0-9_]+/[REDACTED]/g' | gzip -9 > build-results/$STAMP/$f.log.tail.gz; done
git add build-results && git -c user.name="${GIT_AUTHOR_NAME:-ohos-build}" -c user.email="${GIT_AUTHOR_EMAIL:-ohos-build@users.noreply.github.com}" commit -qm "build-results: $STAMP" && git push -q && echo "journaux poussés"

# 4a) Never upload images when the build failed (logs + summary only).
if [ -z "${BUILD_EXIT_CODE:-}" ] && [ -f "$LOG/build.exit" ]; then
  BUILD_EXIT_CODE=$(tr -dc 0-9 < "$LOG/build.exit")
fi
if [ -n "${BUILD_EXIT_CODE:-}" ] && [ "$BUILD_EXIT_CODE" != 0 ]; then
  echo "BUILD_EXIT_CODE=$BUILD_EXIT_CODE : journaux seulement, pas de release d images."
  # still push the summary + tails (section 3 already ran)
  exit 0
fi

# 4) Images et/ou ISO -> pré-release (.xz si < 2 GiB, parties en repli)
#    Utilise scripts/prepare-release-assets.sh du clone local (pas de jeton dans le dépôt).
HELPER=$D/scripts/prepare-release-assets.sh
P=$W/release-$STAMP; mkdir -p "$P"
PUBLISH=0
ISO=${ISO_FILE:-}
if [ -z "$ISO" ]; then
  ISO=$(find "$HOME/ohos-logs" "$W" "$HOME/ohos" -maxdepth 4 -type f -name 'openharmony-x86_64-installer*.iso' 2>/dev/null | head -1)
fi
if [ -n "$ISO" ] && [ -f "$ISO" ]; then
  echo "ISO trouvée : $ISO"
  bash "$HELPER" "$ISO" "$P" || { echo "prepare-release-assets a échoué pour l'ISO"; exit 1; }
  PUBLISH=1
else
  IMG=$OUT/packages/phone/images
  if [ -d "$IMG" ] && [ -n "$(ls "$IMG" 2>/dev/null)" ]; then
    TAR=$W/ohos-x86_64_virt-images-$STAMP.tar
    echo "Empaquetage des images -> $TAR"
    tar -cf "$TAR" -C "$IMG" .
    bash "$HELPER" "$TAR" "$P" || { echo "prepare-release-assets a échoué pour le tar d'images"; exit 1; }
    rm -f "$TAR"
    PUBLISH=1
  fi
fi
if [ "$PUBLISH" = 1 ]; then
  gh release create "hp-build-$STAMP" "$P"/* --repo "$REPO" --prerelease \
     --title "Build complet HP $STAMP (x86_64_virt, expérimental)" \
     --notes-file "$SUM" && echo "release hp-build-$STAMP créée"
else
  echo "Pas d'ISO ni d'images à publier."
fi

# 5) Optional Internet Archive mirror (no secrets in the repo).
#    Auth: IA_CONFIG_FILE=/path/to/ia.ini  or  IA_ACCESS_KEY + IA_SECRET_KEY
#    (GitHub Actions: repository secrets of those names; see docs/mirrors.md).
if [ -n "${IA_CONFIG_FILE:-}" ] || { [ -n "${IA_ACCESS_KEY:-}" ] && [ -n "${IA_SECRET_KEY:-}" ]; }; then
  if command -v ia >/dev/null || [ -n "${IA_BIN:-}" ]; then
    export IA_ITEM="${IA_ITEM:-harmonyos-x64-hp-build-$STAMP}"
    bash "$D/scripts/upload-ia.sh" "$P" || echo "IA upload failed (GitHub release already published)"
  else
    echo "ia CLI absent: skip IA mirror (pipx install internetarchive, see docs/mirrors.md)"
  fi
else
  echo "Pas de IA_CONFIG_FILE / IA_ACCESS_KEY : miroir Internet Archive ignoré."
fi
