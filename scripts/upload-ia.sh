#!/bin/bash
# Upload release assets to the Internet Archive.
# Does not prompt for credentials and never prints keys.
#
# Auth (first match wins), never store secrets in git:
#   1. IA_CONFIG_FILE=/path/to/ia.ini  (ia config format, [s3] access= / secret=)
#      or ia -c FILE / ~/.config/internetarchive/ia.ini
#   2. env IA_ACCESS_KEY + IA_SECRET_KEY  (or IAS3_ACCESS_KEY / IAS3_SECRET_KEY)
#      e.g. GitHub Actions secrets of those names
#
# Usage: scripts/upload-ia.sh [directory-of-assets]
#   IA_ITEM=harmonyos-x64-v2-preview   (default)
#   IA_UPLOAD_ISO=1                    also upload a raw *.iso if present in DIR
#   IA_UPLOAD_PARTS=1                  also upload split .part-* files
#   IA_BIN=ia                          or a full path to the ia CLI
set -euo pipefail
ITEM=${IA_ITEM:-harmonyos-x64-v2-preview}
DIR=$(readlink -f "${1:-${RELEASE_DIR:-./release-assets}}")
[ -d "$DIR" ] || { echo "missing directory: $DIR"; exit 1; }

IA=${IA_BIN:-ia}
if ! command -v "$IA" >/dev/null; then
  echo "ia CLI not found. Install: pipx install internetarchive   (or pip install --user internetarchive)"
  exit 1
fi

IA_ARGS=()
if [ -n "${IA_CONFIG_FILE:-}" ]; then
  [ -f "$IA_CONFIG_FILE" ] || { echo "IA_CONFIG_FILE not found"; exit 2; }
  IA_ARGS+=(-c "$IA_CONFIG_FILE")
fi
# Env keys are read automatically by the ia library as IAS3_* or via config.
# Do not echo them.
if [ -n "${IA_ACCESS_KEY:-}" ] && [ -n "${IA_SECRET_KEY:-}" ]; then
  export IAS3_ACCESS_KEY="$IA_ACCESS_KEY"
  export IAS3_SECRET_KEY="$IA_SECRET_KEY"
fi
if [ -z "${IA_CONFIG_FILE:-}" ] && [ -z "${IAS3_ACCESS_KEY:-${IA_ACCESS_KEY:-}}" ]; then
  # last chance: default ia config file on disk
  if ! "$IA" "${IA_ARGS[@]}" list "$ITEM" >/dev/null 2>&1 && [ ! -f "${HOME}/.config/internetarchive/ia.ini" ] && [ ! -f "${HOME}/.config/ia.ini" ]; then
    cat <<MSG
Internet Archive is not configured on this machine.
Provide S3 keys (https://archive.org/account/s3.php) via:
  export IA_CONFIG_FILE=/path/to/ia.ini
  # or: export IA_ACCESS_KEY=... IA_SECRET_KEY=...
  # or: ia configure
Then re-run: $0 $DIR
MSG
    exit 2
  fi
fi

shopt -s nullglob
FILES=()
for f in "$DIR"/*.xz "$DIR"/*.zst "$DIR"/SHA256SUMS "$DIR"/*.md; do
  [ -f "$f" ] && FILES+=("$f")
done
if [ "${IA_UPLOAD_PARTS:-0}" = 1 ]; then
  for f in "$DIR"/*.part-*; do
    [ -f "$f" ] && FILES+=("$f")
  done
fi
if [ "${IA_UPLOAD_ISO:-0}" = 1 ]; then
  for f in "$DIR"/*.iso; do
    [ -f "$f" ] && FILES+=("$f")
  done
fi
[ ${#FILES[@]} -gt 0 ] || { echo "no assets in $DIR"; exit 1; }

# File names only (no secrets)
echo "Uploading ${#FILES[@]} file(s) to https://archive.org/details/$ITEM :"
printf '  %s\n' "${FILES[@]##*/}"

DESC='PREVIEW / PRE-VERSION — VIRTUAL MACHINES ONLY / MACHINES VIRTUELLES UNIQUEMENT.

EN: Do not boot this ISO on a real PC. The installer erases the selected disk. No real-hardware testing has been done. Hybrid BIOS+UEFI OpenHarmony 7.0 x86_64 installer (community images from harmony-contrib/ohos-qemu v20261204, with the v2 whole-disk auto-format fix). Preferred file: the .iso.xz (balenaEtcher can write a .xz directly; otherwise unxz / 7-Zip).

FR: Ne bootez pas cette ISO sur un PC réel. L installateur efface le disque choisi. Aucun test sur matériel réel. ISO hybride BIOS+UEFI OpenHarmony 7.0 x86_64. Fichier recommandé : le .iso.xz (balenaEtcher écrit le .xz directement ; sinon unxz / 7-Zip).

Project / dépôt : https://github.com/dlnraja/harmonyos-x64
Release : https://github.com/dlnraja/harmonyos-x64/releases/tag/'"$ITEM"'
License : Apache-2.0 (NOTICE in the repo; the ISO also contains GPL components such as the Linux kernel and GRUB).'

# collection is omitted: community accounts often cannot write to a named collection.
# --retries on transient errors; never pass --debug (it can print credentials).
"$IA" "${IA_ARGS[@]}" upload "$ITEM" "${FILES[@]}" \
  --metadata="mediatype:software" \
  --metadata="licenseurl:https://www.apache.org/licenses/LICENSE-2.0" \
  --metadata="title:OpenHarmony x86_64 installer ISO v2-preview (VM only / VM uniquement)" \
  --metadata="creator:harmonyos-x64" \
  --metadata="language:eng;fre" \
  --metadata="subject:OpenHarmony;ISO;x86_64;Linux;HarmonyOS" \
  --metadata="description:${DESC}" \
  --retries 5

echo "Done: https://archive.org/details/$ITEM"
