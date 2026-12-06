# hp-build — build complet OpenHarmony 7.0 sous WSL2

Scripts exécutés dans Ubuntu-22.04 (WSL2), voir `../docs/hp-wsl2-build.md`.
- `wslconfig` → à copier en `%UserProfile%\.wslconfig` ; `wsl.conf` → `/etc/wsl.conf` dans la distro.
- `01-prereqs.sh`, `02-sync.sh` (repo init/sync/lfs/prébuilts), `03-build.sh` (patch config noyau + `build.sh`).
- `04-publish-results.sh` / `05-wait-and-publish.sh` : publication des journaux et des images, **sans jeton dans le dépôt** (`gh auth login` ou `GH_TOKEN`).
