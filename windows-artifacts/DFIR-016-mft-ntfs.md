---
id: DFIR-016
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, forensic]
---

# DFIR-016 — $MFT — métadonnées et reconstruction de fichiers

> Niveau SOC L1–L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Utilisation exclusivement dans un périmètre autorisé. Sources consultées le 31/12/2026.

## Objectifs
- Identifier les attributs NTFS utiles à une investigation et distinguer existence, modification et exécution.
- Relier un enregistrement MFT à son parent, à son volume et à la bonne génération de l'objet.
- Construire une chronologie vérifiable, même lorsqu'un fichier a disparu.

## 1. Architecture et intérêt
La Master File Table est un fichier de métadonnées propre à chaque volume NTFS. Un objet peut nécessiter plusieurs enregistrements. Les entrées libérées lors d'une suppression peuvent être réutilisées : la MFT n'est donc ni un inventaire historique complet ni une sauvegarde. Un fichier de données peut posséder des attributs résidents (stockés dans l'enregistrement) et non résidents (références vers des clusters). Les flux nommés peuvent être décrits par plusieurs attributs $DATA.

| Élément | Information | Prudence |
|---|---|---|
| Référence d'enregistrement et séquence | Identité NTFS à un instant donné | Un numéro seul peut être réutilisé |
| $STANDARD_INFORMATION | Temps et attributs généraux | Valeurs susceptibles d'évoluer |
| $FILE_NAME | Nom, parent et temps associés | Plusieurs noms possibles, temps parfois anciens |
| $DATA | Taille, flux et données/références | Pas nécessairement récupérable |
| Indicateur d'allocation | Enregistrement occupé/libre | Libre ne signifie pas contenu intact |

Les quatre temps couramment examinés sont création, modification du contenu, modification des métadonnées et dernier accès. Les temps SI et FN peuvent diverger pour des raisons légitimes (copie, déplacement, comportement logiciel). L'accès peut être différé ou désactivé selon la configuration. Une divergence seule ne caractérise pas une falsification.

## 2. Collecte et préservation
Privilégier une image disque ou un instantané acquis avec un outil adapté et placé en lecture seule. Extraire $MFT à partir de cette image, noter le volume, son identifiant, la date d'acquisition UTC, la méthode et la version de l'outil. Un simple Copy-Item sur un volume actif ne constitue pas une méthode fiable d'acquisition de ce fichier système verrouillé. Conserver l'original et une copie de travail ; vérifier leur SHA-256.

## 3. Analyse hors ligne
Installer MFTECmd depuis son dépôt officiel dans une VM d'analyse. Les chemins ci-dessous supposent une extraction préexistante et un dossier de sortie distinct.

~~~powershell
Get-FileHash -LiteralPath 'D:\DFIR\work\$MFT' -Algorithm SHA256
New-Item -ItemType Directory -Path 'D:\DFIR\out\mft' -Force
.\MFTECmd.exe -h
.\MFTECmd.exe -f 'D:\DFIR\work\$MFT' --csv 'D:\DFIR\out\mft'
~~~

Contrôler le journal du parseur, les erreurs, le nombre de lignes et les noms réels des colonnes avant tout filtrage. Ne pas traiter les valeurs vides comme des zéros. Conserver le fichier source et l'export non modifié. Dans un tableur de travail, isoler les noms correspondant au dossier de laboratoire et garder la référence parent et la séquence. Les chemins reconstruits peuvent être incomplets si les parents ont disparu ou été réutilisés.

## 4. Laboratoire reproductible
Sur une VM jetable NTFS, créer un dossier et un fichier texte contenant uniquement une chaîne fictive. Noter en UTC l'heure de chaque action : création, modification, renommage, suppression d'une copie. Acquérir selon la procédure autorisée avant et après, puis comparer les exports. Ne jamais effectuer ces opérations sur un poste à investiguer.

Livrables : journal d'actions, empreintes des acquisitions, extrait CSV anonymisé et cinq lignes de timeline. Vérifier si l'objet renommé conserve son identité, et documenter les cas où le parseur ne reconstruit pas le chemin.

## 5. Raisonnement d'investigation
Exemple fictif : un fichier rapport.txt est visible dans une entrée libérée, avec un nom compatible avec le scénario. La conclusion admissible est qu'un enregistrement analysé contient ce nom et cet état au moment de la collecte. Pour attribuer une suppression, corréler le journal USN et les événements de processus ou l'audit des objets s'ils étaient activés. Pour attribuer une ouverture, ajouter LNK et Jump Lists. Pour une exécution, chercher la télémétrie de création de processus. L'absence de trace n'exclut aucune hypothèse sans connaître la couverture.

## 6. Critères de validation
- Reproduire les actions sur une VM et comparer les références complètes.
- Expliquer deux causes bénignes de divergence SI/FN.
- Citer les sources brutes et les limites dans le rapport, sans prétendre avoir récupéré le contenu d'un fichier supprimé.

## Références
- [Microsoft — Master File Table (NTFS v3)](https://learn.microsoft.com/en-us/windows/win32/devnotes/master-file-table)
- [Microsoft — Master File Table (Local File Systems)](https://learn.microsoft.com/en-us/windows/win32/fileio/master-file-table)
- [MFTECmd — documentation et versions](https://github.com/EricZimmerman/MFTECmd)

## Navigation
- [Index du lot 004](../DFIR-Lot-004-index.md)
- [DFIR-004 — Collecte et préservation](../investigation-methodology/DFIR-004-collecte-preservation-evtx.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
