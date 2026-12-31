---
id: DFIR-020
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-020 — SRUM — consommation de ressources et activité réseau

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Utilisation exclusivement dans un périmètre autorisé. Sources consultées le 31/12/2026.

## Objectifs
Exploiter la base de télémétrie Windows SRUM pour examiner des usages de ressources et de réseau par application et utilisateur, sans la confondre avec une capture de paquets.

## 1. Architecture
Le System Resource Usage Monitor conserve des données de consommation dans une base ESE, généralement %SystemRoot%\System32\sru\SRUDB.dat. Plusieurs tables et identifiants relient les applications, les utilisateurs et des mesures. Les tables présentes, leur fréquence d'alimentation et leur période de rétention varient avec la version, les services et l'état du système. La base est potentiellement verrouillée sur une installation active.

| Famille de mesures | Question d'analyse | Ne permet pas seule de conclure |
|---|---|---|
| Utilisation réseau | Quelle application présente un volume d'activité ? | Hôte distant, protocole, contenu |
| Connectivité | Quels éléments de connexion sont visibles ? | Historique exhaustif des connexions individuelles |
| Ressources applicatives | Quels usages de ressources sont relevés ? | Heure exacte de lancement |
| Identifiants d'application / utilisateur | Quelle entité est associée à l'enregistrement ? | Identité certaine de la personne physique |

Les mesures agrégées ne doivent pas être converties en événements instantanés. Un volume sortant élevé peut provenir d'une sauvegarde, d'une synchronisation ou d'une application métier.

## 2. Collecte et intégrité
Sur une acquisition cohérente en lecture seule, extraire le répertoire sru, y compris les fichiers auxiliaires ESE disponibles, et la ruche SOFTWARE correspondante. Conserver leurs métadonnées, le volume et les empreintes SHA-256. Documenter l'état éventuel de fermeture de la base. Ne jamais lancer une réparation ESE sur l'original ; un outil susceptible de récupérer ou rejouer des journaux doit travailler exclusivement sur une copie de travail. Noter les fichiers manquants et les erreurs.

## 3. Analyse hors ligne
SrumECmd utilise le moteur ESE de Windows. Préparer une VM Windows d'analyse, vérifier la version et les dépendances depuis le mainteneur. La ruche SOFTWARE permet d'améliorer certains rapprochements d'identifiants.

~~~powershell
New-Item -ItemType Directory -Path 'D:\DFIR\out\srum' -Force
Get-FileHash -LiteralPath 'D:\DFIR\work\sru\SRUDB.dat' -Algorithm SHA256
.\SrumECmd.exe -h
.\SrumECmd.exe -f 'D:\DFIR\work\sru\SRUDB.dat' -r 'D:\DFIR\work\SOFTWARE' --csv 'D:\DFIR\out\srum'
~~~

Vérifier l'aide de la version utilisée, les erreurs et les tables effectivement exportées. Consigner l'unité des compteurs et les dates avant d'agréger. Ne pas fusionner plusieurs types de mesures ou interfaces sans comprendre leurs clés. Conserver les lignes non résolues, par exemple un identifiant d'application non mappé. Un recouvrement d'intervalles ou de sources peut entraîner des doubles comptes.

## 4. Laboratoire
Dans une VM isolée avec un second système de laboratoire autorisé, effectuer un transfert bénin de fichier fictif vers un serveur local prévu à cet effet ; noter taille, application, heure UTC et profil. Ne pas utiliser de données personnelles ni de service externe. Acquérir la base avant et après une période suffisante pour laisser la télémétrie s'enregistrer. Collecter aussi le journal du serveur de test et les événements réseau ou de processus disponibles, sans en activer sur une machine réelle investiguée.

Comparer les lignes relatives à l'application, aux intervalles et aux octets relevés. Il est possible qu'aucune donnée exploitable ne soit présente ; examiner la couverture et les limites, sans fabriquer de valeurs. Les octets de télémétrie peuvent différer de la taille utile du fichier à cause des protocoles ou d'autres activités.

## 5. Interprétation et rapport
Un analyste peut relever un volume transmis inhabituel par une application pendant une fenêtre temporelle. Pour soutenir une hypothèse d'exfiltration, il faut rechercher les destinations et le contexte via proxy, journaux de pare-feu, EDR, Sysmon si configuré, puis vérifier les opérations prévues et les autorisations. SRUM ne prouve pas la nature des informations transférées. Comparer au niveau normal du poste et distinguer attribution à une application, à un profil et à une personne.

## 6. Critères de validation
Reproduire l'expérience, expliquer l'écart entre volume utile et mesure, traiter explicitement les données manquantes et corréler les conclusions avec un journal indépendant. Anonymiser tout extrait publié.

## Références
- [SrumECmd — documentation et versions](https://github.com/EricZimmerman/Srum)
- [Velociraptor — Windows.Forensics.SRUM](https://github.com/Velocidex/velociraptor/blob/master/artifacts/definitions/Windows/Forensics/SRUM.yaml)

## Navigation
- [Index du lot 004](../DFIR-Lot-004-index.md)
- [DFIR-004 — Collecte et préservation](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
