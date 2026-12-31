---
id: DFIR-029
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, memory-forensics]
---

# DFIR-029 — Investigation des processus en mémoire

> Niveau SOC L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Comparer différentes méthodes d'énumération des processus, interpréter les relations parent-enfant et produire un rapport de triage sans assimiler une anomalie structurelle à une compromission.

## 1. Objets de processus
Windows expose les processus au moyen d'identifiants (PID) et de structures de noyau. Le PID identifie un processus durant sa vie ; un identifiant peut être réutilisé après libération. Un rapprochement doit donc considérer la machine, l'image, le PID, le temps de création et, si disponible, l'adresse de l'objet. Le Parent PID est un indice de relation de création ; le parent peut avoir terminé et son identifiant avoir été réutilisé. Un nom d'image court ne représente pas nécessairement un chemin complet.

| Plugin | Usage | Précaution |
|---|---|---|
| windows.pslist | Énumérer des processus via les structures de liste | Pas une vue universelle de tous les objets |
| windows.psscan | Rechercher des objets de processus par analyse des structures mémoire | Résidus et résultats incomplets possibles |
| windows.pstree | Organiser les relations parent-enfant | Parent absent ou PID réutilisé |
| windows.info | Contexte d'interprétation de l'image | Identifier les limites avant la comparaison |

Les résultats de pslist et psscan ne sont pas indépendants au sens d'une source externe : ils analysent la même image. La présence d'un processus uniquement via un scan ne prouve pas sa dissimulation ; il peut notamment être terminé, résiduel ou mal décodé.

## 2. Analyse hors ligne
Utiliser le même environnement Volatility 3 et la même copie vérifiée de l'image pour les trois analyses. Les sorties restent sur le système d'analyse autorisé. Vérifier la présence des plugins avec l'aide.

~~~powershell
$Image = 'D:\DFIR\work\image.raw'
$Vol = 'D:\DFIR\venvs\vol3\Scripts\vol.exe'
& $Vol --offline -f $Image windows.pslist
& $Vol --offline -f $Image windows.psscan
& $Vol --offline -f $Image windows.pstree
~~~

Examiner les temps de création et de fin lorsqu'ils sont disponibles et leur sémantique. Conserver les valeurs indisponibles telles quelles. Relever les décalages de présentation physique ou virtuelle, sans comparer directement des offsets de nature différente. Examiner d'abord les informations d'identité ; la collecte des espaces mémoire des processus n'est pas nécessaire pour cet exercice.

## 3. Méthode de triage
1. Délimiter l'image, contrôler son intégrité, la version de Windows et la qualité du décodage.
2. Construire une table de rapprochement comportant PID, PPID, nom, création, fin, présence dans chaque plugin et source.
3. Identifier les ambiguïtés et les changements plausibles : applications courtes, services opérant sous des hôtes partagés, processus terminés avant la capture.
4. Examiner l'hypothèse concurrente d'une erreur de décodage ou de couverture avant toute conclusion forte.
5. Corréler avec les événements 4688 et Sysmon 1 si disponibles, avec le chemin observé et les métadonnées des fichiers acquis légalement.

Exemple de conclusion non probante : « PID 4120 trouvé seulement par psscan ». Formulation préférable : « Un objet de processus correspondant à PID 4120 apparaît dans le scan ; son absence de la liste reste à expliquer avec les temps, la provenance et les journaux ». Les noms et valeurs de l'exemple sont fictifs. L'escalade SOC dépend de l'ensemble des indices, pas du nombre de résultats atypiques.

## 4. Laboratoire
Dans une VM isolée, ouvrir une application standard puis une deuxième qui sera fermée avant l'acquisition. Noter leur PID, heure de lancement et fin. Capturer via la procédure approuvée, comparer les vues Volatility et la télémétrie de processus disponible. Ne simuler aucun programme malveillant. Relever les résultats effectivement observés, y compris si aucun objet résiduel n'est retrouvé.

## 5. Livrables et critères
Fournir au moins cinq lignes de la matrice, un arbre de processus annoté, les hypothèses concurrentes et une conclusion limitée à la couverture disponible. Expliquer la différence entre un PID, un offset et une identité de processus. Les sorties contenant des informations personnelles ne doivent pas être publiées.

## Références
- [Microsoft — identifiants et handles de processus](https://learn.microsoft.com/en-us/windows/win32/procthread/process-handles-and-identifiers)
- [Microsoft — PROCESS_INFORMATION](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/ns-processthreadsapi-process_information)
- [Volatility — tutoriel Windows](https://volatility3.readthedocs.io/en/v2.5.0/getting-started-windows-tutorial.html)
- [Volatility — psscan](https://volatility3.readthedocs.io/en/v2.5.2/volatility3.plugins.windows.psscan.html)

## Navigation
- [Index du lot 006](../DFIR-Lot-006-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 005 — Activité utilisateur](../DFIR-Lot-005-index.md)
