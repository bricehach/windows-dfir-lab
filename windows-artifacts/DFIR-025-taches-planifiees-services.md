---
id: DFIR-025
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-025 — Tâches planifiées et services — investigation défensive

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Inventorier des configurations de tâches et de services Windows, distinguer création, modification et exécution, et corréler une configuration anormale à des journaux de sécurité. Le sujet est traité uniquement sous l'angle de l'investigation et du contrôle défensif.

## 1. Cartographie
Le Planificateur de tâches et le Service Control Manager sont des composants légitimes. Leur présence ne constitue pas un indicateur de compromission. Examiner les configurations et le contexte d'installation plutôt que le seul nom de l'objet.

| Source | Information | Limite |
|---|---|---|
| %SystemRoot%\System32\Tasks | Définitions de tâches | État au moment de l'acquisition |
| SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\TaskCache | Métadonnées de tâches | Rapprocher avec fichiers et journaux |
| SYSTEM\ControlSet00x\Services | Configuration des services et pilotes | Configuration ne prouve pas démarrage |
| Security 4698 / 4699 / 4702 | Création / suppression / modification d'une tâche | Dépend de l'audit et de la rétention |
| Security 4697 / System 7045 | Installation de service | Sources et champs différents |
| TaskScheduler/Operational | Activité du planificateur lorsque journalisée | Couverture variable |

Pour les tâches, relever chemin, nom, principal, déclencheurs, actions et paramètres autorisés à l'analyse. Pour les services, relever nom interne, image, compte, type, mode de démarrage et configuration du service. Certains services s'exécutent dans un processus hôte partagé ; ne pas assimiler le chemin de l'hôte à la bibliothèque effective. Examiner les chemins et signatures sur copies de fichiers autorisées, sans lancer les actions.

## 2. Collecte
Préserver les fichiers de tâches, ruches SYSTEM/SOFTWARE et journaux de transaction, EVTX Security, System et TaskScheduler/Operational selon disponibilité. Documenter la configuration d'audit connue et les limites temporelles. Ne pas activer un canal ni désactiver une tâche ou un service sur un système investigué uniquement pour faire le laboratoire. Une remédiation doit suivre un processus distinct et approuvé.

## 3. Inventaire en lecture seule sur VM
Les commandes suivantes observent l'état présent, sans démarrer, arrêter ni modifier un objet. Les sorties légitimes peuvent inclure des chemins ou arguments confidentiels : conserver localement et anonymiser.

~~~powershell
Get-ScheduledTask |
    Select-Object TaskPath, TaskName, State

Get-CimInstance -ClassName Win32_Service |
    Select-Object Name, DisplayName, State, StartMode, StartName, PathName
~~~

Pour obtenir un objet de tâche de test déjà identifié par l'analyste, consulter sa définition et ses champs Actions, Principal et Triggers, sans suivre les chemins référencés ni exécuter les actions. Sur les copies de journaux EVTX, examiner les événements :

~~~powershell
Get-WinEvent -FilterHashtable @{
    Path = 'D:\DFIR\work\Security.evtx'
    Id = 4697,4698,4699,4702
} | Select-Object TimeCreated, Id, RecordId, ProviderName

Get-WinEvent -FilterHashtable @{
    Path = 'D:\DFIR\work\System.evtx'
    Id = 7045
} | Select-Object TimeCreated, Id, RecordId, ProviderName
~~~

Le filtre ne garantit pas la présence d'un événement ; noter les erreurs et vérifier le canal et le fournisseur. Examiner le XML brut pour les champs propres à la version et préserver les identifiants d'enregistrement. Normaliser ensuite les heures UTC en gardant les données originales.

## 4. Laboratoire
Dans une VM autorisée, inventorier une tâche standard et un service standard existants. Sélectionner une période d'activité documentée et rechercher les événements disponibles. Comparer la configuration actuelle aux snapshots antérieurs si disponibles. Pour un exercice d'analyse de modification, utiliser un jeu d'EVTX synthétiques préparé par le formateur ou les traces d'une installation logicielle légitime autorisée ; noter les actions exactes. Aucune création de mécanisme de persistance ni exécution de binaire inconnu n'est nécessaire.

## 5. Raisonnement
Une tâche nouvellement enregistrée ou un service installé mérite une vérification si le nom, l'éditeur, l'emplacement ou le compte diffère de la référence connue. Cela peut correspondre à un logiciel métier ou une mise à jour. Chercher le processus créateur si la télémétrie est disponible, l'éditeur, l'installation attendue et les événements de démarrage ou de processus. Une tâche enregistrée n'est pas une tâche exécutée. Une signature valide ne garantit pas la légitimité de l'usage. Séparer constat, hypothèse, corroboration et décision d'escalade.

## 6. Critères d'acceptation
Produire un inventaire anonymisé, cinq lignes de timeline ou observations de couverture, une comparaison à la référence et un rapport qui distingue création et exécution. Ne pas altérer les configurations sur un poste de production.

## Références
- [Microsoft — Event 4698](https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4698)
- [Microsoft — événements à surveiller](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/Appendix-L--Events-to-Monitor)
- [Microsoft — Get-ScheduledTask](https://learn.microsoft.com/powershell/module/scheduledtasks/get-scheduledtask)

## Navigation
- [Index du lot 005](../DFIR-Lot-005-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 004 — NTFS et traces d'activité](../DFIR-Lot-004-index.md)
