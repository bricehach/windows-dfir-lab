---
title: "Chainsaw — recherche EVTX et analyse Sigma"
id: DFIR-010
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-010 — Chainsaw — recherche EVTX et analyse Sigma

> Niveau intermédiaire. Documentation originale, relue sur sources officielles le 31/12/2026. Commandes à tester sur VM autorisée. Les résultats décrits sont attendus, non mesurés.

## Objectifs
Distinguer recherche ciblée et analyse par règles, utiliser des mappings compatibles, puis qualifier les résultats sur un corpus EVTX autorisé.

## 1. Positionnement
Chainsaw, maintenu par WithSecure Open Source, est un outil d'analyse d'artefacts Windows. En DFIR, la recherche ciblée sélectionne des événements correspondant à une expression ou des champs donnés; le mode hunt évalue des règles. La logique Sigma nécessite une traduction ou un mapping adapté au schéma des événements exploités.

| Mode | Question | Résultat |
|---|---|---|
| search | Quels enregistrements correspondent à un critère précis ? | Références et champs recherchés |
| hunt | Quelles règles ont une correspondance sur les données ? | Détections à contextualiser |

## 2. Prérequis et traçabilité
Télécharger une version officielle de Chainsaw v2 depuis le projet maintenu; vérifier provenance et empreintes de référence si fournies. Préparer des copies de journaux EVTX selon DFIR-004, et des règles Sigma compatibles et autorisées. Conserver la version du corpus de règles et du mapping, tout comme celle de l'outil. Les sorties restent locales et protégées.

~~~powershell
$exe=Read-Host 'Chemin absolu du binaire Chainsaw'
$case=Read-Host 'Dossier de cas DFIR'
$work=Join-Path $case 'work'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Binaire absent' }
if (-not (Test-Path -LiteralPath $work -PathType Container)) { throw 'Corpus absent' }
Get-FileHash -LiteralPath $exe -Algorithm SHA256
& $exe --version
& $exe search --help
& $exe hunt --help
~~~

## 3. Recherche ciblée : événements de connexion
Exemple documenté pour une version récente de Chainsaw v2, à confirmer avec son aide. Rechercher des ID 4624 dans les copies sans modifier les journaux.
~~~powershell
$out=Join-Path $case ('chainsaw-4624-'+[guid]::NewGuid().ToString('N')+'.json')
& $exe search -t 'Event.System.EventID: =4624' $work --json --output $out
if ($LASTEXITCODE -ne 0) { throw 'Recherche interrompue' }
if (Test-Path -LiteralPath $out) {
  Get-Item -LiteralPath $out | Select-Object Name,Length
}
~~~
L'identifiant numérique seul n'est pas un contexte suffisant : vérifier le fournisseur et le canal, et retrouver les enregistrements dans la preuve. En l'absence de résultat, vérifier si le corpus contient le journal Security, la période et si l'audit est actif.

## 4. Analyse par règles Sigma
Le mapping relie les champs utilisés par les règles aux structures disponibles. Les règles incompatibles, les catégories non couvertes et les erreurs de parsing influencent la qualité des résultats.

~~~powershell
$rules=Read-Host 'Dossier local des regles Sigma compatibles'
$mapping=Read-Host 'Chemin absolu du mapping compatible avec Chainsaw'
if (-not (Test-Path -LiteralPath $rules -PathType Container)) { throw 'Regles absentes' }
if (-not (Test-Path -LiteralPath $mapping -PathType Leaf)) { throw 'Mapping absent' }
Get-FileHash -LiteralPath $mapping -Algorithm SHA256
$out=Join-Path $case ('chainsaw-hunt-'+[guid]::NewGuid().ToString('N')+'.json')
& $exe hunt $work -s $rules --mapping $mapping --json --output $out
if ($LASTEXITCODE -ne 0) { throw 'Analyse interrompue' }
~~~
Ne pas utiliser les options de suppression d'erreurs pour produire un rapport prétendument complet. Conserver le résumé d'exécution et noter les règles refusées. Ne pas transmettre de sorties brutes.

## 5. Triangulation avec Hayabusa
| Contrôle | Méthode |
|---|---|
| Entrées | Même copie EVTX avec mêmes empreintes |
| Fenêtre | Même période, fuseau UTC normalisé |
| Configuration | Versions et choix de règles explicités |
| Correlation | Hôte, canal, RecordID, temps, source |
| Validation | Lecture de l'événement dans son contexte initial |

Les deux outils n'emploient pas nécessairement le même corpus de règles ni les mêmes conventions de mapping; des résultats différents n'indiquent pas automatiquement une erreur.

## 6. Exercice
Une détection est présente dans Hayabusa mais absente de Chainsaw. Donner trois explications possibles et une méthode de comparaison.
**Corrigé :** versions de règles différentes, mapping incompatible ou filtrage différent. Vérifier que les fichiers d'entrée sont identiques, retrouver l'événement original, inspecter la logique de la règle et comparer les champs réellement disponibles. Ne pas qualifier une règle de faux négatif sans protocole de test et vérité de référence.

## 7. Restitution
Rapporter séparément les détections, événements uniques, erreurs de traitement et limites. Associer chaque constat à un fichier source et une référence d'événement. Pour les rapports publics, remplacer les identifiants réels par des données synthétiques ou expurgées.

## Sources
- [WithSecure Open Source — Chainsaw, exemples search et hunt](https://github.com/WithSecureOpenSource/chainsaw)
- [DFIR-009 — Hayabusa](../hayabusa/DFIR-009-hayabusa-premiere-analyse.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
