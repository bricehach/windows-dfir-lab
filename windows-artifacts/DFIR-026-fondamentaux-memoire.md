---
id: DFIR-026
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, memory-forensics]
---

# DFIR-026 — Fondamentaux de l'investigation mémoire Windows

> Niveau SOC L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
- Comprendre la différence entre mémoire physique, virtuelle et acquisition forensique.
- Identifier les questions auxquelles une image mémoire peut répondre et celles qu'elle ne résout pas.
- Définir les conditions d'une collecte proportionnée et reproductible.

## 1. Modèle de mémoire
La RAM contient des données qui évoluent continuellement pendant le fonctionnement de Windows. Chaque processus dispose d'un espace d'adresses virtuelles ; les tables de pages permettent de relier les adresses exploitables à la mémoire physique, lorsqu'un contenu est effectivement résident. Toutes les adresses virtuelles ne correspondent pas à des octets présents dans une image RAM. Certaines pages peuvent être non résidentes, compressées ou absentes de l'acquisition. Les ressources du noyau, les objets de processus et de threads, ainsi que des structures réseau contribuent à la reconstruction de l'état du système.

| Élément | Intérêt | Limite |
|---|---|---|
| RAM physique | État volatil du système | Change durant l'acquisition |
| Espace virtuel | Contexte d'un processus | Adresse virtuelle différente d'un offset physique |
| Objet noyau de processus | Identité, relations et temps possibles | Objet éventuellement résiduel |
| Image de crash | Analyse d'un état de panne | Couverture variable selon type de dump |
| Fichier de pagination | Pages potentiellement non résidentes | Acquisition et interprétation distinctes |

Un dump de processus individuel, une image RAM et un crash dump ne sont pas interchangeables. Un fichier au suffixe .dmp ne suffit pas à reconnaître sa couverture. Les formats, types de captures et informations complémentaires doivent être identifiés par la documentation de l'outil d'acquisition.

## 2. Décision d'acquérir
Une acquisition de mémoire peut être pertinente pour examiner un processus actif, une connexion réseau associée ou un état difficilement visible dans les journaux. Elle n'est pas obligatoire pour chaque alerte. Évaluer le mandat, la criticité du poste, la volatilité, le risque de perturber le système, le volume de données et la disponibilité d'une alternative. Une mesure de confinement urgente peut être prioritaire ; le choix et ses conséquences doivent être documentés. Ne pas arrêter systématiquement la machine ni retarder une action de sûreté à cause de cette fiche.

Une image RAM peut contenir des informations très sensibles et des données de tiers. L'analyse doit être autorisée et ciblée. Stocker l'image chiffrée, avec accès limité et durée de conservation définie. Ne publier ni image réelle, ni mémoire extraite, ni secrets. Pour la formation, utiliser une VM dédiée, sans identité réelle ni comptes personnels.

## 3. Traçabilité
Avant la capture, définir un identifiant de dossier et une question d'enquête. Consigner build, architecture, nom fictif du système, fuseau, heure UTC, quantité de RAM, état réseau et outil envisagé. Les opérations de lecture en direct ont elles-mêmes un effet sur l'état RAM. Une capture physique n'est donc pas forcément un instantané atomique. Conserver les heures de début et fin et les erreurs. Après la capture, calculer une empreinte SHA-256, préserver l'original et produire une copie de travail vérifiée.

## 4. Laboratoire de raisonnement
Sur une VM Windows dédiée, ouvrir un programme standard inoffensif et relever son PID et l'heure UTC. Comparer un inventaire logique pris avant capture à un résultat de Volatility obtenu sur une image autorisée. Sans modifier les paramètres d'un poste réel, noter un écart entre les deux listes et proposer deux explications possibles.

~~~powershell
Get-Date -Format o
Get-Process | Select-Object Id, ProcessName
Get-CimInstance Win32_OperatingSystem |
    Select-Object Caption, Version, BuildNumber, OSArchitecture
~~~

Ces commandes donnent des observations courantes, pas une image mémoire. Leur exécution fait partie du scénario et doit être consignée. Ne pas prétendre avoir obtenu ces résultats sans réaliser le laboratoire.

## 5. Conclusion et critères d'acceptation
Un analyste doit pouvoir différencier une trace présente dans l'image, une donnée décodée et une hypothèse. Documenter les sources absentes, la fenêtre de capture, les limites du parseur et le risque d'incohérence temporelle. Produire une fiche de décision, une matrice de sources et une chronologie d'au moins cinq observations. Expliquer pourquoi l'absence d'une structure mémoire ne suffit pas à écarter une hypothèse d'incident.

## Références
- [Microsoft — espaces d'adresses virtuelles](https://learn.microsoft.com/en-us/windows/desktop/Memory/virtual-address-space)
- [NIST SP 800-86 — guide d'intégration des techniques forensiques](https://nvlpubs.nist.gov/nistpubs/legacy/sp/nistspecialpublication800-86.pdf)

## Navigation
- [Index du lot 006](../DFIR-Lot-006-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 005 — Activité utilisateur](../DFIR-Lot-005-index.md)
