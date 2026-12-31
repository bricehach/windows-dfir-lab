---
title: "Sysmon — architecture, configuration et analyse"
id: DFIR-006
version: 0.1.0
date: 2026-12-31
status: "Brouillon — validation pratique en attente"
tags: [dfir, windows, laboratoire]
---

# DFIR-006 — Sysmon — architecture, configuration et analyse

> Niveau intermédiaire. Documentation originale, relue sur sources officielles le 31/12/2026. Commandes à tester sur VM autorisée. Les résultats décrits sont attendus, non mesurés.

## Objectifs
- Comprendre le rôle du service et du pilote Sysmon, et la relation avec le journal d'événements.
- Évaluer une installation existante sans modifier sa configuration.
- Corréler les créations de processus avec des événements associés.

## 1. Positionnement
Sysmon (System Monitor) est un composant Sysinternals qui enrichit la télémétrie Windows. Une fois installé, son service et son pilote persistent après redémarrage. Il produit des événements structurés, notamment sur les processus, fichiers et connexions réseau selon la configuration. Les données alimentent le SOC et les investigations DFIR; Sysmon ne constitue pas un antivirus ou une solution de réponse à incident complète. Une règle de collecte ne constitue pas une règle d'alerte.

Le canal habituel est Microsoft-Windows-Sysmon/Operational. Les règles XML déterminent la couverture; une absence de trace peut résulter d'un filtre, d'une erreur de collecte ou de la rétention.

## 2. Sélection d'événements
| ID | Nature | Interprétation et limite |
|---:|---|---|
| 1 | Création de processus | Image, ligne de commande et contexte selon version; ne suffit pas à prouver la malveillance |
| 3 | Connexion réseau | Association au processus; collecte réseau non active par défaut avec les paramètres d'installation classiques |
| 5 | Fin de processus | Complète la chronologie; ne prouve pas une fermeture normale |
| 11 | Création ou écrasement de fichier | Dépend des filtres; pas une trace de toutes les lectures |
| 13 | Modification de valeur de registre | Certaines données seulement; contexte à confirmer |
| 16 | Changement de configuration Sysmon | Identifier une modification de la collecte |
| 22 | Requête DNS | Inclut résultats positifs ou négatifs; ne démontre pas une connexion réussie |
| 255 | Erreur Sysmon | Documenter les anomalies de collecte |

## 3. Configuration : comprendre avant de modifier
Une configuration XML spécifie notamment la version de schéma, les algorithmes de hachage et les règles de filtrage. Ne pas recopier une configuration lourde provenant d'une source inconnue. Vérifier la version, les exclusions, le volume, les ressources et la politique de conservation. Une configuration trop large peut collecter des secrets dans des arguments de processus et saturer le stockage.

Pour le premier laboratoire, utiliser une VM déjà équipée de Sysmon par son propriétaire. Si Sysmon absent, noter la limite : ne pas installer de service sur une machine de production pour compléter un exercice. Pour préparer une installation future, consulter la signature du binaire officiel et le schéma supporté; sauvegarder configuration et état de VM, prévoir rétablissement par l'administrateur.

## 4. Laboratoire en lecture seule
~~~powershell
Get-Service -Name '*Sysmon*' -ErrorAction SilentlyContinue
$log = 'Microsoft-Windows-Sysmon/Operational'
Get-WinEvent -ListLog $log |
  Select-Object LogName,IsEnabled,RecordCount,MaximumSizeInBytes
Get-WinEvent -FilterHashtable @{
  LogName=$log; Id=1,3,5,11,16,22,255
  StartTime=(Get-Date).AddHours(-1)
} -MaxEvents 30 |
  Select-Object TimeCreated,Id,RecordId,ProviderName
~~~
Si le canal est absent, arrêter cette procédure. Si la lecture est refusée, demander uniquement les droits autorisés; ne pas désactiver la protection du poste. La limite de 30 événements interdit de calculer des statistiques exhaustives.

Extraire les champs d'un événement de type 1, sans afficher sa ligne de commande potentiellement sensible :
~~~powershell
$e = Get-WinEvent -FilterHashtable @{LogName=$log; Id=1} -MaxEvents 1
if ($e) {
  $fields = @{}
  foreach ($n in ([xml]$e.ToXml()).Event.EventData.Data) {
    $fields[[string]$n.Name] = $n.InnerText
  }
  [pscustomobject]@{
    UTC=$e.TimeCreated.ToUniversalTime().ToString('o')
    ProcessGuid=$fields['ProcessGuid']
    ParentProcessGuid=$fields['ParentProcessGuid']
    Image=Split-Path ([string]$fields['Image']) -Leaf
  }
}
~~~

## 5. Exercice de corrélation
Cas synthétique : LAB-A enregistre un ID 1 ProcessGuid A à 08:00, un ID 22 avec A à 08:01, puis un ID 5 avec A à 08:03. Que peut-on conclure ?
**Corrigé :** les trois enregistrements peuvent être liés à une même instance de processus sur le même hôte. La requête DNS n'établit ni la réussite de la communication ni une compromission. Examiner image, parent, contexte et politique de collecte. Le PID seul est insuffisant car il peut être réutilisé.

## 6. Critères d'acceptation
- [ ] Canal identifié et état documenté.
- [ ] Événement 1 identifié, ou absence justifiée.
- [ ] Corrélation par ProcessGuid et hôte expliquée.
- [ ] Couverture et filtres explicités; aucune donnée brute publiée.

## Sources
- [Microsoft Sysinternals — Sysmon](https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon)
- [DFIR-003 — Event ID de sécurité](../event-id/DFIR-003-event-id-securite.md)

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale; validation pratique en attente.
