#!/bin/bash
# Upload v2-preview (or another folder of release assets) to the Internet Archive.
# Does NOT create an account and does not prompt for credentials.
#
# Prerequisites (done by the project owner):
#   1. An archive.org account
#   2. S3-like keys from https://archive.org/account/s3.php
#   3. Either:
#        ia configure          # writes ~/.config/internetarchive/ia.ini (or ~/.config/ia.ini)
#      or export IA_ACCESS_KEY / IA_SECRET_KEY (or IAS3_ACCESS_KEY / IAS3_SECRET_KEY)
#   4. pipx install internetarchive   (or: pip install --user internetarchive)
#
# Usage:
#   scripts/upload-ia.sh [directory-of-assets]
# Defaults to the current release staging dir or ./release-assets
#
# Item identifier: ${IA_ITEM:-harmonyos-x64-v2-preview}
# Metadata: mediatype=software, license Apache-2.0, VM-only preview warning.
set -euo pipefail
ITEM=${IA_ITEM:-harmonyos-x64-v2-preview}
DIR=$(readlink -f "${1:-${RELEASE_DIR:-./release-assets}}")
[ -d "$DIR" ] || { echo "missing directory: $DIR"; exit 1; }
command -v ia >/dev/null || { echo "ia CLI not found. Install: pipx install internetarchive"; exit 1; }

# Auth check — never prompt
if [ -n "${IA_ACCESS_KEY:-${IAS3_ACCESS_KEY:-}}" ] && [ -n "${IA_SECRET_KEY:-${IAS3_SECRET_KEY:-}}" ]; then
  export IAS3_ACCESS_KEY="${IAS3_ACCESS_KEY:-$IA_ACCESS_KEY}"
  export IAS3_SECRET_KEY="${IAS3_SECRET_KEY:-$IA_SECRET_KEY}"
elif ia list "$ITEM" >/dev/null 2>&1 || ia whoami >/dev/null 2>&1; then
  :
else
  cat <<MSG
Internet Archive is not configured on this machine.
Get S3 keys at https://archive.org/account/s3.php then run:

  ia configure
  # or: export IA_ACCESS_KEY=... IA_SECRET_KEY=...

Then re-run: $0 $DIR
MSG
  exit 2
fi

# Upload only the compressed archives, checksums, and split parts — never a raw ISO over 2 GiB unless asked
shopt -s nullglob
FILES=()
for f in "$DIR"/*.xz "$DIR"/*.zst "$DIR"/*.part-* "$DIR"/SHA256SUMS "$DIR"/*.md; do
  [ -f "$f" ] && FILES+=("$f")
done
[ ${#FILES[@]} -gt 0 ] || { echo "no assets in $DIR"; exit 1; }

echo "Uploading ${#FILES[@]} file(s) to https://archive.org/details/$ITEM"
ia upload "$ITEM" "${FILES[@]}" \
  --metadata="mediatype:software" \
  --metadata="licenseurl:https://www.apache.org/licenses/LICENSE-2.0" \
  --metadata="title:OpenHarmony x86_64 installer ISO v2-preview (VM only)" \
  --metadata="creator:dlnraja / harmonyos-x64" \
  --metadata="description:PREVIEW, VIRTUAL MACHINES ONLY. Do not boot on a real PC; the installer erases the selected disk. Hybrid BIOS+UEFI OpenHarmony 7.0 x86_64 installer. Preferred file: the .xz (balenaEtcher writes it directly; otherwise unxz / 7-Zip). Split .part-* files are a fallback. Project: https://github.com/dlnraja/harmonyos-x64" \
  --metadata="subject:OpenHarmony;ISO;x86_64;Linux" \
  --metadata="collection:open_source_software" \
  --retries 5
echo "Done: https://archive.org/details/$ITEM"
