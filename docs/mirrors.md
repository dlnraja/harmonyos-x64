# Miroirs de téléchargement (Internet Archive, SourceForge)

Les ISO ne sont pas dans git. Le miroir **primaire** est la release GitHub
[`v2-preview`](https://github.com/dlnraja/harmonyos-x64/releases/tag/v2-preview).
**Internet Archive est disponible** : https://archive.org/details/harmonyos-x64-v2-preview
(`scripts/upload-ia.sh`). SourceForge est préparé (`scripts/upload-sf.sh`) mais pas encore
alimenté. Aucun secret n'est stocké dans le dépôt.

## Internet Archive

- Item **v2-preview** : https://archive.org/details/harmonyos-x64-v2-preview
  (`mediatype=software`, licence Apache-2.0, collection attribuée par IA : `opensource`).
- Téléchargement du `.xz` : https://archive.org/download/harmonyos-x64-v2-preview/openharmony-x86_64-installer-v2.iso.xz
  (la page item en HTTP 200 suffit ; le lien de téléchargement peut rester en 403 le temps du traitement IA).

### Secrets GitHub (pour les releases futures)
Ne jamais les commiter. Le propriétaire du dépôt doit les créer **à la main**
(Settings → Secrets and variables → Actions), on ne les crée pas depuis les scripts :

| Secret | Contenu |
|---|---|
| `IA_ACCESS_KEY` | clé Access S3 (https://archive.org/account/s3.php) |
| `IA_SECRET_KEY` | clé Secret S3 |

Si les deux secrets sont présents, les workflows `kernel-and-iso.yml` et
`full-ohos-build-selfhosted.yml` (tags uniquement) et `hp-build/04-publish-results.sh`
appellent `scripts/upload-ia.sh` (l'item sera `harmonyos-x64-<tag>`).
Sans ces secrets, l'étape est simplement ignorée.

En local / sur le PC de build : `export IA_CONFIG_FILE=/chemin/vers/ia.ini`
(chmod 600, hors dépôt) ou les mêmes variables d'environnement.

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
