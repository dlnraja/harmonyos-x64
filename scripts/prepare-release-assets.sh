#!/bin/bash
# prepare-release-assets.sh <input-file> <output-dir>
# Prepare GitHub Release assets (per-file limit: 2 GiB = 2147483648 bytes).
#
# 1) Compress with xz -T0 -9e. If COMPRESS_ZSTD=1, also try zstd -19 --long=31.
# 2) Keep each archive whose size is < 2 GiB (preferred: .xz).
# 3) If the input is >= 2 GiB, or no archive is under 2 GiB, also emit 1900 MiB
#    split parts as a fallback. FORCE_PARTS=1 always emits parts.
# 4) Write SHA256SUMS (hash of the original plus every asset).
#
# Env: COMPRESS_ZSTD=1  XZ_ARGS  ZSTD_ARGS  SPLIT_SIZE (default 1900M)  SKIP_XZ=1  FORCE_PARTS=1
set -euo pipefail
LIM=$((2 * 1024 * 1024 * 1024))
IN=$(readlink -f "${1:?input file}")
OUT=$(readlink -f "${2:?output directory}")
BASE=$(basename "$IN")
SPLIT_SIZE=${SPLIT_SIZE:-1900M}
mkdir -p "$OUT"
[ -f "$IN" ] || { echo "missing file: $IN" >&2; exit 1; }

echo "[prepare-release-assets] $(date -Is) input=$(stat -c %s "$IN") $IN"

XZ_OK=0
if [ "${SKIP_XZ:-0}" != 1 ]; then
  XZ="$OUT/${BASE}.xz"
  echo "[prepare-release-assets] xz -T0 -9e ..."
  # shellcheck disable=SC2086
  xz -T0 -9e -k -c --verbose ${XZ_ARGS:-} "$IN" > "$XZ"
  SZ=$(stat -c %s "$XZ")
  if [ "$SZ" -lt "$LIM" ]; then
    echo "[prepare-release-assets] xz OK: $SZ bytes (< 2 GiB)"
    XZ_OK=1
  else
    echo "[prepare-release-assets] xz too large ($SZ), dropping"
    rm -f "$XZ"
  fi
fi

ZST_OK=0
if [ "${COMPRESS_ZSTD:-0}" = 1 ]; then
  ZST="$OUT/${BASE}.zst"
  echo "[prepare-release-assets] zstd -19 --long=31 ..."
  # shellcheck disable=SC2086
  zstd -19 --long=31 -T0 -k -f -o "$ZST" ${ZSTD_ARGS:-} "$IN"
  SZ=$(stat -c %s "$ZST")
  if [ "$SZ" -lt "$LIM" ]; then
    echo "[prepare-release-assets] zstd OK: $SZ bytes (< 2 GiB)"
    ZST_OK=1
  else
    echo "[prepare-release-assets] zstd too large ($SZ), dropping"
    rm -f "$ZST"
  fi
fi

IN_SZ=$(stat -c %s "$IN")
NEED_PARTS=0
if [ "$IN_SZ" -ge "$LIM" ]; then
  NEED_PARTS=1
fi
if [ "$XZ_OK" = 0 ] && [ "$ZST_OK" = 0 ]; then
  NEED_PARTS=1
fi
if [ "${FORCE_PARTS:-0}" = 1 ] || [ "$NEED_PARTS" = 1 ]; then
  echo "[prepare-release-assets] split -b $SPLIT_SIZE"
  split -b "$SPLIT_SIZE" -d -a 2 "$IN" "$OUT/${BASE}.part-"
fi

SUM="$OUT/SHA256SUMS"
: > "$SUM"
(cd "$(dirname "$IN")" && sha256sum "$(basename "$IN")") >> "$SUM"
find "$OUT" -maxdepth 1 -type f ! -name SHA256SUMS -print0 | sort -z | while IFS= read -r -d "" f; do
  (cd "$OUT" && sha256sum "$(basename "$f")") >> "$SUM"
done
echo "[prepare-release-assets] assets:"
ls -lh "$OUT"
cat "$SUM"
