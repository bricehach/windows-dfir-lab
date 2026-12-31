---
title: "Analyse contextualisée des Event ID de sécurité"
id: DFIR-003
version: 0.1.0
date: 2026-12-31
status: "Brouillon — exemples relus, non exécutés"
tags: [dfir, windows, laboratoire]
---

# DFIR-003 — Analyse contextualisée des Event ID de sécurité

> Documentation originale en cours de validation. Niveau intermédiaire. Les commandes sont destinées à une VM dont l'utilisation est autorisée. Les résultats décrits sont attendus, non mesurés. Sources consultées le 31/12/2026.

## Objectifs
Identifier les événements de base du journal Security, comprendre la signification des types d'ouverture de session et commencer une corrélation sans surinterprétation.

## 1. Référence opérationnelle
Pour ces événements, vérifier le fournisseur Microsoft-Windows-Security-Auditing lorsqu'applicable; l'événement 1102 est émis par Microsoft-Windows-Eventlog.

| ID | Signification | Précaution |
|---:|---|---|
| 4624 | Ouverture de session réussie | Ne prouve pas l'identité de la personne physique |
| 4625 | Ouverture de session échouée | Peut relever d'une erreur ou d'un service |
| 4634 | Fermeture de session | À corréler avec la session appropriée |
| 4648 | Tentative avec identifiants explicitement fournis | Peut relever d'une opération administrative normale |
| 4672 | Privilèges particuliers attribués à une nouvelle session | Systèmes et comptes de service peuvent en générer |
| 4688 | Création d'un processus | Champs dépendants de la version et de l'audit |
| 1102 | Effacement du journal d'audit Security | Nécessite du contexte et une investigation autorisée |

Les événements apparaissent selon les stratégies et les circonstances. Pour 4688, la ligne de commande n'est pas nécessairement collectée; elle peut contenir des données sensibles quand elle l'est.

## 2. Types d'ouverture de session
| Type | Interprétation initiale |
|---:|---|
| 2 | Interactive |
| 3 | Réseau |
| 4 | Batch |
| 5 | Service |
| 7 | Déverrouillage |
| 10 | Interactive à distance |
| 11 | Interactive avec identifiants mis en cache |

Un type 3 n'est pas synonyme d'une session RDP. Un type 10 ne démontre pas qu'une session est malveillante.

## 3. Interroger les événements récents (VM autorisée)
~~~powershell
$filter = @{
    LogName = 'Security'
    Id = 4624,4625,4634,4648,4672,4688,1102
    StartTime = (Get-Date).AddHours(-24)
}
Get-WinEvent -FilterHashtable $filter -MaxEvents 50 |
    Select-Object TimeCreated,Id,ProviderName,RecordId
~~~

Aucun changement des paramètres d'audit. Si aucun événement ne correspond ou si accès refusé, noter le message exact et les droits. Le résultat est limité à 50 enregistrements et ne doit pas servir de statistiques exhaustives.

## 4. Extraction de champs nommés
Éviter une position fixe dans Properties lorsque plusieurs versions d'un événement existent.
~~~powershell
$e = Get-WinEvent -FilterHashtable @{
    LogName='Security'; Id=4624
} -MaxEvents 1
[xml]$xml = $e.ToXml()
$fields = @{}
foreach ($node in $xml.Event.EventData.Data) {
    $fields[[string]$node.Name] = $node.InnerText
}
[pscustomobject]@{
    UTC = $e.TimeCreated.ToUniversalTime().ToString('o')
    User = $fields['TargetUserName']
    LogonType = $fields['LogonType']
    LogonId = $fields['TargetLogonId']
}
~~~

Ne pas exécuter ce bloc si la première commande n'a retourné aucun événement. Conserver les champs absents comme inconnus. Le LogonId doit être corrélé sur le même hôte et dans un contexte temporel cohérent, pas utilisé comme identifiant intermachine universel.

## 5. Cas synthétique
| UTC | ID | LogonType | Compte | LogonId |
|---|---:|---:|---|---|
| 09:00:02 | 4625 | 2 | LAB-USER | — |
| 09:00:40 | 4624 | 2 | LAB-USER | 0x123 |
| 09:05:10 | 4634 | 2 | LAB-USER | 0x123 |

Exercice : identifier la connexion réussie et la fin associée; expliquer pourquoi les trois lignes ne prouvent pas une intrusion.
**Corrigé :** le succès et la fin sont compatibles avec la même session sur le même hôte, sous réserve d'une corrélation correcte des champs. L'échec précédent peut être un événement indépendant. L'origine humaine, l'intention et la cause de l'échec restent inconnues.

## 6. Faux positifs et limites
Les tâches planifiées, services, accès multiples à des partages et opérations de maintenance peuvent produire des événements légitimes. Vérifier les stratégies d'audit, les périodes et le contexte avant d'émettre une alerte. Ne pas générer d'échecs massifs pour les exercices : utiliser ici les données synthétiques.

## Sources
- [Microsoft — Advanced Audit Policy Configuration](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/advanced-audit-policy-configuration)
- [Microsoft — 4624](https://learn.microsoft.com/fr-fr/windows/security/threat-protection/auditing/event-4624)
- [Microsoft — 4625](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4625)
- [Microsoft — 4688](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4688)
- [Microsoft — 1102](https://learn.microsoft.com/en-us/windows/security/threat-protection/auditing/event-1102)

Suite : [export EVTX](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md).

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale, revue documentaire; validation Windows en attente.
