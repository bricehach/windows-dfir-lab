---
id: DFIR-027
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, memory-forensics]
---

# DFIR-027 — Acquisition et préservation de la mémoire vive

> Niveau SOC L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Préparer une capture de RAM autorisée, vérifier la compatibilité des outils d'acquisition, documenter son impact et garantir l'intégrité de l'image conservée sans supposer qu'une capture est complète.

## 1. Choix de la méthode
Plusieurs approches existent : acquisition physique en direct avec un outil adapté, mécanisme d'acquisition fourni par un hyperviseur, image de crash préexistante. Les formats et la couverture diffèrent. Volatility est un analyseur et non un outil de capture. WinPmem est un exemple d'outil d'acquisition physique Windows ; son dépôt décrit des versions et des modes de capture différents. Ne pas supposer que sa version historique fonctionne sur Windows 11, avec HVCI ou avec toutes les configurations de sécurité.

| Approche | Avantage | Point de vigilance |
|---|---|---|
| Acquisition en direct | Accès à des données volatiles | Pilote, droits, modification de l'état |
| Hyperviseur | Capture depuis l'infrastructure si supportée | Cohérence, format, mémoire effectivement incluse |
| Crash dump disponible | Source déjà préservée | Type de dump et couverture limités |
| Inventaire logique | Faible volume, contexte utile | Ne remplace pas l'image mémoire |

Ne pas désactiver Defender, HVCI, Secure Boot ou d'autres protections pour faire fonctionner un outil. Si une acquisition échoue, arrêter, consigner le motif et choisir une méthode compatible. Les droits élevés et le chargement d'un pilote ne sont autorisés qu'après décision explicite et seulement dans l'environnement prévu.

## 2. Préparation et acquisition
1. Créer un dossier d'affaire et consigner le mandat, l'opérateur, la VM, l'heure UTC et la taille de RAM.
2. Préparer une destination distincte avec suffisamment d'espace pour la capture et la copie de travail, protégée contre l'accès non autorisé.
3. Vérifier la provenance du logiciel, sa version, sa signature lorsqu'elle est disponible et le SHA-256 publié par l'éditeur si disponible.
4. Consulter l'aide et la documentation de la version exacte avant toute opération ; dans le laboratoire, effectuer un essai sur une VM non sensible.
5. Capturer selon la procédure autorisée de l'outil retenu, en journalisant les heures, les paramètres, les messages d'erreur et l'état de la VM.
6. Fermer correctement la capture selon sa documentation. Noter toute interruption ou page inaccessible.

L'empreinte d'un fichier ne démontre ni sa complétude, ni la fiabilité du système source. Elle permet de vérifier que les octets conservés n'ont pas changé entre deux contrôles.

## 3. Préservation après capture
Exemple sur une station d'analyse : le fichier image.raw représente une capture déjà acquise, le dossier work doit être distinct de la collection originale. Le fichier de destination ne doit pas déjà exister. Aucun outil d'acquisition n'est lancé par ces commandes.

~~~powershell
& {
    $ErrorActionPreference = 'Stop'
    $Source = 'E:\DFIR\original\image.raw'
    $Copy = 'D:\DFIR\work\image.raw'
    $OriginalHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
    [IO.File]::Copy($Source, $Copy, $false)
    $WorkHash = (Get-FileHash -LiteralPath $Copy -Algorithm SHA256).Hash
    if ($OriginalHash -ne $WorkHash) { throw 'Copie non conforme.' }
    Get-Item -LiteralPath $Source, $Copy | Select-Object Name, Length
    $OriginalHash
}
~~~

Conserver le manifeste séparément dans l'affaire, avec identifiants, dates, version d'outil, format, taille, chemin et empreinte. Préserver les données originales en lecture seule avec accès limité. Si une copie échoue, identifier le fichier partiel comme tel et ne pas l'utiliser comme preuve valide.

## 4. Laboratoire
Préparer une VM isolée, un programme bénin et une cible de stockage approuvée. Choisir la méthode supportée par la configuration et réaliser une capture après accord. Comparer les journaux d'acquisition, la taille et la détection du format par Volatility. Vérifier deux empreintes et documenter toutes les erreurs. Si aucun outil compatible n'est disponible, travailler sur une image de formation obtenue légalement, en indiquant que la phase d'acquisition n'a pas été réalisée.

## 5. Critères d'acceptation
Produire le relevé de capture, le manifeste d'intégrité et une décision motivée sur la couverture. Expliquer pourquoi la taille de l'image n'est pas forcément égale à la RAM annoncée. Aucune image RAM réelle ne doit être placée dans GitHub ou Obsidian.

## Références
- [WinPmem — documentation officielle du projet](https://github.com/Velocidex/WinPmem)
- [Volatility 3 — tutoriel Windows et acquisition](https://github.com/volatilityfoundation/volatility3/blob/develop/doc/source/getting-started-windows-tutorial.rst)
- [NIST SP 800-86](https://nvlpubs.nist.gov/nistpubs/legacy/sp/nistspecialpublication800-86.pdf)

## Navigation
- [Index du lot 006](../DFIR-Lot-006-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 005 — Activité utilisateur](../DFIR-Lot-005-index.md)
