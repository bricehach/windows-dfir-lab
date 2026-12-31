---
title: "Stratégies d'audit avancées Windows"
id: DFIR-007
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-007 — Stratégies d'audit avancées Windows

> Niveau intermédiaire. Documentation originale, relue sur sources officielles le 31/12/2026. Commandes à tester sur VM autorisée. Les résultats décrits sont attendus, non mesurés.

## Objectifs
Comprendre les catégories et sous-catégories d'audit, établir une matrice de couverture, distinguer configuration attendue et preuves effectivement présentes.

## 1. Principe
L'audit Windows permet de consigner certains événements de sécurité selon les paramètres appliqués. La configuration avancée affine la sélection par sous-catégorie; réussite et échec dépendent de la nature de l'opération. Les stratégies locales et de domaine peuvent interagir. La configuration souhaitée d'une GPO n'est pas nécessairement la configuration résultante sur un hôte.

| Sous-catégorie | Exemples | Question SOC/DFIR |
|---|---|---|
| Logon | 4624, 4625 | Quelle activité d'authentification est observable ? |
| Process Creation | 4688 | Quels processus ont commencé ? |
| Security Group Management | changements de groupes | Les changements de privilèges sont-ils tracés ? |
| Audit Policy Change | changements de stratégie | La couverture a-t-elle changé ? |
| File System | accès aux objets, selon SACL | Quels objets sont réellement audités ? |

L'audit du système de fichiers exige notamment une configuration d'audit adaptée sur les objets; activer une sous-catégorie seule ne suffit pas forcément.

## 2. Audit de création de processus
La sous-catégorie de création de processus permet l'observation de l'événement 4688. Une politique supplémentaire permet d'inclure les arguments de ligne de commande. Cette information peut révéler des mots de passe, des jetons ou des chemins privés. Ne pas activer sans analyse préalable du besoin, de l'accès aux journaux et de la conservation.

## 3. Inventaire de l'état réel
Prérequis : VM Windows autorisée, console disposant des droits nécessaires à la lecture. Les noms de catégories peuvent dépendre de la langue; éviter de coder en dur les noms en anglais dans un script de modification.

~~~powershell
auditpol /get /category:*
auditpol /list /subcategory:* /v
wevtutil gl Security
~~~

Lire les paramètres résultants disponibles et la capacité du journal Security. Noter les erreurs, le fuseau, l'hôte et l'heure UTC. Dans un domaine, comparer avec les stratégies autorisées via les outils d'administration; une capture locale n'est pas une cartographie de toutes les GPO.

## 4. Sauvegarder la configuration sans la modifier
L'export auditpol comporte des paramètres système, par utilisateur et options d'audit. Il doit rester dans un emplacement protégé. Aucun changement de stratégie n'est réalisé ici.

~~~powershell
$dir=Join-Path $env:LOCALAPPDATA ('DFIR-Audit-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir -ErrorAction Stop | Out-Null
$backup=Join-Path $dir 'auditpolicy-before.csv'
& auditpol.exe /backup "/file:$backup"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $backup)) {
  throw 'Sauvegarde non confirmee'
}
Get-FileHash -LiteralPath $backup -Algorithm SHA256
~~~

La restauration via auditpol /restore est une opération de modification; ne pas l'exécuter dans ce lot. En contexte de changement réel, prévoir approbation, sauvegarde vérifiée, test isolé et contrôle des stratégies de domaine qui pourraient réappliquer des paramètres. Ne pas restaurer une configuration ancienne sans connaître les changements survenus depuis.

## 5. Validation par les événements
~~~powershell
Get-WinEvent -FilterHashtable @{
  LogName='Security'; Id=4624,4625,4688
  StartTime=(Get-Date).AddHours(-24)
} -MaxEvents 50 |
  Group-Object Id | Select-Object Name,Count
~~~
Les comptes représentent au maximum 50 événements combinés. Ce ne sont ni des taux de couverture ni les statistiques des dernières 24 heures. Corréler le résultat avec la configuration et produire une activité bénigne autorisée en VM si besoin.

## 6. Exercice
Un hôte affiche l'audit de création de processus activé, mais les événements 4688 ne contiennent pas de ligne de commande. Quelles hypothèses examiner ?
**Corrigé :** vérifier la politique distincte d'inclusion de la ligne de commande, sa valeur résultante, la version de l'événement, les droits et la période. Ne pas conclure automatiquement à une altération malveillante.

## 7. Livrable de validation
Créer un tableau avec colonnes : sous-catégorie, valeur attendue, valeur observée, événement vérifié, période, limitation, action proposée. Distinguer « non configuré », « non observé » et « non vérifiable ». Ne pas confondre couverture de journalisation et conformité certifiée.

## Sources
- [Microsoft — Advanced Audit Policy Configuration](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/advanced-audit-policy-configuration)
- [Microsoft — Audit de la ligne de commande](https://learn.microsoft.com/fr-fr/windows-server/identity/ad-ds/manage/component-updates/command-line-process-auditing)
- [Microsoft — auditpol backup](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/auditpol-backup)
- [Microsoft — auditpol restore](https://learn.microsoft.com/en-ca/windows-server/administration/windows-commands/auditpol-restore)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
