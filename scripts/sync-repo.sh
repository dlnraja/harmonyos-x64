#!/bin/bash
# Commit + push de SSOT.md, docs, scripts (et hp-build, src, kernel, tests-logs, README, licences) vers origin.
# Usage : scripts/sync-repo.sh ["message de commit"]
#   SRC=/chemin/vers/espace-de-travail  → recopie d'abord scripts/ src/ hp-build/ depuis cet espace (sans effacer).
# Aucun jeton n'est lu ni stocké ici : l'authentification git/gh de la machine est utilisée.
set -eu
cd "$(cd "$(dirname "$0")/.." && pwd)"
if [ -n "${SRC:-}" ]; then
  for d in scripts src hp-build; do [ -d "$SRC/$d" ] && rsync -a "$SRC/$d/" "$d/"; done
fi
# Garde-fou : refuse de pousser un fichier suspect (jetons, binaires volumineux)
if grep -rIlE '(ghp|gho|ghs|github_pat)_[A-Za-z0-9_]{20,}|BEGIN (RSA|OPENSSH|EC) PRIVATE KEY' --exclude-dir=.git . | grep -q .; then
  echo "ABANDON : motif de secret détecté"; grep -rIlE '(ghp|gho|ghs|github_pat)_[A-Za-z0-9_]{20,}|BEGIN (RSA|OPENSSH|EC) PRIVATE KEY' --exclude-dir=.git .; exit 1
fi
sed -i -E "s/^(\*\*Dernière synchronisation du dépôt :\*\*).*/\1 $(date '+%Y-%m-%d %H:%M %Z')/" SSOT.md || true
git add SSOT.md README.md NOTICE LICENSE CONTRIBUTING.md .gitignore docs scripts src hp-build kernel tests-logs .github
BIG=$(git diff --cached --name-only | while read f; do [ -f "$f" ] && [ "$(stat -c %s "$f")" -gt 5000000 ] && echo "$f"; done || true)
[ -z "$BIG" ] || { echo "ABANDON : fichiers > 5 Mo : $BIG"; git reset -q; exit 1; }
if git diff --cached --quiet; then echo "Rien à pousser."; exit 0; fi
git commit -qm "${1:-sync: $(date '+%Y-%m-%d %H:%M %Z')}"
git push -q origin HEAD && echo "poussé : $(git rev-parse --short HEAD)"
