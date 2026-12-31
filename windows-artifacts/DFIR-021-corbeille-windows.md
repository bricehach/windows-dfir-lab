---
id: DFIR-021
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-021 — Corbeille Windows — traces de suppression et restauration

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
- Distinguer une mise en corbeille d'une suppression définitive et d'un effacement physique.
- Rapprocher les métadonnées de suppression du contenu éventuellement conservé.
- Produire une conclusion chronologique qui ne confond pas compte, personne et action.

## 1. Structure des artefacts
Sur les versions modernes de Windows, la corbeille est généralement organisée sur chaque volume concerné dans le dossier système caché $Recycle.Bin, avec des sous-dossiers identifiés par SID. Lorsqu'un objet est envoyé à la corbeille par un mécanisme compatible, un couple de fichiers peut être créé : $I pour les métadonnées et $R pour l'objet conservé. Pour un dossier, la partie $R peut elle-même contenir une arborescence. Les conventions historiques diffèrent sur les anciennes versions de Windows.

| Source | Donnée exploitée | Limite |
|---|---|---|
| $I | Chemin antérieur, taille déclarée, horodatage de suppression | Ne démontre pas à lui seul l'identité de l'opérateur |
| $R | Contenu ou dossier conservé | Peut être absent, altéré ou incomplet |
| Nom commun du couple | Correspondance entre les deux éléments | Ne pas associer des fichiers de volumes ou SID différents |
| SID du dossier | Contexte du compte | Un compte n'est pas nécessairement une personne unique |
| MFT et USN | État, changements et références | Rétention limitée |

La mise en corbeille n'est pas le comportement universel de toutes les suppressions. Les opérations sur partages distants, supports, applications ou objets trop volumineux dépendent de la configuration et de la méthode. La corbeille vide ne prouve pas l'absence de suppression.

## 2. Collecte et préservation
À partir d'une image acquise légalement ou d'un instantané cohérent, préserver les sous-dossiers pertinents de chaque volume, y compris les éléments associés. Consigner le chemin, le volume, le SID, la build Windows, la source temporelle et la méthode de collecte. Conserver les données brutes en lecture seule et calculer SHA-256 pour les fichiers extraits. Un export CSV ne remplace jamais l'acquisition originale. Ne pas restaurer un objet depuis la corbeille d'une machine faisant l'objet de l'investigation : cela modifie l'état observé.

## 3. Analyse avec RBCmd
Sur une station d'analyse isolée, installer une version officielle de RBCmd compatible avec le runtime. Les chemins ci-dessous supposent une copie d'analyse acquise auparavant.

~~~powershell
New-Item -ItemType Directory -Path 'D:\DFIR\out\recycle' -Force
.\RBCmd.exe -h
.\RBCmd.exe -d 'D:\DFIR\work\RecycleBin' --csv 'D:\DFIR\out\recycle'
~~~

Rapprocher le suffixe du nom $I avec son correspondant $R dans le même SID et volume. Relever les erreurs du parseur, les champs absents, le format temporel réel et la version du format. Si le fichier $R est disponible, hacher son contenu sur la copie sans l'ouvrir dans son application native. Examiner les fichiers inconnus uniquement comme données et dans un environnement isolé.

## 4. Laboratoire
Dans une VM jetable, créer trois documents textuels fictifs ; noter leurs empreintes et les heures UTC. Envoyer un fichier à la corbeille depuis l'Explorateur, restaurer un deuxième après sa mise en corbeille, supprimer un troisième selon une action standard ne passant pas par la corbeille. Acquérir les traces aux étapes pertinentes. Comparer les couples $I/$R effectivement présents, la MFT et le journal USN. Attention : les opérations de restauration et de suppression sont exclusivement réservées à ces données de test.

Résultat attendu : tableau d'observations (pas de valeurs préremplies), comparaison des chemins et empreintes, explication des objets absents et chronologie documentée. La restauration peut modifier la disponibilité des traces ; ce comportement doit être observé et non présumé.

## 5. Raisonnement
Un $I pointant vers un document et portant une date cohérente soutient l'hypothèse d'une mise en corbeille. Un $R correspondant dont l'empreinte concorde avec une copie connue renforce l'identification du contenu. Ni l'un ni l'autre ne prouve l'intention de dissimulation. Vérifier les changements du système de fichiers, les sessions et les événements de processus disponibles. Expliquer les hypothèses concurrentes : nettoyage normal, suppression automatisée, compte partagé ou restauration.

## 6. Critères d'acceptation
Documenter au moins une paire, un cas d'absence et une corroboration par source indépendante. Ne publier que des extraits de laboratoire anonymisés.

## Références
- [RBCmd — documentation du mainteneur](https://github.com/EricZimmerman/RBCmd)
- [Windows Forensic Artifacts — Recycle Bin](https://github.com/Psmths/windows-forensic-artifacts/blob/main/file-activity/recycle-bin-files.md)

## Navigation
- [Index du lot 005](../DFIR-Lot-005-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 004 — NTFS et traces d'activité](../DFIR-Lot-004-index.md)
