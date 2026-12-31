---
title: "Amcache et Shimcache — inventaire et compatibilité"
id: DFIR-014
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-014 — Amcache et Shimcache — inventaire et compatibilité

> Niveau avancé. Document original relu sur sources officielles le 31/12/2026. Commandes à tester sur une VM autorisée; résultats attendus, non mesurés.

## Objectifs
Distinguer Amcache et AppCompatCache, comprendre leurs limites d'attribution et analyser des copies avec des outils de référence.

## 1. Comparaison
Windows conserve des informations liées à l'inventaire logiciel et à la compatibilité des applications. Leurs structures et leur sémantique dépendent de la version.

| Propriété | Amcache | Shimcache |
|---|---|---|
| Fonction principale | Inventaire d'applications et fichiers | Compatibilité applicative |
| Source habituelle | Amcache.hve, sous Windows\AppCompat\Programs | Ruche SYSTEM, structures AppCompatCache |
| Métadonnées possibles | Chemins, informations d'inventaire | Chemins et attributs de fichier |
| Exécution | Présence seule insuffisante | Présence seule insuffisante |

La documentation d'AmcacheParser indique que certaines versions Windows récentes (Windows 11 26H1 selon le projet) utilisent également des bases Inventory*.db dans Programs. Vérifier la build et le support du parseur. Conserver les fichiers auxiliaires disponibles lorsque requis par la méthode de collecte.

## 2. Limites
Un timestamp de fichier associé à Shimcache peut être la dernière modification du binaire et non sa dernière exécution. Les dates d'inventaire ou registre n'ont pas une interprétation universelle. Certains champs de hachage ou identifiants Amcache ne doivent pas être assimilés à un SHA-1 complet sans vérifier la spécification de version.

Un même programme peut apparaître dans les deux artefacts sans preuve de lancement dans la période recherchée. Chercher des preuves complémentaires : Prefetch, 4688, Sysmon et autres traces pertinentes.

## 3. Préparer les copies
Ne pas charger ni modifier les ruches actives. Préparer des copies issues d'une acquisition autorisée, dont la ruche SYSTEM, Amcache.hve et journaux de transaction associés si disponibles. Pour un corpus récent, inclure les bases d'inventaire pertinentes et leurs fichiers associés. Ne pas acquérir SAM ou SECURITY pour cet exercice. Noter build, heure, méthode et empreintes.

## 4. Analyse Amcache
Utiliser AmcacheParser officiel et son runtime requis. Confirmer l'aide, les options et la provenance.

~~~powershell
$exe=Read-Host 'Chemin AmcacheParser.exe'
$hive=Read-Host 'Chemin copie de Amcache.hve'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf) -or
    -not (Test-Path -LiteralPath $hive -PathType Leaf)) {
    throw 'Binaire ou ruche absent'
}
Get-FileHash -LiteralPath $exe,$hive -Algorithm SHA256
& $exe --help
$out=Join-Path $env:LOCALAPPDATA ('DFIR-Amcache-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $out -ErrorAction Stop | Out-Null
& $exe -f $hive --csv $out
if ($LASTEXITCODE -ne 0) { throw 'Analyse non confirmee' }
~~~
Vérifier le résumé et les fichiers produits; les options de traitement des bases d'inventaire varient selon la version.

## 5. Analyse Shimcache
Pour AppCompatCacheParser, examiner les options de la version choisie. Le mode fichier et les sorties CSV permettent de traiter la copie SYSTEM sans analyser la ruche active.

~~~powershell
$exe=Read-Host 'Chemin AppCompatCacheParser.exe'
$system=Read-Host 'Chemin copie de SYSTEM'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf) -or
    -not (Test-Path -LiteralPath $system -PathType Leaf)) {
    throw 'Binaire ou ruche absent'
}
Get-FileHash -LiteralPath $exe,$system -Algorithm SHA256
& $exe --help
$out=Join-Path $env:LOCALAPPDATA ('DFIR-Shimcache-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $out -ErrorAction Stop | Out-Null
& $exe -f $system --csv $out
if ($LASTEXITCODE -ne 0) { throw 'Analyse non confirmee' }
~~~
Confirmer -f dans l'aide du binaire. Ne pas ignorer les journaux de transaction sans justification. Documenter l'état de la ruche et le ControlSet interprété.

## 6. Exercice synthétique
LAB-APP.EXE apparaît dans Amcache et Shimcache sans événement de création de processus. Est-il possible d'affirmer son exécution à l'heure indiquée dans Shimcache ?
**Corrigé :** non. Les sources corroborent des données liées au fichier/compatibilité, pas nécessairement son exécution. Vérifier la nature de la date, la build, les chemins et les autres artefacts. Noter la couverture de journalisation comme une limite.

## Sources
- [Eric Zimmerman — AmcacheParser](https://github.com/EricZimmerman/AmcacheParser)
- [Eric Zimmerman — AppCompatCacheParser](https://github.com/EricZimmerman/AppCompatCacheParser)
- [Velociraptor — Evidence of execution](https://docs.velociraptor.app/docs/forensic/evidence_of_execution/)
- [DFIR-013 — Prefetch](DFIR-013-prefetch-traces-execution.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
