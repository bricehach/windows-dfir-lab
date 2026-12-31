---
title: "Prefetch — interpréter des traces d'exécution"
id: DFIR-013
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-013 — Prefetch — interpréter des traces d'exécution

> Niveau intermédiaire. Document original relu sur sources officielles le 31/12/2026. Commandes à tester sur une VM autorisée; résultats attendus, non mesurés.

## Objectifs
Identifier les fichiers Prefetch; distinguer dates internes et métadonnées du fichier; analyser des copies avec PECmd.

## 1. Fonction et format
Le Prefetch améliore les performances de lancement d'applications en conservant certaines informations relatives à leur exécution. Les fichiers .pf se trouvent couramment dans %SystemRoot%\Prefetch. Leur format varie selon Windows et peut être compressé sur les versions récentes.

| Champ | Apport | Limite |
|---|---|---|
| Nom d'exécutable | Identifier une image potentielle | Pas un identifiant unique |
| Suffixe/hash du nom .pf | Distinguer certains contextes | Pas le SHA-256 du binaire |
| Run count | Historique du fichier Prefetch | Pas un total historique garanti |
| Derniers lancements | Chronologie | Nombre de dates dépendant de la version |
| Références fichiers/volumes | Contexte | Pas toutes les actions de l'application |

L'absence de Prefetch peut résulter de la configuration, du type d'hôte, de la rétention ou d'une acquisition partielle. La présence d'un fichier valide peut être un indice fort d'exécution, mais l'attribution personnelle et la nature malveillante requièrent des éléments complémentaires.

## 2. Préservation
Sur une VM autorisée, utiliser des copies issues d'une acquisition validée. Pour un cas réel, préserver les métadonnées et le contexte d'origine. Ne pas vider le cache ou modifier les paramètres du poste.

~~~powershell
$pf = Read-Host 'Repertoire de copies Prefetch'
if (-not (Test-Path -LiteralPath $pf -PathType Container)) {
    throw 'Dossier absent'
}
$files = @(Get-ChildItem -LiteralPath $pf -Filter '*.pf' -File)
if ($files.Count -eq 0) { throw 'Aucune copie PF' }
$files | Select-Object Name,Length,LastWriteTimeUtc
$files | Get-FileHash -Algorithm SHA256
~~~
Les dates affichées sont celles des fichiers de travail et peuvent refléter la copie. Ne pas les remplacer par les dates internes, ni l'inverse. Comparer les empreintes aux données acquises lorsque disponibles.

## 3. Analyse avec PECmd
PECmd de Eric Zimmerman analyse différents formats Prefetch et produit des sorties structurées. Récupérer la distribution officielle, vérifier provenance, prérequis .NET et options de la version utilisée.

~~~powershell
$exe=Read-Host 'Chemin absolu vers PECmd.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
    throw 'Binaire absent'
}
Get-FileHash -LiteralPath $exe -Algorithm SHA256
& $exe --help
$out=Join-Path $env:LOCALAPPDATA ('DFIR-Prefetch-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $out -ErrorAction Stop | Out-Null
& $exe -d $pf --csv $out
if ($LASTEXITCODE -ne 0) { throw 'Analyse non confirmee' }
Get-ChildItem -LiteralPath $out -File | Select-Object Name,Length
~~~
La documentation précise que les CSV incluent un inventaire et une timeline. Les colonnes varient selon la version. Examiner les erreurs de parsing : un code succès n'écarte pas la présence de fichiers endommagés. Les CSV peuvent contenir des chemins privés.

## 4. Corrélation
Comparer une date interne avec Sysmon 1 ou Security 4688 sur le même hôte. Vérifier l'image, le chemin, la période et le décalage d'horloge. Les noms identiques de fichiers et les PID réutilisés peuvent produire des associations erronées.

## 5. Exercice synthétique
LAB-APP.EXE montre un lancement à 08:04 UTC, compteur 3, alors que le journal Security ne montre qu'un 4688 à 08:04. Pourquoi ?
**Corrigé :** vérifier la fenêtre temporelle, l'audit, la rétention, les chemins et le compteur. Une seule exécution est corroborée dans le corpus visible; cela ne démontre ni l'absence des autres événements ni l'identité de trois utilisateurs.

## 6. Critères de réussite
Versions et empreintes consignées; au moins une date interne interprétée si disponible; nature de l'horodatage indiquée; limites documentées; état de l'original inchangé.

## Sources
- [Velociraptor — Evidence of execution](https://docs.velociraptor.app/docs/forensic/evidence_of_execution/)
- [Eric Zimmerman — PECmd](https://github.com/EricZimmerman/PECmd)
- [DFIR-006 — Sysmon](../sysmon/DFIR-006-sysmon-architecture-configuration.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
