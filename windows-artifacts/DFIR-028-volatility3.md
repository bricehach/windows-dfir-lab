---
id: DFIR-028
version: "0.1.0"
date: 2026-12-31
status: brouillon
tags: [dfir, windows, memory-forensics]
---

# DFIR-028 — Volatility 3 — environnement et premières analyses

> Niveau SOC L2 / DFIR. Exemples documentaires relus, non exécutés en VM. Périmètre autorisé uniquement. Sources consultées le 31/12/2026.

## Objectifs
Installer Volatility 3 dans un environnement d'analyse isolé, identifier une image Windows, gérer la disponibilité des symboles et produire des sorties reproductibles sans modifier les données originales.

## 1. Architecture
Volatility 3 analyse les structures présentes dans une image mémoire à l'aide de couches de données, de tables de symboles et de plugins. Les couches permettent d'interpréter les adresses et formats ; les symboles décrivent les structures et leurs champs pour la version pertinente. Les plugins demandent ces ressources pour reconstruire les objets. Un résultat vide ou une erreur de symboles ne doit pas être interprété comme une absence de trace. Volatility 2 et Volatility 3 ne possèdent pas une interface de commande identique ; éviter les anciennes procédures fondées uniquement sur un profil Windows choisi manuellement.

## 2. Installation en station d'analyse
Préparer un environnement Python séparé dans une VM d'analyse. L'exemple utilise Windows PowerShell et une version Python compatible avec la version de Volatility choisie. Installer depuis un canal officiel avec accès réseau autorisé, avant de traiter une preuve privée, puis isoler l'environnement.

~~~powershell
python --version
python -m venv D:\DFIR\venvs\vol3
$Python = 'D:\DFIR\venvs\vol3\Scripts\python.exe'
& $Python -m pip install volatility3
& $Python -m pip show volatility3
& $Python -m pip freeze
$Vol = 'D:\DFIR\venvs\vol3\Scripts\vol.exe'
& $Vol --help
~~~

Cette installation ne fixe pas une version : noter la version réellement résolue, conserver un fichier de dépendances pour réplication et vérifier les exigences du projet avant utilisation. Ne pas télécharger ou exécuter des plugins inconnus. Préparer les symboles via les sources documentées et une politique de sortie réseau approuvée. La documentation du CLI prévoit une option --offline ; son utilisation peut échouer si les symboles requis ne sont pas disponibles localement. Un environnement hors réseau reste recommandé avec les images sensibles.

## 3. Première analyse
L'image a déjà été collectée et copiée conformément à DFIR-027. Vérifier les noms de plugins affichés par l'aide générale ; les noms et options peuvent évoluer. Les exemples ci-dessous utilisent les alias usuels.

~~~powershell
$Image = 'D:\DFIR\work\image.raw'
$Out = 'D:\DFIR\out\vol3'
New-Item -ItemType Directory -Path $Out -Force
Get-FileHash -LiteralPath $Image -Algorithm SHA256

& $Vol --offline -f $Image windows.info
& $Vol --offline -f $Image windows.pslist
& $Vol --offline -f $Image windows.pstree
~~~

Observer l'architecture identifiée, la version de noyau si décodée et les erreurs de dépendance. Préserver la sortie et le code retour. Pour produire une sortie CSV lorsque le renderer est disponible :

~~~powershell
& $Vol --offline -q -r csv -f $Image windows.pslist 2> "$Out\pslist-errors.txt" |
    Set-Content -LiteralPath "$Out\pslist.csv" -Encoding UTF8
$LASTEXITCODE
~~~

Ne pas écraser un export d'une précédente analyse : utiliser un dossier de sortie distinct par exécution. Le code retour, les avertissements et le contenu du CSV doivent être examinés ensemble. Un code zéro n'est pas une certification de validité forensique. Conserver l'empreinte de l'image et des sorties.

## 4. Diagnostic des erreurs
| Symptôme | Vérification |
|---|---|
| Plugin introuvable | Nom exact dans l'aide, version du paquet |
| Exigences de symboles non satisfaites | Architecture, build, symboles locaux |
| Couche non reconnue | Format et couverture de la capture |
| Analyse lente | Taille de l'image, ressources de la VM, plugin |
| Champs non disponibles | Version, validité de l'objet, pages manquantes |

Ne pas substituer des symboles arbitraires pour forcer un résultat. Consigner la cause non résolue et limiter les conclusions.

## 5. Laboratoire et validation
Sur image d'une VM de test, comparer windows.info aux caractéristiques notées avant acquisition, puis l'inventaire des processus à la capture logique. Rendre un manifeste, le fichier des dépendances Python, les commandes, les sorties et les erreurs. Répéter une requête sur la même image avec la même version et comparer le résultat. Les artefacts sensibles restent hors dépôt ; seules les sorties fictives anonymisées sont publiables.

## Références
- [Volatility 3 — manuel CLI](https://volatility3.readthedocs.io/en/latest/vol-cli.html)
- [Volatility 3 — concepts](https://volatility3.readthedocs.io/en/latest/basics.html)
- [Volatility 3 — projet officiel](https://github.com/volatilityfoundation/volatility3)

## Navigation
- [Index du lot 006](../DFIR-Lot-006-index.md)
- [DFIR-005 — Timeline](../timelines/DFIR-005-construction-timeline.md)
- [Lot 005 — Activité utilisateur](../DFIR-Lot-005-index.md)
