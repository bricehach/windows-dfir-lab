---
title: "Architecture des journaux Windows"
id: DFIR-002
version: 0.1.0
date: 2026-12-31
status: "Brouillon — exemples relus, non exécutés"
tags: [dfir, windows, laboratoire]
---

# DFIR-002 — Architecture des journaux Windows

> Documentation originale en cours de validation. Niveau fondamental. Les commandes sont destinées à une VM dont l'utilisation est autorisée. Les résultats décrits sont attendus, non mesurés. Sources consultées le 31/12/2026.

## Objectifs
Identifier les canaux, les fournisseurs, les champs système et les données applicatives; utiliser Get-WinEvent pour interroger des journaux sans les modifier.

## 1. Modèle
Un fournisseur (provider) publie des événements. Un canal est une destination logique destinée à conserver ou exposer ces événements. Le service Windows Event Log gère les journaux; les journaux sauvegardés peuvent être consultés depuis les fichiers EVTX. Ne pas confondre l'identifiant d'événement (type d'événement défini par le fournisseur) avec le numéro d'enregistrement (identifiant d'un enregistrement dans le journal).

| Canal | Usage | Précaution |
|---|---|---|
| System | Services, pilotes, composants Windows | Un événement d'erreur ne démontre pas une attaque |
| Application | Applications et erreurs applicatives | Le fournisseur détermine le sens de l'ID |
| Security | Traces d'audit de sécurité | Dépend des politiques et des droits |
| Microsoft-Windows-PowerShell/Operational | Télémétrie PowerShell | La couverture varie selon configuration |
| Microsoft-Windows-Sysmon/Operational | Télémétrie Sysmon | Disponible si Sysmon est installé et configuré |

Le canal PowerShell présenté concerne Windows PowerShell; PowerShell 7 peut avoir son propre canal. Vérifier localement les noms disponibles.

## 2. Champs structurés
Dans le XML d'un événement, la partie System renseigne notamment Provider, EventID, Version, TimeCreated, Channel et Computer. Les données spécifiques apparaissent notamment dans EventData ou UserData. Les champs et leurs versions peuvent changer entre événements et fournisseurs. Le message rendu est utile à l'humain mais peut être localisé ou indisponible sur un autre système.

## 3. Laboratoire : inventaire et lecture
Prérequis : Windows 10/11 dans une VM de test, Windows PowerShell 5.1; permissions suffisantes pour chaque journal. Les commandes lisent les métadonnées et événements, sans changer la politique d'audit.

~~~powershell
Get-WinEvent -ListLog System,Application,Security |
    Select-Object LogName,IsEnabled,RecordCount,MaximumSizeInBytes,LogMode

Get-WinEvent -LogName System -MaxEvents 5 |
    Select-Object TimeCreated,Id,ProviderName,RecordId,LogName
~~~

Observation attendue : colonnes de métadonnées, puis jusqu'à cinq événements. Selon l'hôte, un journal peut être vide ou inaccessible. Ne pas traiter une erreur d'accès comme une absence de données.

~~~powershell
$start = (Get-Date).AddHours(-24)
Get-WinEvent -FilterHashtable @{
    LogName = 'System'
    StartTime = $start
    Level = 2
} -MaxEvents 20 |
    Select-Object TimeCreated,Id,ProviderName,LevelDisplayName
~~~

Le filtre s'applique à la source. Il est préférable à la récupération de tout le journal suivie d'un filtrage PowerShell en mémoire. Le niveau 2 correspond au niveau Error; l'absence de résultat peut être normale.

## 4. Examiner un événement en XML
~~~powershell
$event = Get-WinEvent -LogName System -MaxEvents 1
[xml]$xml = $event.ToXml()
$xml.Event.System
$xml.Event.EventData
~~~

Chercher le fournisseur, le canal, la version, le temps et l'ID; certains événements comportent UserData plutôt qu'EventData.

## 5. Couverture et rétention
~~~powershell
wevtutil gl Security
auditpol /get /category:*
~~~
Ces deux commandes sont uniquement informatives. Observer la taille maximale et le mode de conservation, puis les sous-catégories d'audit configurées. Aucun changement de stratégie n'est recommandé dans ce premier laboratoire.

Un journal circulaire peut ne plus contenir les événements anciens. Un export ponctuel ne représente pas nécessairement tous les événements historiquement présents. Documenter les droits insuffisants, les journaux non activés et la période observable.

## 6. Exercice
Comparer les cinq derniers événements System et Application. Trouver un fournisseur, un ID, une version et un numéro d'enregistrement. Si les journaux sont vides, expliquer la limite.
**Corrigé :** les ID seuls ne sont pas globalement uniques; fournisseur et canal donnent le contexte. RecordId identifie l'enregistrement dans son journal, pas un événement identique sur tous les hôtes. Le champ TimeCreated doit être normalisé pour les comparaisons entre machines.

## 7. Confidentialité 
Les journaux peuvent contenir des noms de comptes, chemins, noms de machines et données applicatives. Ne jamais publier un export brut non validé; utiliser des données synthétiques ou une copie expurgée clairement signalée.

## Sources
- [Microsoft Learn — Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent?view=powershell-5.1)
- [Microsoft Learn — wevtutil](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/wevtutil)
- [Microsoft Learn — Advanced Audit Policy Configuration](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/advanced-audit-policy-configuration)

Suite : [Event ID](../event-id/DFIR-003-event-id-securite.md).

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale, revue documentaire; validation Windows en attente.
