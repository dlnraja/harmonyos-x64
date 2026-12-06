#!/bin/bash
# Upload v2-preview assets to SourceForge File Release System via rsync/sftp.
# Does NOT create a SourceForge account or a project, and does not prompt for a password.
#
# Prerequisites (done by the project owner):
#   1. A SourceForge account
#   2. A project whose UNIX name is ${SF_PROJECT:-harmonyos-x64}
#      Create it at https://sourceforge.net/directory/create (or request the name if taken)
#   3. That account is admin/developer on the project (File release access)
#   4. An SSH public key added at https://sourceforge.net/auth/shell_services
#      (or an rsync over SSH setup that does not need an interactive password)
#
# Usage:
#   SF_USER=youruser SF_PROJECT=harmonyos-x64 [SF_PATH=v2-preview] scripts/upload-sf.sh [directory]
#
# Destination:
#   ${SF_USER}@frs.sourceforge.net:/home/frs/project/${SF_PROJECT}/${SF_PATH}/
set -euo pipefail
DIR=$(readlink -f "${1:-${RELEASE_DIR:-./release-assets}}")
[ -d "$DIR" ] || { echo "missing directory: $DIR"; exit 1; }
: "${SF_USER:?Set SF_USER to your SourceForge user name}"
SF_PROJECT=${SF_PROJECT:-harmonyos-x64}
SF_PATH=${SF_PATH:-v2-preview}
HOST=frs.sourceforge.net
DEST="${SF_USER}@${HOST}:/home/frs/project/${SF_PROJECT}/${SF_PATH}/"

# Refuse to run interactively waiting for a password: require a usable SSH key
if [ -z "${SSH_AUTH_SOCK:-}" ] && [ ! -f "${HOME}/.ssh/id_ed25519" ] && [ ! -f "${HOME}/.ssh/id_rsa" ] && [ -z "${SF_SSH_KEY:-}" ]; then
  echo "No SSH key or ssh-agent found. Add a key at https://sourceforge.net/auth/shell_services then retry."
  echo "Optional: SF_SSH_KEY=/path/to/key (do not store the key in this repo)."
  exit 2
fi
RSYNC_RSH="ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new"
[ -n "${SF_SSH_KEY:-}" ] && RSYNC_RSH="$RSYNC_RSH -i $SF_SSH_KEY"

shopt -s nullglob
FILES=()
for f in "$DIR"/*.xz "$DIR"/*.zst "$DIR"/*.part-* "$DIR"/SHA256SUMS "$DIR"/*.md; do
  [ -f "$f" ] && FILES+=("$f")
done
[ ${#FILES[@]} -gt 0 ] || { echo "no assets in $DIR"; exit 1; }

echo "rsync -> $DEST"
# Create the remote folder (SFTP mkdir), then rsync. BatchMode: fail instead of asking for a password.
ssh -o BatchMode=yes ${SF_SSH_KEY:+-i "$SF_SSH_KEY"} "${SF_USER}@${HOST}" "mkdir -p /home/frs/project/${SF_PROJECT}/${SF_PATH}" || \
  echo "(mkdir via ssh may be rejected; rsync will try to create the path)"
rsync -avP -e "$RSYNC_RSH" "${FILES[@]}" "$DEST"
echo "Done: https://sourceforge.net/projects/${SF_PROJECT}/files/${SF_PATH}/"
