# Lot 006 — Memory Forensics Windows

Statut : brouillon, exercices à valider en VM. Version 0.1.0, 31/12/2026.

- [DFIR-026 — Fondamentaux de l'investigation mémoire Windows](windows-artifacts/DFIR-026-fondamentaux-memoire.md)
- [DFIR-027 — Acquisition et préservation de la mémoire vive](windows-artifacts/DFIR-027-acquisition-memoire.md)
- [DFIR-028 — Volatility 3 — environnement et premières analyses](windows-artifacts/DFIR-028-volatility3.md)
- [DFIR-029 — Investigation des processus en mémoire](windows-artifacts/DFIR-029-processus-memoire.md)
- [DFIR-030 — Investigation des connexions réseau en mémoire](windows-artifacts/DFIR-030-reseau-memoire.md)

## Exercice transversal
Sur une VM isolée sans comptes personnels, documenter l'ouverture d'une application standard et une communication avec un serveur de formation local. Acquérir la mémoire uniquement si l'outil est compatible et la capture autorisée. Préserver l'image, identifier le système avec Volatility, comparer pslist, psscan et pstree, puis corréler netscan avec les journaux de test. Produire un manifeste SHA-256, une chronologie UTC et une conclusion distinguant observations, hypothèses et limites. Ne pas publier d'images mémoire ou de secrets.

[Lot 005](DFIR-Lot-005-index.md) · [Retour à l'index général](README.md)
