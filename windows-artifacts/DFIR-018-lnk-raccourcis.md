---
id: DFIR-018
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-018 — LNK — raccourcis et références aux fichiers

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Utilisation exclusivement dans un périmètre autorisé. Sources consultées le 31/12/2026.

## Objectifs
Analyser les raccourcis Windows sans les ouvrir, distinguer les métadonnées du raccourci de celles de sa cible et identifier une piste d'activité sans surinterprétation.

## 1. Structure
Un Shell Link est un fichier binaire qui décrit une référence à un objet. Il peut être créé manuellement, automatiquement par Windows, ou produit par une application. Il peut également se trouver dans d'autres conteneurs. Les éléments éventuels incluent un en-tête, une liste d'identifiants d'objets, des informations de liaison, des chaînes et des blocs supplémentaires. Les champs présents dépendent de la nature de la référence et de la méthode de création.

| Champ | Valeur d'investigation | Limite |
|---|---|---|
| Chemin local / réseau | Piste sur l'objet visé | Cible potentiellement déplacée |
| Temps de cible dans l'en-tête | Métadonnées enregistrées dans le lien | Pas les temps du fichier LNK lui-même |
| Identifiant de volume | Corrélation avec un support | Pas un identifiant matériel universel |
| Arguments et répertoire de travail | Contexte prévu du raccourci | Ne prouve pas une exécution |
| Données de suivi | Indices sur l'origine de l'objet | Champs facultatifs, pas une attribution certaine |

Un raccourci ne prouve pas qu'un fichier a été lu ni qu'un processus a été lancé. Les valeurs internes peuvent être anciennes ou fournies par le créateur du fichier.

## 2. Sources et collecte
Dans chaque profil autorisé, examiner notamment %APPDATA%\Microsoft\Windows\Recent, le bureau et les dossiers explicitement concernés. Le chemin réel du profil peut différer des valeurs par défaut. Recueillir le lien avec ses métadonnées de système de fichiers indépendamment des données binaires internes. Noter le SID du profil, le volume, le chemin d'origine et l'heure de collecte. Conserver une acquisition en lecture seule et analyser une copie. Ne pas double-cliquer sur un LNK inconnu ni demander à Windows de résoudre sa cible : elle peut être inaccessible ou pointer hors du laboratoire.

## 3. Traitement hors ligne
~~~powershell
Get-FileHash -LiteralPath 'D:\DFIR\work\Recent\rapport.lnk' -Algorithm SHA256
New-Item -ItemType Directory -Path 'D:\DFIR\out\lnk' -Force
.\LECmd.exe -h
.\LECmd.exe -d 'D:\DFIR\work\Recent' --csv 'D:\DFIR\out\lnk'
~~~

Le nom rapport.lnk est fictif. Identifier dans les résultats les chemins, les informations de volume, les temps de cible et les métadonnées externes si disponibles. Le parseur peut signaler une structure corrompue ; conserver cette information. La résolution d'un nom de machine ou d'un partage réseau n'est pas nécessaire pour examiner les chaînes statiques et ne doit pas être tentée sur des cibles inconnues.

## 4. Laboratoire
Dans une VM hors réseau contenant seulement des données fictives, créer un texte et un raccourci local par l'interface Windows. Ouvrir le texte directement depuis son dossier, noter l'heure, puis créer un second raccourci sans ouvrir sa cible. Acquérir les LNK et comparer le champ de cible, les dates internes et les dates du fichier LNK. Renommer ensuite le texte dans la VM et analyser de nouveau les liens acquis, sans les suivre. Certaines applications n'alimentent pas Recent : le constater sans forcer une trace.

Livrables : deux empreintes SHA-256, tableau de comparaison, journal d'actions UTC, capture d'export anonymisée. Comparer les résultats au scénario connu et expliquer pourquoi l'existence des deux raccourcis ne démontre pas deux ouvertures.

## 5. Investigation et confidentialité
Une référence vers un support amovible justifie une recherche dans les artefacts USB et les métadonnées du volume ; elle ne démontre pas une copie vers ce support. Un chemin de partage peut suggérer une ressource à examiner si autorisée. Un raccourci contenant des données inattendues appelle une analyse statique et une corrélation avec la télémétrie, sans exécuter la cible. Dans tout rapport public, masquer noms d'utilisateurs, chemins personnels, identifiants de volume et ressources internes ; les éléments bruts restent dans le dossier de preuve.

## 6. Critères de validation
Distinguer trois catégories de temps (cible, raccourci, activité corroborée), expliquer deux origines possibles d'un LNK et fournir une conclusion prudente appuyée sur une deuxième source.

## Références
- [Microsoft — spécification MS-SHLLINK](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-shllink)
- [LECmd — documentation et versions](https://github.com/EricZimmerman/LECmd)

## Navigation
- [Index du lot 004](../DFIR-Lot-004-index.md)
- [DFIR-004 — Collecte et préservation](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
