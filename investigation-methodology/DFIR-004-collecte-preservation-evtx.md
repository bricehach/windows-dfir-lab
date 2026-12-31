---
title: "Collecte et préservation de fichiers EVTX"
id: DFIR-004
version: 0.1.0
date: 2026-12-31
status: "Brouillon — exemples relus, non exécutés"
tags: [dfir, windows, laboratoire]
---

# DFIR-004 — Collecte et préservation de fichiers EVTX

> Documentation originale en cours de validation. Niveau intermédiaire. Les commandes sont destinées à une VM dont l'utilisation est autorisée. Les résultats décrits sont attendus, non mesurés. Sources consultées le 31/12/2026.

## Objectifs
Créer un export logique d'un journal Windows, contrôler son intégrité par SHA-256, travailler sur une copie et consigner la collecte.

## 1. Périmètre et risques
Un fichier EVTX exporté par wevtutil représente un instantané logique des événements présents lors de l'export. Ce n'est pas une image bit à bit du disque ni une capture de tous les événements ayant existé. Les journaux peuvent continuer à évoluer. L'export lit les journaux et écrit un fichier; il n'efface ni ne redimensionne les journaux. Lancer uniquement sur une VM autorisée. En cas réel, destination protégée, accès restreint et procédure de conservation validée sont indispensables.

## 2. Préparer un dossier unique
~~~powershell
$root = Join-Path $env:LOCALAPPDATA 'DFIR-Lab'
$case = Join-Path $root ('CASE-' + [guid]::NewGuid().ToString('N'))
$original = Join-Path $case 'evidence'
$working = Join-Path $case 'work'
New-Item -ItemType Directory -Path $original,$working -ErrorAction Stop |
    Out-Null
~~~

Ce dossier se trouve sous le profil de l'utilisateur; en situation professionnelle, ne pas supposer que ce chemin suffit pour la confidentialité. Vérifier les ACL et le stockage chiffré selon la procédure autorisée.

## 3. Exporter le journal System
~~~powershell
$source = 'System'
$file = Join-Path $original 'System.evtx'
$begin = [DateTimeOffset]::UtcNow
& wevtutil.exe epl $source $file /ow:false
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $file)) {
    throw 'Export incomplet ou refuse. Ne pas poursuivre.'
}
$end = [DateTimeOffset]::UtcNow
$hash = Get-FileHash -LiteralPath $file -Algorithm SHA256
[pscustomobject]@{
    Source = $source
    Host = $env:COMPUTERNAME
    BeginUTC = $begin.ToString('o')
    EndUTC = $end.ToString('o')
    File = 'System.evtx'
    SHA256 = $hash.Hash
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $case 'manifest.json') -Encoding UTF8
~~~

Résultat attendu : System.evtx et manifest.json. Les horodatages indiquent la durée de l'export, pas celle des événements collectés. Le manifeste ne contient pas de clé secrète mais identifie le poste : conserver localement. Un export en échec ne doit pas être utilisé comme preuve complète. Pour Security, les privilèges requis peuvent différer.

## 4. Créer et vérifier une copie de travail
~~~powershell
$copy = Join-Path $working 'System.evtx'
Copy-Item -LiteralPath $file -Destination $copy -ErrorAction Stop
$copyHash = Get-FileHash -LiteralPath $copy -Algorithm SHA256
if ($hash.Hash -cne $copyHash.Hash) { throw 'Copie non conforme' }
Get-WinEvent -Path $copy -MaxEvents 5 |
    Select-Object TimeCreated,Id,ProviderName,RecordId
~~~

Le contrôle SHA-256 montre que la copie et le fichier exporté correspondent au moment de la vérification; il ne prouve ni l'origine ni la complétude du journal d'origine. Une empreinte considérée isolément n'assure pas une chaîne de conservation : protéger le manifeste et documenter les transferts.

## 5. Registre des preuves
| Champ | Exemple synthétique |
|---|---|
| ID | E-001 |
| Source | LAB-W11 / System |
| Méthode | wevtutil epl |
| Collecteur et autorisation | Opérateur de laboratoire autorisé |
| Fenêtre de collecte | À renseigner en UTC |
| Empreinte SHA-256 | À calculer, ne jamais inventer |
| Stockage et transferts | Local protégé; noter tout accès/transfert |
| Limites | Export logique, rétention potentiellement partielle |

## 6. Exercice
Après export, comparer les SHA-256 de la copie et de l'original. Pourquoi renommer un fichier ne change-t-il pas son hachage de contenu ? Pourquoi deux exports successifs peuvent-ils différer ?
**Corrigé :** le calcul porte sur les octets du fichier, pas sur son nom. Des événements supplémentaires ou différences de représentation peuvent apparaître entre deux exports. L'égalité de deux empreintes correspond à l'intégrité de la copie, pas à une attestation d'authenticité de la source.

## 7. Nettoyage et données
Ne pas supprimer les preuves d'un cas réel. Pour ce laboratoire uniquement, après validation et autorisation, supprimer manuellement le dossier de cas si sa conservation n'est pas nécessaire. N'envoyer aucun export non expurgé sur un dépôt public.

## Sources
- [Microsoft — wevtutil](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/wevtutil)
- [Microsoft — Get-FileHash (Windows PowerShell 5.1)](https://learn.microsoft.com/en-us/powershell/module/Microsoft.PowerShell.Utility/Get-FileHash?view=powershell-5.1)
- [NIST SP 800-86](https://doi.org/10.6028/NIST.SP.800-86)

Suite : [timeline](../timelines/DFIR-005-construction-timeline.md).

## Historique
- v0.1.0 (2026-12-31) : rédaction initiale, revue documentaire; validation Windows en attente.
