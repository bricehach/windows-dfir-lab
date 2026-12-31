---
title: "Méthodologie d'investigation numérique"
id: DFIR-001
version: 0.1.0
date: 2026-12-31
status: "Brouillon — exemples relus, non exécutés"
tags: [dfir, windows, laboratoire]
---

# DFIR-001 — Méthodologie d'investigation numérique

> Documentation originale en cours de validation. Niveau fondamental. Les commandes sont destinées à une VM dont l'utilisation est autorisée. Les résultats décrits sont attendus, non mesurés. Sources consultées le 31/12/2026.

## Objectifs
- Distinguer détection, réponse et investigation.
- Définir un mandat, des hypothèses et des critères de conclusion.
- Préserver les données utiles et rendre le raisonnement reproductible.

## 1. DFIR, SOC et réponse à incident
Le SOC traite une alerte dans le contexte opérationnel. L'investigation numérique examine les traces disponibles pour établir ce qui est arrivé et ce qui reste incertain. La réponse à incident vise notamment à limiter les impacts et rétablir les services; elle peut modifier l'environnement. Les deux activités doivent être coordonnées, car une remédiation peut faire disparaître certaines traces. Le NIST SP 800-86 propose une démarche en quatre activités : collecte, examen, analyse et restitution. Il s'agit d'une référence méthodologique, pas d'une procédure judiciaire universelle.

## 2. Définir le périmètre avant la collecte
| Élément | Exemple fictif |
|---|---|
| Question | Pourquoi un accès à LAB-W11 a-t-il échoué ? |
| Autorisation | Propriétaire de la VM de formation |
| Période initiale | 09:00–09:30 UTC, à élargir si nécessaire |
| Sources | Security.evtx, System.evtx, notes de laboratoire |
| Limites | Aucun accès à une machine tierce, aucune collecte de secrets |

Une question précise permet d'éviter une collecte excessive. En environnement professionnel, préciser qui autorise la collecte, les restrictions de données et la durée de conservation. Une décision urgente de confinement relève du responsable autorisé; la documenter avant et après quand c'est possible.

## 3. Cycle d'investigation
~~~mermaid
flowchart TD
 A[Question et mandat] --> B[Collecte proportionnée]
 B --> C[Préservation et contrôle d'intégrité]
 C --> D[Examen et normalisation]
 D --> E[Corrélation et hypothèses]
 E --> F{Éléments suffisants ?}
 F -->|Non| B
 F -->|Oui| G[Conclusion et restitution]
~~~

| Activité | Trace attendue |
|---|---|
| Collecte | Source, date UTC, opérateur, méthode, fichier |
| Examen | Filtres, outils, versions, erreurs |
| Analyse | Observations, hypothèses alternatives et contradictions |
| Restitution | Chronologie, conclusion motivée, limites |

## 4. Faits, interprétations et hypothèses
- Fait : le fichier exporté contient deux événements 4625 à 09:02 et 09:03.
- Interprétation : deux tentatives d'ouverture de session ont échoué sur la machine qui les a enregistrées.
- Hypothèse : une erreur de mot de passe utilisateur; une application mal configurée est également plausible.
- Conclusion provisoire : données insuffisantes pour attribuer une activité malveillante.

Ne pas transformer une absence d'événement en preuve d'absence de comportement. Vérifier la période, le canal, la politique d'audit et la rétention.

## 5. Laboratoire de raisonnement (aucune machine réelle nécessaire)
Données entièrement synthétiques, non issues d'une capture réelle :

| UTC | ID | Détail synthétique |
|---|---:|---|
| 09:02:10 | 4625 | compte LAB-USER, type 2 |
| 09:02:40 | 4625 | même compte, type 2 |
| 09:03:15 | 4624 | même compte, type 2 |

Exercice : rédiger une conclusion de cinq lignes, proposer deux causes alternatives, préciser quelles données pourraient les départager.

**Corrigé indicatif :** deux échecs suivis d'un succès sont compatibles avec une erreur de saisie puis une connexion correcte. La séquence n'établit ni la personne à l'origine des actions ni une intention. Des observations autorisées du laboratoire, des informations de session et le contexte d'authentification peuvent aider à trancher. Indiquer l'absence de preuve d'une intrusion, sans conclure qu'il n'y en a pas eu.

## 6. Erreurs fréquentes
- Écraser le fichier collecté en le traitant comme un fichier de travail.
- Exécuter un traitement modifiant l'hôte sans autorisation.
- Confondre une alerte avec une conclusion.
- Omettre les données manquantes ou les événements contredisant une hypothèse.
- Joindre des journaux non expurgés à un rapport public.

## 7. Modèle de restitution
~~~text
Question / mandat :
Périmètre et période UTC :
Données et empreintes :
Méthodes, versions, filtres :
Observations vérifiables :
Hypothèses et contre-indications :
Conclusion et niveau de confiance :
Limites et actions suivantes :
~~~

## Sources
- [NIST SP 800-86 — Guide to Integrating Forensic Techniques into Incident Response](https://doi.org/10.6028/NIST.SP.800-86)
- [Microsoft — Audit Logon](https://learn.microsoft.com/windows/security/threat-protection/auditing/audit-logon)

Suite : [architecture des journaux](../windows-event-logs/DFIR-002-architecture-journaux-windows.md).

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale, revue documentaire; validation Windows en attente.
