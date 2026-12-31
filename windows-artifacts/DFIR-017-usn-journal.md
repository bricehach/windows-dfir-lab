---
id: DFIR-017
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-017 — USN Journal — changements du système de fichiers

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Utilisation exclusivement dans un périmètre autorisé. Sources consultées le 31/12/2026.

## Objectifs
Comprendre la journalisation des changements NTFS, interpréter les raisons USN et corréler ces enregistrements avec la MFT sans attribuer abusivement une action à un compte.

## 1. Fonctionnement
Le journal de changements est propre à un volume. Les enregistrements portent un numéro USN lié à leur position dans le flux, des références au fichier et au parent, un nom, des indicateurs de raison et, selon la version du format, des champs temporels. Le flux principal à acquérir est $Extend\$UsnJrnl:$J. Les anciens enregistrements peuvent être éliminés pour contenir la taille du journal. Une nouvelle instance du journal n'est pas la continuation garantie de l'ancienne.

| Raison | Lecture possible | Limite |
|---|---|---|
| FILE_CREATE | Création d'un objet | N'indique pas l'application à elle seule |
| DATA_EXTEND / DATA_OVERWRITE | Changement de données | Pas de contenu ni de quantité exacte |
| RENAME_OLD_NAME / RENAME_NEW_NAME | Noms autour d'un renommage | La paire peut être incomplète |
| FILE_DELETE | Suppression signalée | Pas nécessairement effacement physique |
| CLOSE | Fermeture associée à des raisons accumulées | Pas un événement d'exécution |

Les drapeaux sont combinables. Plusieurs changements peuvent être regroupés ; ne pas compter les entrées comme autant d'actions utilisateur. Le champ SecurityId n'est pas le SID de l'auteur de l'action : il ne suffit pas à attribuer un changement.

## 2. Acquisition
Sur une VM autorisée uniquement, une interrogation logique du journal permet de constater sa couverture. Elle n'est pas une acquisition brute et un système actif continue d'écrire. Stocker les sorties sur un volume de collecte différent, jamais sur le volume source si possible.

~~~powershell
fsutil usn queryjournal C:
fsutil usn readjournal C: | Out-File -LiteralPath 'D:\DFIR\out\usn-live.txt' -Encoding utf8
~~~

Ces commandes nécessitent un journal accessible et peuvent nécessiter une élévation. Sans journal, noter la limite ; ne pas en créer dans le cadre d'une investigation. Consigner Journal ID, First USN et Next USN, heures UTC de début et fin. Préférer une acquisition hors ligne préservant le flux $J et la MFT du même volume, à un instant cohérent. Noter les éventuelles zones non acquises et hacher les copies.

## 3. Analyse du flux acquis
~~~powershell
New-Item -ItemType Directory -Path 'D:\DFIR\out\usn' -Force
Get-FileHash -LiteralPath 'D:\DFIR\work\$J' -Algorithm SHA256
.\MFTECmd.exe -h
.\MFTECmd.exe -f 'D:\DFIR\work\$J' --csv 'D:\DFIR\out\usn'
~~~

L'outil détecte le type de fichier selon son contenu. Les exports varient selon la version. Vérifier format des références, dates, drapeaux, volume et champs vides. Trier par USN dans une même instance du journal ; convertir les dates UTC sans changer les valeurs originales. Rapprocher les références complètes avec la MFT pour retrouver les chemins, sans supposer que le nom actuel du parent était forcément son nom historique.

## 4. Exercice
Créer sur une VM de test un fichier textuel, le modifier, le renommer dans le même dossier puis supprimer une copie. Consigner les heures, puis collecter les données. Établir un tableau : USN, raison, référence complète, parent, nom, heure UTC, interprétation et corroboration. Rechercher une paire de renommage, puis comparer avec les enregistrements MFT. Si la paire n'est pas présente, documenter le manque plutôt que de l'inventer.

## 5. Cas d'enquête
Une série de renommages et d'écritures peut justifier une hypothèse d'activité automatisée, mais aussi un outil de synchronisation ou une opération légitime sur des fichiers. Délimiter les dossiers et la période, comparer au comportement normal, chercher les processus et les journaux de sécurité disponibles. Les traces USN n'indiquent ni le contenu avant/après, ni la destination réseau des données, ni le processus responsable par elles-mêmes. Ne jamais utiliser un volume de production comme terrain de test.

## 6. Critères de validation
- Reconstituer une séquence de changements avec des références complètes.
- Expliquer le regroupement des raisons et la perte d'historique.
- Identifier la couverture observée, puis distinguer observation et attribution.

## Références
- [Microsoft — Change Journal Records](https://learn.microsoft.com/en-us/windows/win32/fileio/change-journal-records)
- [Microsoft — fsutil usn](https://learn.microsoft.com/en-gb/windows-server/administration/windows-commands/fsutil-usn)
- [MFTECmd](https://github.com/EricZimmerman/MFTECmd)

## Navigation
- [Index du lot 004](../DFIR-Lot-004-index.md)
- [DFIR-004 — Collecte et préservation](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
