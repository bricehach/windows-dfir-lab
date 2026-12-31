---
id: DFIR-023
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-023 — BAM, DAM et UserAssist — traces d'activité applicative

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Identifier des traces liées à l'activité applicative dans les ruches Windows, interpréter leurs différences de couverture et les corréler avec des sources de création de processus.

## 1. Cartographie des sources
Le Background Activity Moderator (BAM) et le Desktop Activity Moderator (DAM) sont des composants Windows associés à la gestion d'activité. Les emplacements et données disponibles évoluent selon la build. UserAssist est un artefact du Shell, propre au profil. Il renseigne sur certaines interactions avec des éléments d'interface ; il n'est pas un journal exhaustif des commandes exécutées.

| Source | Emplacement à examiner sur copie | Lecture prudente |
|---|---|---|
| BAM | SYSTEM, ControlSet00x\Services\bam\State\UserSettings ou ancienne variante UserSettings | Activité associée à un SID et à un chemin |
| DAM | SYSTEM, ControlSet00x\Services\dam\State\UserSettings ou variante UserSettings | Couverture variable selon système |
| UserAssist | NTUSER.DAT, Software\Microsoft\Windows\CurrentVersion\Explorer\UserAssist\{GUID}\Count | Interaction Shell associée au profil |

Dans une ruche SYSTEM hors ligne, lire Select\Current pour déterminer le jeu de contrôle actif déclaré à l'acquisition, puis examiner les autres jeux si le contexte le justifie. Ne pas confondre CurrentControlSet, alias sur système actif, avec un nom nécessairement présent dans la ruche. Les chemins BAM peuvent utiliser une notation de périphérique NT ; résoudre le volume à partir des informations de la machine collectée, et non de la station d'analyse.

## 2. Données et limites
Selon le format, BAM/DAM peuvent contenir des valeurs binaires et un temps de dernière activité rapporté par le parseur. UserAssist encode couramment certains noms avec ROT13, un simple décalage alphabétique et non un chiffrement. Des compteurs, durées de focus ou temps peuvent être décodés selon la version. Vérifier la structure avant toute interprétation : ne pas appliquer un offset fixe universel. Le LastWrite d'une clé ne désigne pas nécessairement l'instant précis d'exécution de chaque valeur.

Les valeurs peuvent être absentes ou purgées ; l'activité de processus d'arrière-plan, les applications modernes et les programmes lancés hors du Shell ne sont pas couverts de manière identique. Un chemin enregistré peut ne plus exister. Aucun compteur ne doit être considéré comme un nombre exhaustif de lancements.

## 3. Collecte et analyse
Préserver SYSTEM et ses journaux associés, NTUSER.DAT et ses journaux pour les seuls profils autorisés. Relever les métadonnées, le SID, le fuseau, la build et les empreintes des fichiers. Les journaux de transaction doivent être conservés ; leur rejeu éventuel s'effectue sur copie avec une méthode documentée. Utiliser un analyseur de registre hors ligne et ses plugins BAM et UserAssist, par exemple Registry Explorer et les plugins du mainteneur. Vérifier la version et exporter les champs bruts ainsi que les valeurs décodées.

Pour comparer sur une VM de test, la consultation suivante lit des clés existantes sans les changer. Elle ne remplace pas l'acquisition :

~~~powershell
$Bam = 'HKLM:\SYSTEM\CurrentControlSet\Services\bam\State\UserSettings'
if (Test-Path -LiteralPath $Bam) {
    Get-ChildItem -LiteralPath $Bam | Select-Object Name
}
$Ua = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\UserAssist'
if (Test-Path -LiteralPath $Ua) {
    Get-ChildItem -LiteralPath $Ua | Select-Object Name
}
~~~

Ne pas monter une ruche de preuve en écriture dans le registre du système d'analyse. L'accès à certaines données peut être refusé : documenter le refus sans modifier les ACL de la machine investiguée.

## 4. Laboratoire
Sur une VM, ouvrir une application standard via le menu Démarrer, puis la même application via une commande normale, et noter les heures et le compte. Observer aussi une application lancée en arrière-plan par Windows, sans modifier les services. Acquérir les ruches avant et après. Comparer les entrées BAM/DAM/UserAssist à la télémétrie de création de processus si elle a été configurée avant l'exercice. Les résultats peuvent varier ; une absence n'est pas un échec du laboratoire si elle est expliquée.

## 5. Corrélation
Relier le SID, le chemin normalisé, l'heure et la machine à Prefetch (DFIR-013), Amcache (DFIR-014), SRUM (DFIR-020) et événements 4688/Sysmon 1 lorsqu'ils sont disponibles. Un programme inventorié ou un raccourci présent ne prouve pas son lancement. Le compte corrélé n'identifie pas automatiquement la personne physique. Séparer chaque observation et préciser les sources dépendantes.

## 6. Critères d'acceptation
Produire une matrice indiquant pour chaque lancement de test quelles sources sont concordantes, absentes ou ambiguës. Expliquer les limites de rétention, les différences de couverture et les types de temps. Ne publier que les données fictives.

## Références
- [RegistryPlugins — code des plugins BAM/UserAssist](https://github.com/EricZimmerman/RegistryPlugins)
- [UserAssist — implémentation du parseur](https://github.com/EricZimmerman/RegistryPlugins/blob/master/RegistryPlugin.UserAssist/UserAssist.cs)

## Navigation
- [Index du lot 005](../DFIR-Lot-005-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 004 — NTFS et traces d'activité](../DFIR-Lot-004-index.md)
