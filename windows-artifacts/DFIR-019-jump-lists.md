---
id: DFIR-019
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-019 — Jump Lists — activité documentaire par application

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Utilisation exclusivement dans un périmètre autorisé. Sources consultées le 31/12/2026.

## Objectifs
Identifier les traces d'interaction associées aux applications Windows, analyser les listes automatiques et personnalisées, et comparer leurs indications aux LNK et aux journaux.

## 1. Fonctionnement
Les Jump Lists sont utilisées par le Shell Windows pour présenter des destinations associées à des applications. Elles peuvent refléter des éléments récents, fréquents ou épinglés, selon le logiciel et les réglages. Elles ne couvrent pas toute l'activité d'un utilisateur. Leur interprétation dépend de l'application, de la version de Windows et du format de la liste.

Les dossiers typiques dans un profil sont :
- %APPDATA%\Microsoft\Windows\Recent\AutomaticDestinations
- %APPDATA%\Microsoft\Windows\Recent\CustomDestinations

Les fichiers automaticDestinations-ms reposent sur un conteneur Compound File et peuvent comporter un flux DestList et des entrées au format Shell Link. Les customDestinations-ms sont structurés différemment, avec des entrées de destination définies par l'application ; ne pas supposer qu'ils présentent les mêmes champs.

| Élément | Utilité | Limite |
|---|---|---|
| AppID du nom de fichier | Rapprocher une liste d'une application | Correspondance à vérifier |
| Destination | Identifier le chemin ou l'objet | Peut être absent ou périmé |
| Temps DestList | Piste chronologique selon le format | Pas garanti comme heure exacte d'ouverture |
| État épinglé | Contexte de conservation | Pas preuve d'usage récent |
| LNK interne | Métadonnées complémentaires | Peut concerner la cible et non l'action |

## 2. Collecte
Acquérir les deux dossiers pour chaque profil autorisé depuis une image ou un état cohérent. Documenter le profil, SID, build Windows, emplacement, empreintes et méthode. Garder les noms d'origine et les métadonnées du conteneur. Les données pouvant révéler des usages privés, définir au préalable la période et le périmètre de recherche, et filtrer les copies plutôt que publier les fichiers bruts.

## 3. Analyse avec JLECmd
Installer une version officielle compatible avec le poste d'analyse. Les dossiers de travail ci-dessous contiennent les copies extraites.

~~~powershell
New-Item -ItemType Directory -Path 'D:\DFIR\out\jumplists' -Force
.\JLECmd.exe -h
.\JLECmd.exe -d 'D:\DFIR\work\JumpLists' --csv 'D:\DFIR\out\jumplists'
~~~

Conserver les exports séparés selon le type de destination. Examiner les AppID inconnus sans les identifier de manière arbitraire. Examiner, lorsqu'ils existent, les chemins de cible, le flux DestList, l'état épinglé et les temps. Vérifier les correspondances AppID à partir du logiciel installé et de références documentées. Ne pas confondre le temps externe du conteneur avec celui d'une entrée interne, ni un compteur de destination avec un compteur exhaustif de lectures.

## 4. Laboratoire reproductible
Dans une VM de test, ouvrir deux documents fictifs avec une application compatible avec les Jump Lists, en notant les heures. Si la fonctionnalité est disponible, épingler l'un des documents et rouvrir l'autre. Acquérir les dossiers avant et après et comparer les exports. Ne pas modifier les réglages de confidentialité d'un poste réel pour obtenir des traces supplémentaires. Si aucune entrée n'apparaît, consigner le logiciel, le build et les paramètres connus ; répéter avec une autre application dans la VM.

## 5. Cas pratique
Un document apparaît dans une liste liée à une application et à un profil. On peut documenter cette association avec une source précise. Pour montrer une ouverture à une heure donnée, chercher un LNK concordant, une télémétrie applicative ou un journal de processus. Une liste peut provenir d'un profil migré ou restauré : vérifier la cohérence du volume, des dates et du contexte d'acquisition. Un profil n'identifie pas forcément la personne physique : session partagée, accès distant ou opération automatisée sont des hypothèses alternatives.

Créer une timeline avec source, fichier de liste, AppID, type de temps, destination, profil et niveau de confiance. Les doublons issus des LNK internes doivent rester liés à leur conteneur ; deux représentations du même événement ne constituent pas automatiquement deux preuves indépendantes.

## 6. Critères de validation
- Distinguer listes automatiques et personnalisées.
- Expliquer la différence entre épinglage, présence et activité récente.
- Relier une entrée à une autre source et documenter les ambiguïtés.

## Références
- [JLECmd — documentation et versions](https://github.com/EricZimmerman/JLECmd)
- [Microsoft — spécification Shell Link](https://learn.microsoft.com/en-us/openspecs/windows_protocols/ms-shllink)

## Navigation
- [Index du lot 004](../DFIR-Lot-004-index.md)
- [DFIR-004 — Collecte et préservation](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
