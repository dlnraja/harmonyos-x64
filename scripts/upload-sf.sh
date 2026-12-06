#!/bin/bash
# Upload release assets to SourceForge File Release System via rsync over SSH.
# Does not prompt for a password and never prints or copies the private key.
#
# Prerequisites (project owner):
#   1. SourceForge account with File release access on ${SF_PROJECT:-harmonyos-x64}
#   2. SSH public key registered at https://sourceforge.net/auth/shell_services
#   3. SF_USER, and SF_SSH_KEY=/path/to/private_key (chmod 600, outside git)
#      or an already-loaded ssh-agent key
#
# Usage:
#   SF_USER=dlnraja SF_PROJECT=harmonyos-x64 SF_PATH=v2-preview \
#     SF_SSH_KEY=/path/to/ed25519 scripts/upload-sf.sh [directory]
#
# Destination:
#   ${SF_USER}@frs.sourceforge.net:/home/frs/project/${SF_PROJECT}/${SF_PATH}/
#
# If local DNS rewrites frs.sourceforge.net to a proxy in 198.18.0.0/15 (SSH will
# fail), set SF_HOST_IP to the real A record (currently 216.105.38.21).
set -euo pipefail
DIR=$(readlink -f "${1:-${RELEASE_DIR:-./release-assets}}")
[ -d "$DIR" ] || { echo "missing directory: $DIR"; exit 1; }
: "${SF_USER:?Set SF_USER to your SourceForge user name}"
SF_PROJECT=${SF_PROJECT:-harmonyos-x64}
SF_PATH=${SF_PATH:-v2-preview}
HOST=${SF_HOST:-frs.sourceforge.net}
HOST_IP=${SF_HOST_IP:-}
DEST="${SF_USER}@${HOST}:/home/frs/project/${SF_PROJECT}/${SF_PATH}/"

SSH_OPTS="-o BatchMode=yes -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes"
if [ -n "${SF_SSH_KEY:-}" ]; then
  [ -f "$SF_SSH_KEY" ] || { echo "SF_SSH_KEY is set but the file is missing"; exit 2; }
  SSH_OPTS="$SSH_OPTS -i $SF_SSH_KEY"
elif [ -z "${SSH_AUTH_SOCK:-}" ] && [ ! -f "${HOME}/.ssh/id_ed25519" ] && [ ! -f "${HOME}/.ssh/id_rsa" ]; then
  echo "No SSH key or ssh-agent found. Set SF_SSH_KEY=/path/to/key (do not store the key in this repo)."
  echo "Register the public key at https://sourceforge.net/auth/shell_services"
  exit 2
fi
if [ -n "$HOST_IP" ]; then
  SSH_OPTS="$SSH_OPTS -o HostName=$HOST_IP -o HostKeyAlias=$HOST"
  echo "Using $HOST via $HOST_IP (HostKeyAlias=$HOST)"
fi
RSYNC_RSH="ssh $SSH_OPTS"

shopt -s nullglob
FILES=()
for f in "$DIR"/*.xz "$DIR"/*.zst "$DIR"/*.part-* "$DIR"/SHA256SUMS "$DIR"/*.md; do
  [ -f "$f" ] && FILES+=("$f")
done
[ ${#FILES[@]} -gt 0 ] || { echo "no assets in $DIR"; exit 1; }

echo "rsync -> $DEST"
printf '  %s\n' "${FILES[@]##*/}"

# FRS is a restricted shell: mkdir over ssh usually fails; rsync can still create the folder.
ssh $SSH_OPTS "${SF_USER}@${HOST}" "mkdir -p /home/frs/project/${SF_PROJECT}/${SF_PATH}" || \
  echo "(remote mkdir skipped or rejected; rsync will create the path if allowed)"

rsync -avPL --chmod=Da+rx,Fa+r -e "$RSYNC_RSH" "${FILES[@]}" "$DEST"
echo "Done: https://sourceforge.net/projects/${SF_PROJECT}/files/${SF_PATH}/"
