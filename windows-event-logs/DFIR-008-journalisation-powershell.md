---
title: "Journalisation PowerShell et analyse des blocs de script"
id: DFIR-008
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-008 — Journalisation PowerShell et analyse des blocs de script

> Niveau intermédiaire. Documentation originale, relue sur sources officielles le 31/12/2026. Commandes à tester sur VM autorisée. Les résultats décrits sont attendus, non mesurés.

## Objectifs
Identifier les sources de télémétrie PowerShell et comprendre les limites des événements 4103 et 4104. Retrouver une activité bénigne dans une VM sans changer sa politique.

## 1. Sources de télémétrie
| Mécanisme | Apport | Limite |
|---|---|---|
| Module logging | Activité des modules sélectionnés, notamment événements 4103 | Dépend de la configuration |
| Script block logging | Contenu des blocs de script traités, notamment 4104 | Peut contenir des secrets, données privées ou blocs fragmentés |
| Transcription | Entrées et sorties textuelles de session selon configuration | Fichiers à protéger; ne couvre pas absolument toute activité système |
| Événement Security 4688 | Création du processus | Dépend de l'audit; pas nécessairement de contenu de script |
| Sysmon 1 | Contexte du processus | Dépend des filtres; n'est pas la trace complète de l'interpréteur |

Windows PowerShell 5.1 et PowerShell 7 coexistent sur certaines machines. Le premier utilise généralement Microsoft-Windows-PowerShell/Operational; PowerShell 7 utilise PowerShellCore/Operational lorsque le fournisseur est enregistré. Vérifier l'hôte plutôt que supposer la présence du canal.

## 2. Vérifier la version et les canaux
~~~powershell
$PSVersionTable | Select-Object PSVersion,PSEdition
Get-WinEvent -ListLog '*PowerShell*' -ErrorAction SilentlyContinue |
  Select-Object LogName,IsEnabled,RecordCount
~~~
Une sortie vide n'est pas une preuve d'absence de PowerShell. Documenter les erreurs éventuelles, puis vérifier les canaux et droits.

## 3. Observer des événements sans divulguer leur contenu
~~~powershell
$log='Microsoft-Windows-PowerShell/Operational'
Get-WinEvent -FilterHashtable @{
  LogName=$log; Id=4103,4104
  StartTime=(Get-Date).AddHours(-24)
} -MaxEvents 20 |
  Select-Object TimeCreated,Id,RecordId,ProviderName
~~~
N'exécuter que si le canal existe. Pour PowerShell 7, sélectionner le canal confirmé. La lecture de messages complets peut exposer des données privées : ne pas afficher ou envoyer ces champs hors de la VM sans autorisation.

## 4. Laboratoire bénin
Sur une VM où la journalisation des blocs de script a déjà été activée par l'administrateur, ouvrir une nouvelle session PowerShell appropriée; exécuter une activité identifiable, sans information réelle :
~~~powershell
$labMarker='DFIR-LAB-008-SYNTHETIC'
Write-Output $labMarker
Get-Date | Out-Null
~~~
Observer ensuite la fenêtre temporelle dans le canal correspondant. Le résultat attendu est un bloc contenant le marqueur si les conditions de collecte sont remplies. Ne pas confondre cette attente avec un résultat mesuré.

Dans une session d'analyse autorisée, examiner un événement 4104 :
~~~powershell
$e=Get-WinEvent -FilterHashtable @{
  LogName=$log; Id=4104
} -MaxEvents 1
if ($e) {
  $fields=@{}
  foreach ($n in ([xml]$e.ToXml()).Event.EventData.Data) {
    $fields[[string]$n.Name]=$n.InnerText
  }
  [pscustomobject]@{
    ScriptBlockId=$fields['ScriptBlockId']
    MessageNumber=$fields['MessageNumber']
    MessageTotal=$fields['MessageTotal']
    RecordId=$e.RecordId
  }
}
~~~
Les champs de séquence lorsqu'ils existent servent à détecter une fragmentation. La reconstruction doit être réalisée avec les pièces disponibles, en tenant compte de l'hôte, du bloc, de la fenêtre temporelle et des doublons. Ne pas supposer que le bloc est complet s'il manque un fragment.

## 5. Confidentialité et gouvernance
Les scripts peuvent contenir des informations sensibles. Microsoft recommande Protected Event Logging pour les usages de script block logging au-delà du diagnostic; étudier sa gestion des certificats et des clés avant mise en place. Ne jamais collecter de vrais secrets pour tester cette fonctionnalité. Prévoir accès minimal, rétention, contrôle des droits et vérification sur un échantillon de test.

## 6. Exercice
Deux événements 4104 d'un même hôte et bloc portent les numéros 1/3 et 3/3. Le contenu reconstitué est-il complet ?
**Corrigé :** non, le fragment 2 manque. Rechercher la pièce dans les sources autorisées et présenter la reconstruction comme partielle si elle demeure introuvable. Vérifier si plusieurs fragments identiques existent avant de les dédupliquer.

## Sources
- [Microsoft — journalisation Windows PowerShell 5.1](https://learn.microsoft.com/fr-fr/powershell/module/microsoft.powershell.core/about/about_logging?view=powershell-5.1)
- [Microsoft — journalisation PowerShell 7 sur Windows](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logging_windows)
- [DFIR-006 — Sysmon](../sysmon/DFIR-006-sysmon-architecture-configuration.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
