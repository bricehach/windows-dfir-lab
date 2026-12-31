---
title: "Registre Windows — ruches et artefacts forensiques"
id: DFIR-015
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-015 — Registre Windows — ruches et artefacts forensiques

> Niveau avancé. Document original relu sur sources officielles le 31/12/2026. Commandes à tester sur une VM autorisée; résultats attendus, non mesurés.

## Objectifs
Comprendre l'organisation des ruches, distinguer vue logique et fichier d'acquisition, puis examiner des métadonnées sans modifier le système.

## 1. Architecture
Le registre Windows est une base hiérarchique de configuration organisée en clés et valeurs. Une ruche est un ensemble logique chargé avec des fichiers de support. HKEY_LOCAL_MACHINE et HKEY_USERS exposent des portions du registre; HKEY_CURRENT_USER représente le profil de l'utilisateur courant. Certaines clés correspondent à des vues, alias ou mécanismes de redirection.

| Ruche / source | Intérêt DFIR | Limite |
|---|---|---|
| SYSTEM | Configuration, services, périphériques, ControlSets | Contexte de démarrage |
| SOFTWARE | Inventaire et configuration des applications | Entrée ≠ exécution |
| NTUSER.DAT | Paramètres et traces relatives au profil | Profil ≠ personne |
| UsrClass.dat | Données de classes et artefacts utilisateur | Dépend de la version et du profil |
| SAM / SECURITY | Informations très sensibles | Hors périmètre du laboratoire |

Les fichiers principaux de plusieurs ruches système se trouvent généralement dans %SystemRoot%\System32\config et les ruches utilisateur dans leur profil. Les journaux de transaction (.LOG1/.LOG2 notamment) peuvent être nécessaires à une interprétation cohérente hors ligne; préserver les fichiers associés selon la méthode autorisée.

## 2. Métadonnées et chronologie
Une clé possède une date LastWrite, mais toutes les valeurs ne disposent pas de dates individuelles. Une modification de clé ne montre donc pas automatiquement quelle valeur a changé. Les timestamps intégrés dans les données peuvent avoir une autre sémantique. Normaliser en UTC, identifier la source et vérifier la signification de chaque date.

Pour SYSTEM, CurrentControlSet est une vue de l'ensemble de contrôle actif sur un hôte live. Hors ligne, interpréter Select et les ControlSet### appropriés. Ne pas choisir automatiquement le premier ensemble.

## 3. Laboratoire de lecture limitée
Sur une VM autorisée, examiner la configuration de version de Windows et la sélection du contrôle système. Ces commandes ne modifient pas le registre.

~~~powershell
$os = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$os | Select-Object ProductName,DisplayVersion,CurrentBuild,UBR
Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\Select' |
    Select-Object Current,Default,LastKnownGood,Failed
~~~
Noter les champs absents. ProductName peut présenter des différences de libellé selon les versions; confronter à la build et à une source système indépendante.

## 4. Acquisition hors ligne
Utiliser une méthode approuvée pour l'acquisition cohérente des ruches et fichiers auxiliaires. Noter état de l'hôte, méthode, horodatage et intégrité. La copie de fichiers actifs peut être refusée ou incohérente. Un export logique .reg n'est pas équivalent à une ruche binaire accompagnée de ses journaux.

Exemple de vérification sur un dossier de travail acquis au préalable :
~~~powershell
$dir=Read-Host 'Dossier de copies de ruches autorisees'
if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
    throw 'Dossier absent'
}
Get-ChildItem -LiteralPath $dir -File |
    Where-Object Name -Match '^(SYSTEM|SOFTWARE)(\.LOG[12])?$' |
    Get-FileHash -Algorithm SHA256
~~~
Le filtre est intentionnellement limité. Ne pas publier des ruches réelles ou des fichiers d'identité.

## 5. Outils
RECmd (Eric Zimmerman) analyse notamment des clés et valeurs dans des ruches hors ligne; consulter la documentation de la version. Le rejeu des journaux peut produire une ruche dérivée : effectuer ces opérations sur des copies distinctes, conserver les originaux et consigner méthode, journaux appliqués et empreintes. Ne pas monter les ruches de preuves dans le registre de la machine d'analyse par commodité.

## 6. Exercice synthétique
Une clé fictive porte une date LastWrite récente et trois valeurs. Peut-on déduire laquelle a changé et qui l'a modifiée ?
**Corrigé :** non sur cette seule base. Rechercher une télémétrie de modification autorisée, des événements Sysmon pertinents, des versions ou copies précédentes. Distinguer l'observation de l'attribution à une personne.

## 7. Restitution
Indiquer ruche, clé, source, build, parseur/version, valeur pertinente et nature de l'horodatage. Séparer observation, hypothèse, corroboration et conclusion. Les exports de registre peuvent révéler données personnelles et configurations privées; utiliser des exemples synthétiques autorisés.

## Sources
- [Microsoft Learn — Registry Hives](https://learn.microsoft.com/en-us/windows/win32/sysinfo/registry-hives)
- [Eric Zimmerman — RECmd et rla](https://github.com/EricZimmerman/RECmd)
- [DFIR-014 — Amcache et Shimcache](DFIR-014-amcache-shimcache.md)
- [DFIR-001 — Méthodologie](../dfir-fundamentals/DFIR-001-methodologie-investigation.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
