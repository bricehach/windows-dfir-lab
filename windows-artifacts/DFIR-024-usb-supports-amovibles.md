---
id: DFIR-024
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-024 — USB — périphériques, volumes et supports amovibles

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Reconstituer les indices de présence et d'installation d'un périphérique USB, rapprocher une instance matérielle d'un volume et distinguer connexion, montage et transfert effectif de données.

## 1. Sources de preuve
Les artefacts Windows sont répartis entre le registre, les journaux d'installation, les journaux d'événements et les traces de fichiers. Les champs varient selon le type de périphérique et selon les pilotes. Une souris, un téléphone MTP, un lecteur ou un stockage USB n'ont pas la même couverture forensique.

| Source | Emplacement typique | Valeur |
|---|---|---|
| Enum\USB et Enum\USBSTOR | SYSTEM, jeu de contrôle concerné | Identifiants d'instance et de périphérique |
| MountedDevices | SYSTEM | Correspondances historiques de volumes/lettres, à contextualiser |
| MountPoints2 | NTUSER.DAT, Software\Microsoft\Windows\CurrentVersion\Explorer\MountPoints2 | Contexte de montage associé au profil |
| SetupAPI.dev.log | %SystemRoot%\inf | Opérations d'installation de périphériques et pilotes |
| LNK et Jump Lists | Profil | Références à des objets ou volumes, pas preuve de transfert |
| MFT et USN | Sur le volume NTFS acquis | Changements de fichiers dans la couverture disponible |

Un identifiant d'instance peut comprendre un numéro de série fourni par le matériel ou une valeur générée ; vérifier sa nature. Une lettre de lecteur est réutilisable et n'est pas un identifiant unique. Les numéros de série de volume et de périphérique physique ne désignent pas la même chose. La présence d'un périphérique dans le registre peut refléter une installation ancienne, sans connexion au moment de la collecte.

## 2. Préservation
Acquérir SYSTEM, SOFTWARE selon besoin, les ruches NTUSER.DAT pertinentes avec leurs journaux, SetupAPI.dev.log et les EVTX autorisés. Si le support est disponible et que le mandat le permet, acquérir son image selon la méthode forensique appropriée avec protection en écriture. Ne pas brancher un support suspect sur un poste ordinaire ; éviter l'exécution automatique et l'accès en écriture. Hacher les acquisitions et consigner les identifiants, les heures et la chaîne de conservation. Ne jamais publier les identifiants réels ni les noms de documents.

## 3. Consultation logique sur VM
Les commandes suivantes illustrent une interrogation locale en lecture seule, sans prétendre inventorier toutes les installations passées :

~~~powershell
Get-PnpDevice -PresentOnly |
    Where-Object { $_.InstanceId -match '^USB' } |
    Select-Object Class, FriendlyName, InstanceId, Status

Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\MountedDevices'
~~~

Sur copie du journal, rechercher un identifiant d'instance connu du scénario, en utilisant une recherche littérale et non une expression régulière :

~~~powershell
$Instance = 'IDENTIFIANT_FICTIF_A_REMPLACER'
Select-String -LiteralPath 'D:\DFIR\work\setupapi.dev.log' -Pattern $Instance -SimpleMatch -Context 3, 5
~~~

Lire l'intégralité de la section d'installation correspondante, notamment ses limites et le résultat ; un extrait filtré peut manquer le contexte. Les dates de SetupAPI et des autres sources ne doivent pas être supposées UTC ; relever la configuration temporelle et la sémantique du format. Un journal d'installation n'est pas un journal de toutes les insertions.

## 4. Exercice
Utiliser un support de test autorisé et dépourvu de données sensibles dans une VM équipée d'un mécanisme de connexion contrôlé. Noter les heures UTC de connexion, montage, création d'un fichier texte fictif sur le support, éjection, reconnexion. Acquérir les traces à plusieurs étapes et relever les identifiants de volume. Comparer l'installation initiale et la reconnexion, puis les métadonnées du fichier sur le support. Ne pas reproduire sur un périphérique client ou de preuve.

## 5. Scénario d'investigation
Une référence LNK vers un document associé à un volume amovible et une entrée d'installation peuvent étayer la présence d'un support et l'association d'un chemin. Elles ne prouvent pas que le document a été copié sur ce support. Chercher des métadonnées du support lui-même, empreintes de contenu, journalisation de fichiers, audit ou EDR ; expliquer ce qui n'a pas été acquis. Une utilisation légitime est une hypothèse alternative à examiner.

## 6. Critères d'acceptation
Construire une matrice périphérique / instance / volume / profil / source temporelle. Décrire séparément installation, présence, montage et activité de fichier. Justifier chaque rapprochement et son degré de confiance.

## Références
- [Microsoft — SetupAPI Device Installation Log Entries](https://learn.microsoft.com/en-gb/windows-hardware/drivers/install/setupapi-device-installation-log-entries)
- [Microsoft — SetupAPI Text Logs](https://learn.microsoft.com/windows-hardware/drivers/install/setupapi-text-logs)

## Navigation
- [Index du lot 005](../DFIR-Lot-005-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 004 — NTFS et traces d'activité](../DFIR-Lot-004-index.md)
