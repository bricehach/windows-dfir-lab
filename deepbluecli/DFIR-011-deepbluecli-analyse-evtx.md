---
title: "DeepBlueCLI — triage et analyse EVTX"
id: DFIR-011
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-011 — DeepBlueCLI — triage et analyse EVTX

> Niveau intermédiaire. Document original relu sur sources officielles le 31/12/2026. Commandes à tester sur une VM autorisée; résultats attendus, non mesurés.

## Objectifs
Identifier le rôle de DeepBlueCLI, préparer un corpus EVTX et vérifier les alertes dans la source.

## 1. Positionnement
DeepBlueCLI est un projet PowerShell de SANS Blue Team qui applique des recherches et heuristiques à des journaux Windows. Il est utile pour orienter un triage, mais ses résultats dépendent de la version, des fichiers de règles, de la qualité des journaux et de la configuration de l'audit.

| Outil | Finalité | Limite |
|---|---|---|
| Get-WinEvent | Interroger les événements | Hypothèses à formuler |
| DeepBlueCLI | Repérer des activités intéressantes | Couverture des heuristiques |
| Hayabusa / Chainsaw | Recherche et chronologie par règles | Versions, mapping et corpus |

Une correspondance n'établit pas à elle seule une compromission. L'absence d'alerte ne prouve pas l'absence d'incident.

## 2. Prérequis
Utiliser une VM autorisée, une copie EVTX issue de DFIR-004 et la distribution officielle du projet. Conserver le répertoire complet, car des ressources auxiliaires peuvent être nécessaires. Noter le commit ou la version, la provenance et les empreintes.

Relire le script et ses ressources avant exécution. Ne pas désactiver Defender ni contourner les politiques d'exécution. En cas de blocage, arrêter et demander une procédure approuvée. Certains exemples tiers peuvent contenir des traces sensibles : ne pas les télécharger ou republier automatiquement.

## 3. Préparer l'analyse
~~~powershell
$script = Read-Host 'Chemin absolu vers DeepBlue.ps1'
$evtx = Read-Host 'Chemin de la copie EVTX autorisee'
if (-not (Test-Path -LiteralPath $script -PathType Leaf)) {
    throw 'Script absent'
}
if (-not (Test-Path -LiteralPath $evtx -PathType Leaf)) {
    throw 'EVTX absent'
}
Get-FileHash -LiteralPath $script,$evtx -Algorithm SHA256
Get-ExecutionPolicy -List
~~~
L'empreinte identifie le fichier, mais n'authentifie pas sa provenance sans référence fiable. Les politiques sont seulement consultées.

## 4. Analyse hors ligne
La documentation officielle illustre l'option -file. Exécuter uniquement après revue et conformément aux autorisations locales.

~~~powershell
Push-Location (Split-Path -Parent $script)
try {
    & $script -file $evtx
} finally {
    Pop-Location
}
~~~
Consigner erreurs et avertissements. La sortie peut être vide; identifier les propriétés réellement produites par la version avant d'automatiser un export.

## 5. Vérifier la source
Si l'outil signale un événement, relever hôte, canal, date, ID et références disponibles. Exemple de recherche complémentaire pour un journal contenant des échecs de connexion :

~~~powershell
Get-WinEvent -FilterHashtable @{
    Path=$evtx; Id=4625
} -MaxEvents 20 |
    Select-Object TimeCreated,Id,ProviderName,RecordId
~~~
La limite de vingt événements ne représente pas un inventaire exhaustif. Vérifier les dates, les fournisseurs, les champs et les événements agrégés. Ne pas partager les messages complets ou identifiants réels.

## 6. Exercice synthétique
Un compte de service produit douze échecs pendant une maintenance. Une heuristique signale une activité inhabituelle. Comment qualifier la détection ?
**Corrigé :** confirmer les événements dans le fichier original, examiner le contexte de maintenance, les sources et les causes alternatives. Le nombre d'échecs seul ne prouve pas une intrusion; la maintenance seule ne prouve pas non plus l'innocuité.

## 7. Restitution
Indiquer version de l'outil, SHA-256 du corpus, logique de la détection, éléments corroborants ou contradictoires, erreurs et statut. Utiliser uniquement des exemples synthétiques ou expurgés pour les publications.

## Sources
- [DeepBlueCLI — dépôt officiel](https://github.com/sans-blue-team/DeepBlueCLI)
- [DFIR-004 — Collecte EVTX](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md)
- [DFIR-010 — Chainsaw](../chainsaw/DFIR-010-chainsaw-recherche-sigma.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
