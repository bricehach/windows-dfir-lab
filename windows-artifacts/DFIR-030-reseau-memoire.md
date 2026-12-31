---
id: DFIR-030
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, memory-forensics]
---

# DFIR-030 — Investigation des connexions réseau en mémoire

> Niveau SOC L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Identifier les objets réseau décodables dans une image Windows, relier les observations à un contexte de processus et distinguer activité probable, connexion établie et contenu effectivement transmis.

## 1. Sources et sémantique
Le système conserve des structures associées aux points d'extrémité réseau et connexions. Un analyseur mémoire peut en retrouver certaines, y compris des structures résiduelles. Volatility 3 propose notamment windows.netscan pour rechercher des objets réseau dans une image Windows compatible. La couverture dépend de la build, des symboles, du format de l'image et de l'état des pages. La liste n'est ni un historique exhaustif, ni une capture de paquets.

| Champ possible | Lecture | Limite |
|---|---|---|
| Adresse/port local | Point d'extrémité local | Adresse générique possible pour écoute |
| Adresse/port distant | Pair référencé | Absent pour certains objets ; contexte nécessaire |
| Protocole | TCP ou UDP selon objet | Ne révèle pas le protocole applicatif à lui seul |
| État TCP | État rapporté par structure | Valeur potentiellement ancienne |
| PID / propriétaire | Piste de corrélation | PID réutilisable ou objet non résolu |
| Temps de création | Piste chronologique si présent | Pas la durée ni la quantité transférée |

Une écoute locale ne prouve pas qu'un client s'y est connecté. Un état TCP établi ne démontre pas à lui seul une transmission de données. Le protocole UDP n'offre pas les mêmes états de connexion que TCP. Un port bien connu ne suffit pas à identifier le service réel.

## 2. Analyse sur copie
Utiliser l'image vérifiée et le même environnement que DFIR-028. Vérifier les plugins et les exigences dans l'aide de la version installée.

~~~powershell
$Vol = 'D:\DFIR\venvs\vol3\Scripts\vol.exe'
$Image = 'D:\DFIR\work\image.raw'
& $Vol --offline -f $Image windows.netscan
& $Vol --offline -f $Image windows.pslist
~~~

Conserver les exports bruts, les erreurs, les versions et la fenêtre d'acquisition. Ne pas essayer de joindre une adresse distante extraite, ni effectuer une résolution DNS active depuis une station d'analyse isolée. Les adresses peuvent être sensibles. Utiliser uniquement des sources historiques approuvées pour leur contextualisation.

## 3. Corrélation
Construire une table avec protocole, adresses et ports, état, PID, temps éventuel, type d'objet et source. Rapprocher le PID avec une instance de processus compatible chronologiquement, sans supposer que le nom de processus du parseur est toujours disponible. Examiner les journaux pare-feu, proxy, DNS, télémétrie EDR ou Sysmon 3 si la configuration et la rétention le permettent. Comparer aussi les mesures agrégées SRUM (DFIR-020) lorsque disponibles.

Une activité sortante inhabituelle peut être expliquée par une mise à jour, une application métier ou un service de synchronisation. Établir la plausibilité du comportement attendu. Une hypothèse d'exfiltration nécessite des preuves supplémentaires sur la destination, le volume et la nature du contenu. L'analyse mémoire seule ne permet pas de confirmer la quantité ni le contenu envoyé.

## 4. Laboratoire réseau
Dans une VM isolée, ouvrir une page fictive sur un serveur HTTP de formation autorisé situé dans le réseau de laboratoire. Noter les heures UTC, le port du serveur et l'application. Sur la VM, recueillir une observation logique courante :

~~~powershell
Get-Date -Format o
Get-NetTCPConnection |
    Select-Object LocalAddress, LocalPort, RemoteAddress,
                  RemotePort, State, OwningProcess
~~~

Capturer l'image selon la méthode autorisée et comparer les observations à windows.netscan et au journal serveur. Une connexion courte peut avoir disparu ou ne laisser aucun objet récupérable ; noter cette limite. Ne pas utiliser d'adresses ou de services Internet réels. Aucun élément de capture réseau contenant des données personnelles ne doit être publié.

## 5. Critères d'acceptation
Produire la matrice réseau-processus, comparer au scénario et expliquer au moins trois différences entre état mémoire et journal réseau. Documenter les correspondances incertaines, les champs indisponibles et les hypothèses alternatives. Exprimer l'absence d'observation comme une limite de la capture, pas une absence certaine de communication.

## Références
- [Volatility — documentation netscan](https://volatility3.readthedocs.io/en/revert-1566-develop/volatility3.plugins.windows.netscan.html)
- [Microsoft — Get-NetTCPConnection](https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-nettcpconnection)
- [NIST SP 800-86](https://nvlpubs.nist.gov/nistpubs/legacy/sp/nistspecialpublication800-86.pdf)

## Navigation
- [Index du lot 006](../DFIR-Lot-006-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 005 — Activité utilisateur](../DFIR-Lot-005-index.md)
