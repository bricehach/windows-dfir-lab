---
title: "Construction d'une timeline d'investigation"
id: DFIR-005
version: 0.1.0
date: 2026-12-31
status: "Brouillon — exemples relus, non exécutés"
tags: [dfir, windows, laboratoire]
---

# DFIR-005 — Construction d'une timeline d'investigation

> Documentation originale en cours de validation. Niveau intermédiaire. Les commandes sont destinées à une VM dont l'utilisation est autorisée. Les résultats décrits sont attendus, non mesurés. Sources consultées le 31/12/2026.

## Objectifs
Normaliser les horodatages en UTC, construire une chronologie documentée depuis des exports EVTX, et distinguer ordre temporel et causalité.

## 1. Modèle de données
Une timeline est une vue d'analyse dérivée, pas un remplacement de la preuve. Conserver un lien vers la source et l'enregistrement originaux.
| Champ | Utilité |
|---|---|
| TimestampUTC | Ordonnancement et comparaison |
| Host | Contexte machine |
| Channel et Provider | Contexte de l'ID |
| EventID, RecordID | Retrouver la preuve dans le canal |
| SourceFile | Identifier l'export utilisé |
| Observation | Interprétation distincte des données collectées |

Conserver le fuseau local dans les notes lorsqu'il est utile. La synchronisation d'horloge, l'heure d'été, la latence et les sources différant par leur résolution peuvent affecter l'ordre observé. Un événement enregistré après un autre n'est pas nécessairement causé par lui.

## 2. Exercice EVTX hors ligne
Prérequis : copie de travail valide produite dans DFIR-004; Windows PowerShell 5.1. Indiquer le chemin réel vers le dossier de cas du laboratoire. Le script ne modifie aucun fichier EVTX ni journal source.

~~~powershell
$case = Read-Host 'Chemin absolu du dossier de cas de laboratoire'
$work = Join-Path $case 'work'
$files = @(Get-ChildItem -LiteralPath $work -Filter '*.evtx' -File)
if ($files.Count -eq 0) { throw 'Aucune copie EVTX disponible' }

$rows = foreach ($f in $files) {
    try {
        $events = Get-WinEvent -Path $f.FullName -Oldest -ErrorAction Stop
        foreach ($e in $events) {
            if ($null -eq $e.TimeCreated) {
                Write-Warning "Horodatage absent : $($f.Name) / $($e.RecordId)"
                continue
            }
            [pscustomobject]@{
                TimestampUTC = $e.TimeCreated.ToUniversalTime().ToString('o')
                Host = $e.MachineName
                Channel = $e.LogName
                Provider = $e.ProviderName
                EventID = $e.Id
                RecordID = $e.RecordId
                SourceFile = $f.Name
            }
        }
    } catch {
        throw "Lecture interrompue pour $($f.Name) : $($_.Exception.Message)"
    }
}

$out = Join-Path $case ('timeline-'+[guid]::NewGuid().ToString('N')+'.csv')
$rows | Sort-Object TimestampUTC,Host,Channel,RecordID |
    Export-Csv -LiteralPath $out -NoTypeInformation -Encoding UTF8
$out
~~~

Avec un grand corpus, le stockage des objets en mémoire et le tri peuvent consommer des ressources importantes; filtrer une période ou employer un outil adapté. Les champs affichés peuvent varier en fonction des métadonnées disponibles. Vérifier que le fichier CSV a été créé et contient le nombre de lignes attendu. Les avertissements d'horodatage absent signalent des données exclues : noter ces limites. Garder les CSV contenant noms de postes en stockage privé.

## 3. Vérifier le résultat
~~~powershell
$timeline = Import-Csv -LiteralPath $out
$timeline | Select-Object -First 10
$timeline | Group-Object SourceFile | Select-Object Name,Count
~~~
Contrôler un petit échantillon de RecordID dans l'EVTX original ou la copie vérifiée. Le tri est déterministe pour des timestamps UTC au même format, mais l'ordre secondaire ne démontre pas la causalité. Deux événements peuvent partager un timestamp apparent.

## 4. Cas synthétique
| Timestamp d'origine | Source | Observations |
|---|---|---|
| 2026-12-30 10:00:30 +01:00 | LAB-A Security | 4625 |
| 2026-12-30 09:01:00 +00:00 | LAB-B System | erreur de service |
| 2026-12-30 10:02:00 +01:00 | LAB-A Security | 4624 |

Exercice : convertir les trois valeurs en UTC et proposer un ordre. Peut-on déduire que l'erreur de service de LAB-B a été causée par l'échec d'ouverture de session de LAB-A ?

**Corrigé :** 09:00:30Z, 09:01:00Z, 09:02:00Z. Les lignes sont ordonnées mais concernent des sources distinctes. Sans autres éléments établissant une relation entre les hôtes, on ne peut pas attribuer une cause.

## 5. Fiche de qualité de timeline
- [ ] Sources et empreintes référencées.
- [ ] Format UTC explicite et conversion vérifiée.
- [ ] Période de collecte, période d'analyse et champs manquants indiqués.
- [ ] Échantillons vérifiés dans la source.
- [ ] Hypothèses alternatives documentées.
- [ ] Export public limité à des données synthétiques ou expurgées et autorisées.

## Sources
- [Microsoft — Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent?view=powershell-5.1)
- [NIST SP 800-86](https://doi.org/10.6028/NIST.SP.800-86)

Pour une vue méthodologique globale : [DFIR-001](../dfir-fundamentals/DFIR-001-methodologie-investigation.md).

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale, revue documentaire; validation Windows en attente.
