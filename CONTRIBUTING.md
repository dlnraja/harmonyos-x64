# Contribuer

Merci ! Ce projet est un **prototype communautaire** : ISO OpenHarmony x86_64 installable (BIOS + UEFI). Voir `SSOT.md` pour l'état courant.

## Avant tout : sécurité
- Testez **uniquement en VM** ou sur un disque dédié jetable. L'installateur efface le disque choisi.
- Ne publiez jamais de jeton, mot de passe, numéro de série ou donnée personnelle dans une issue, un journal ou une PR. Relisez vos journaux (`dmesg`, `serial.log`) avant de les joindre.

## Comment aider
1. **Rapport de compatibilité matérielle** : ouvrez une issue « Hardware compatibility report » (modèle fourni).
2. **Bug de démarrage** : issue « Boot bug » avec firmware (BIOS/UEFI), type de disque (AHCI/NVMe/virtio), GPU, RAM, journal série si possible.
3. **Code** : PR petites et ciblées. Scripts shell : `bash -n` et idéalement `shellcheck`. Décrivez comment vous avez testé (commande QEMU, résultat, capture).
4. **Docs** : corrections et traductions bienvenues (README en français, documents `docs/`).

## Règles pour les PR
- Pas de binaires volumineux dans git (ISO, images, noyaux) : ils vont dans les Releases (voir `.gitignore`).
- Mettez à jour `SSOT.md` (état, matrice, décisions datées) si votre changement modifie un résultat.
- En contribuant, vous acceptez que votre contribution soit publiée sous Apache-2.0.
