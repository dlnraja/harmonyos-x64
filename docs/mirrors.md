# Miroirs de téléchargement (Internet Archive, SourceForge)

Les ISO ne sont pas dans git. Le miroir **primaire** est la release GitHub
[`v2-preview`](https://github.com/dlnraja/harmonyos-x64/releases/tag/v2-preview).
Les miroirs Internet Archive et SourceForge sont **préparés** (`scripts/upload-ia.sh`,
`scripts/upload-sf.sh`) mais **pas encore alimentés** : les comptes et identifiants
sont gérés par le propriétaire du projet, pas par les scripts (aucun secret dans le dépôt).

## Internet Archive

- Identifiant d'item prévu : `harmonyos-x64-v2-preview`
  → URL future : https://archive.org/details/harmonyos-x64-v2-preview
- `mediatype=software`, licence Apache-2.0 (`licenseurl` vers apache.org).
- Collection proposée : `open_source_software` (ajustable si IA la refuse).

### Ce dont le propriétaire a besoin
1. Un compte https://archive.org (création manuelle dans le navigateur).
2. Les **clés S3** : https://archive.org/account/s3.php (Access Key + Secret Key).
3. Installer le CLI : `pipx install internetarchive` (ou `pip install --user internetarchive`).
4. Configurer **hors dépôt** :
   - `ia configure` (écrit `~/.config/internetarchive/ia.ini` ou `~/.config/ia.ini`), ou
   - `export IA_ACCESS_KEY=... IA_SECRET_KEY=...` dans le shell (jamais dans git).
5. Lancer, depuis une machine authentifiée, avec le dossier des assets (`.xz`, `.zst` éventuel, `.part-*`, `SHA256SUMS`) :
   ```bash
   scripts/upload-ia.sh /chemin/vers/assets
   # ou : IA_ITEM=harmonyos-x64-v2-preview RELEASE_DIR=/chemin scripts/upload-ia.sh
   ```
Le script refuse de demander un mot de passe : s'il n'est pas configuré, il s'arrête avec le mode d'emploi.

## SourceForge

- Nom UNIX de projet prévu : `harmonyos-x64`
  → URL future : https://sourceforge.net/projects/harmonyos-x64/files/v2-preview/
- Dépôt FRS : `frs.sourceforge.net:/home/frs/project/harmonyos-x64/v2-preview/`
- Transfert : `rsync` par SSH (repli SFTP implicite via rsync). `BatchMode=yes` : pas de saisie de mot de passe.

### Ce dont le propriétaire a besoin
1. Un compte SourceForge (création manuelle).
2. **Créer le projet** `harmonyos-x64` : https://sourceforge.net/directory/create
   (si le nom est pris, choisir un nom proche et passer `SF_PROJECT=...`).
3. Droits **admin / File release** sur ce projet.
4. Une **clé SSH** ajoutée sur https://sourceforge.net/auth/shell_services
   (l'agent SSH doit être chargé, ou `SF_SSH_KEY=/chemin/vers/clé` — jamais dans le dépôt).
5. Lancer :
   ```bash
   SF_USER=votre_identifiant SF_PROJECT=harmonyos-x64 SF_PATH=v2-preview \
     scripts/upload-sf.sh /chemin/vers/assets
   ```

## Fichiers à envoyer
Le `.xz` (recommandé, < 2 GiB), éventuellement le `.zst`, `SHA256SUMS`, et les `.part-00` / `.part-01` en repli.
Ne pas envoyer l'ISO brute de 2,3 Go si le miroir a une limite basse ; le `.xz` suffit avec les parties en secours.

## Après publication
Mettre à jour le README (section « Téléchargements ») : remplacer « bientôt » par les URL réelles, et noter la date dans `SSOT.md`.
