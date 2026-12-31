---
id: DFIR-022
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-022 — Navigateurs — historique, téléchargements et contexte

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Examiner un profil de navigateur autorisé, reconstruire une chronologie des visites et téléchargements, et distinguer navigation observée, intention et exécution. Le laboratoire ne collecte ni mots de passe, ni cookies d'authentification, ni jetons ou données de remplissage automatique.

## 1. Cartographie
Les navigateurs Chromium (Chrome, Edge) stockent plusieurs artefacts dans des profils distincts. Les emplacements typiques sous Windows sont %LOCALAPPDATA%\Google\Chrome\User Data et %LOCALAPPDATA%\Microsoft\Edge\User Data. Ne pas limiter la recherche à Default : les profils Profile 1, Profile 2 ou chemins personnalisés peuvent exister. Firefox utilise notamment des profils référencés sous %APPDATA%\Mozilla\Firefox\Profiles, dont la base places.sqlite a un schéma différent.

| Artefact | Question | Limite |
|---|---|---|
| Chromium History, tables urls et visits | Quelles URL sont associées à des visites ? | Redirections, préchargements et synchronisation possibles |
| History, tables de téléchargements | Quels transferts sont référencés ? | Un téléchargement ne prouve pas ouverture ou exécution |
| Firefox places.sqlite | Historique et références selon schéma | Ne pas appliquer les requêtes Chromium |
| Cache et journaux réseau autorisés | Contexte complémentaire | Rétention et exhaustivité variables |
| Zone.Identifier sur fichier acquis | Indices de provenance si présent | Champ absent ou modifié possible |

## 2. Collecte
Privilégier une acquisition cohérente. Préserver la base History et ses fichiers auxiliaires éventuels (-wal, -shm, journal), leurs métadonnées et leur provenance. Une copie isolée de la DB pendant l'activité peut omettre des transactions. Ne pas fermer le navigateur d'une machine investiguée juste pour obtenir une copie sans autorisation : cela change l'état. Créer une copie de travail sur un système d'analyse hors réseau. L'ouverture de la copie peut nécessiter des fichiers auxiliaires et créer de nouveaux fichiers, même si les requêtes sont en lecture seule. Hacher l'acquisition originale avant traitement.

## 3. Analyse SQL en lecture seule
Sur la copie Chromium, avec le client SQLite officiel installé et la version relevée :

~~~powershell
sqlite3.exe -readonly 'D:\DFIR\work\Browser\History' '.tables'
sqlite3.exe -readonly 'D:\DFIR\work\Browser\History' '.schema visits'
sqlite3.exe -readonly 'D:\DFIR\work\Browser\History' '.schema downloads'
~~~

Après vérification des colonnes et du schéma, exemple de requête limitée, à exécuter dans le client ouvert en lecture seule :

~~~sql
SELECT v.id AS visit_id, u.url, u.title,
       v.visit_time AS raw_time,
       CASE WHEN v.visit_time > 0 THEN
         datetime(v.visit_time / 1000000.0 - 11644473600,
                  'unixepoch') END AS visit_utc
FROM visits AS v
JOIN urls AS u ON u.id = v.url
ORDER BY v.visit_time DESC
LIMIT 100;
~~~

L'exemple convertit les microsecondes Chromium depuis 1601 en secondes Unix ; la fonction datetime arrondit l'affichage à la seconde. Conserver la valeur brute et vérifier une date connue. Examiner les tables downloads et downloads_url_chains uniquement si présentes ; distinguer chaîne de redirection, chemin cible, état et temps. Ne jamais visiter les URL extraites ni réexécuter un téléchargement. Les URL peuvent contenir des identifiants ou paramètres privés ; retirer ces éléments des rapports partagés.

## 4. Laboratoire
Dans une VM isolée, servir deux pages fictives depuis un serveur local de formation, ouvrir l'une puis suivre un lien vers la seconde. Télécharger un fichier texte inoffensif et en noter le SHA-256. Acquérir les bases via la méthode retenue. Comparer à l'heure UTC et au journal du serveur. Documenter les redirections, les références au fichier et les traces MFT/USN du dossier de téléchargement. Pour Firefox, relever le schéma avec .tables et .schema avant de définir une requête dédiée.

## 5. Analyse et limites
Une visite enregistrée ne démontre ni lecture du contenu ni action volontaire. Un fichier référencé comme téléchargé peut être incomplet, supprimé ou jamais ouvert. Pour étayer une exécution, chercher la création de processus et les artefacts correspondants. Ne pas interpréter le mode privé comme une garantie d'absence totale de traces ni prétendre retrouver des visites supprimées sans acquisition pertinente. Respecter le périmètre et limiter la consultation des contenus privés.

## 6. Critères d'acceptation
Produire cinq lignes chronologiques avec source, profil, temps brut, UTC, type d'événement et degré de confiance ; comparer au scénario et expliquer au moins une ambiguïté. Aucune valeur réelle sensible dans le dépôt.

## Références
- [Chromium — code de la base des visites](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/components/history/core/browser/visit_database.cc)
- [SQLite — Write-Ahead Logging](https://www.sqlite.org/wal.html)

## Navigation
- [Index du lot 005](../DFIR-Lot-005-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 004 — NTFS et traces d'activité](../DFIR-Lot-004-index.md)
