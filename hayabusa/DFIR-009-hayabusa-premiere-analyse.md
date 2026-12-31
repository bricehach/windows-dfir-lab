---
title: "Hayabusa — première analyse de journaux EVTX"
id: DFIR-009
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-009 — Hayabusa — première analyse de journaux EVTX

> Niveau intermédiaire. Documentation originale, relue sur sources officielles le 31/12/2026. Commandes à tester sur VM autorisée. Les résultats décrits sont attendus, non mesurés.

## Objectifs
Comprendre la différence entre une timeline de détection et un inventaire exhaustif d'événements; analyser une copie EVTX avec Hayabusa et vérifier les correspondances.

## 1. Fonctionnement
Hayabusa, développé par Yamato Security, analyse les journaux Windows et produit des chronologies ainsi que des détections fondées notamment sur des règles Sigma adaptées. L'outil organise de nombreux artefacts pour faciliter le triage. Il n'est pas un verdict automatique : une correspondance doit être replacée dans son contexte.

~~~mermaid
flowchart LR
 A[EVTX de travail] --> B[Parseur]
 C[Règles et configuration] --> D[Détections]
 B --> D
 D --> E[CSV de résultats]
 E --> F[Vérification dans la source]
~~~

Une timeline de détections ne contient pas forcément toutes les entrées de l'EVTX. Son contenu varie selon les règles et options choisies. Une analyse sans alerte peut être compatible avec une télémétrie incomplète.

## 2. Préparer l'environnement
- VM de laboratoire autorisée et dossier de travail créé selon DFIR-004.
- Récupérer une publication officielle depuis le dépôt Yamato-Security/hayabusa, vérifier la provenance et les éventuels hachages/signatures.
- Consigner la version du binaire, les règles et la configuration; ne pas mettre les règles à jour au milieu d'une comparaison.
- Extraire l'outil dans un répertoire séparé. Le nom de l'exécutable dépend du paquet : adapter la variable ci-dessous.
- Ne pas analyser de données client non autorisées ni envoyer les résultats à un tiers.

## 3. Premier lancement
Exemple Windows PowerShell. Le fichier exécutable doit être celui préalablement vérifié.
~~~powershell
$exe=Read-Host 'Chemin absolu du binaire Hayabusa'
$case=Read-Host 'Dossier de cas DFIR'
$work=Join-Path $case 'work'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Binaire absent' }
if (-not (Test-Path -LiteralPath $work -PathType Container)) { throw 'Corpus absent' }
Get-FileHash -LiteralPath $exe -Algorithm SHA256
& $exe --version
& $exe csv-timeline --help
~~~
Le SHA-256 calculé identifie le binaire, mais n'authentifie pas sa provenance sans valeur de référence fiable.

## 4. Produire une timeline sur copies
Le nom des options ci-dessous est documenté; vérifier l'aide de la version utilisée. Exécuter depuis le répertoire de distribution pour rendre les règles/configurations accessibles. Ne pas écraser un résultat précédent.

~~~powershell
$out=Join-Path $case ('hayabusa-'+[guid]::NewGuid().ToString('N')+'.csv')
Push-Location (Split-Path -Parent $exe)
try {
  & $exe csv-timeline -d $work -o $out -p verbose -w
  if ($LASTEXITCODE -ne 0) { throw 'Analyse interrompue' }
} finally { Pop-Location }
if (Test-Path -LiteralPath $out) {
  Get-Item -LiteralPath $out | Select-Object Name,Length
} else { Write-Warning 'Pas de CSV : verifier le resume et les erreurs' }
~~~
Le mode non interactif et le profil verbose doivent être confirmés dans l'aide. Vérifier explicitement le format et fuseau des horodatages avant comparaison avec une timeline UTC. Examiner les erreurs de lecture et les statistiques réellement fournies par l'outil.

## 5. Examiner les résultats
~~~powershell
if (Test-Path -LiteralPath $out) {
  $rows=@(Import-Csv -LiteralPath $out)
  $rows.Count
  $rows | Select-Object -First 1 | Get-Member -MemberType NoteProperty
}
~~~
Le profil sélectionné peut inclure des champs d'identification du poste, des règles, de l'enregistrement ou du fichier source. Vérifier les colonnes avant de produire un filtre. Ne publier que des synthèses expurgées. Éviter d'ouvrir des données non fiables dans un tableur sans précautions contre les formules CSV.

## 6. Exercice
Une règle remonte trois correspondances qui désignent apparemment le même événement. Pourquoi trois lignes ne prouvent-elles pas trois incidents ?
**Corrigé :** plusieurs règles peuvent correspondre à un enregistrement; comparer hôte, canal, RecordID, fichier source et fenêtre temporelle. Lire l'événement original, évaluer la logique de la règle et le contexte normal. Documenter les alertes distinctes et les incidents sans confondre les deux.

## 7. Critères de réussite
Version et règles identifiées; corpus contrôlé par empreinte; analyse enregistrée; au moins une correspondance vérifiée si disponible; absence d'alerte rapportée avec limites; copie intacte et données privées non diffusées.

## Sources
- [Hayabusa — documentation officielle](https://yamato-security.github.io/hayabusa/)
- [Yamato Security — projet et publications](https://github.com/Yamato-Security/hayabusa)
- [DFIR-004 — Préservation EVTX](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
