---
title: "Velociraptor — architecture et fondamentaux VQL"
id: DFIR-012
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-012 — Velociraptor — architecture et fondamentaux VQL

> Niveau avancé. Document original relu sur sources officielles le 31/12/2026. Commandes à tester sur une VM autorisée; résultats attendus, non mesurés.

## Objectifs
Distinguer requête VQL, artefact et collecte; exécuter une requête locale bénigne; maîtriser les limites et autorisations.

## 1. Architecture
Velociraptor est un outil DFIR d'interrogation et de collecte d'artefacts. Son architecture client-serveur permet des collectes autorisées à distance; la CLI locale permet également de tester des requêtes indépendamment d'un serveur. Les notebooks servent à explorer et transformer les résultats. Un déploiement opérationnel exige une gestion des droits, des certificats, du périmètre et du stockage.

~~~mermaid
flowchart LR
 A[Analyste autorisé] --> B[Requête VQL]
 B --> C[Client de laboratoire]
 C --> D[Résultat local contrôlé]
 D --> E[Analyse et restitution]
~~~

Dans ce laboratoire, on ne déploie ni serveur ni agent réseau. VQL peut réaliser des opérations sensibles selon les plugins et fonctions appelés. Relire chaque requête et artefact avant collecte.

## 2. Structure du langage
VQL est inspiré de SQL. Les sources sont des plugins produisant des lignes; les fonctions transforment des valeurs; les accessors donnent accès à différentes représentations de données. Les artefacts regroupent des requêtes et paramètres documentés.

| Élément | Rôle |
|---|---|
| SELECT | Choisir les colonnes |
| FROM | Appeler un plugin source |
| WHERE | Filtrer |
| LET | Définir une variable ou requête nommée |
| LIMIT | Limiter les lignes retournées |

Une limite de lignes ne garantit pas une limite de ressources pour toutes les requêtes. Prévoir des contrôles de durée et CPU.

## 3. Préparation
Télécharger le binaire officiel adapté à la plateforme, vérifier sa provenance et son empreinte de référence si publiée. Noter version, environnement et requêtes. Utiliser une VM autorisée.

~~~powershell
$exe=Read-Host 'Chemin absolu du binaire Velociraptor'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
    throw 'Binaire absent'
}
Get-FileHash -LiteralPath $exe -Algorithm SHA256
& $exe --help
& $exe query --help
~~~
Consigner la version affichée par la distribution; ne pas poursuivre si les options ne sont pas confirmées.

## 4. Requête locale minimale
Dans un notebook local de laboratoire :
~~~sql
SELECT OS FROM info()
~~~
Le plugin info retourne des informations système. Nous demandons une seule colonne, sans nom d'utilisateur ni hostname. Version filtrée :
~~~sql
SELECT OS FROM info()
WHERE OS =~ "windows"
~~~
Une sortie vide peut correspondre à un filtre non satisfait. Vérifier les valeurs réellement retournées.

Équivalent CLI à confirmer dans l'aide :
~~~powershell
& $exe query --timeout=30 --cpu_limit=25 --format=json 'SELECT OS FROM info()'
if ($LASTEXITCODE -ne 0) { throw 'Requete interrompue' }
~~~
Cet exemple n'utilise ni API distante ni fonction d'upload. Il ne collecte qu'une information locale en console.

## 5. Lire un artefact
Consulter Windows.Forensics.Prefetch dans la référence officielle. Examiner sa description, les sources, les paramètres, les filtres et les fonctions d'upload éventuelles. Un nom d'artefact ne garantit pas une collecte limitée aux métadonnées. Éviter les collectes en masse et les fichiers privés dans ce laboratoire.

## 6. Exercice
WHERE retourne zéro ligne alors que sans WHERE une ligne apparaît. Pourquoi ne pas conclure à l'absence du système ?
**Corrigé :** contrôler l'expression, la casse, le type et la valeur obtenue, ainsi que les erreurs. Tester sur une donnée connue et distinguer un résultat nul d'un échec.

## 7. Critères d'acceptation
Binaire et version identifiés; requête simple exécutée; sortie limitée à l'OS; temps et statut consignés. Avant déploiement futur : RBAC, TLS, autorisation des collectes, journalisation, quotas, rétention et données sensibles.

## Sources
- [Velociraptor — VQL Fundamentals](https://docs.velociraptor.app/docs/vql/fundamentals/)
- [Velociraptor — commande query](https://docs.velociraptor.app/docs/cli/commands/query/)
- [Velociraptor — référence VQL](https://docs.velociraptor.app/docs/vql/vql_reference/)
- [Velociraptor — Windows.Forensics.Prefetch](https://docs.velociraptor.app/artifact_references/pages/windows.forensics.prefetch/)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
