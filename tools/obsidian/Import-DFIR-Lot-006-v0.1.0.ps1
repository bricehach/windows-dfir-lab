<#
.SYNOPSIS
Importe les six notes DFIR du lot 006 dans le coffre Brain.
.DESCRIPTION
Controle SHA-256 de l'archive et de chaque note, liste autorisee,
prevalidation des conflits, import sans ecrasement et retour arriere
des fichiers crees si une erreur survient. Compatible Windows PowerShell 5.1.
CheckOnly effectue la validation sans modifier le coffre.
#>
[CmdletBinding()]
param(
    [string]$ArchivePath = (Join-Path $env:USERPROFILE 'Downloads\DFIR-Lot-006-v0.1.0.zip'),
    [string]$VaultPath = 'D:\1000 - Brain\Brain',
    [switch]$CheckOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ExpectedZipHash = '4dfd36ec346914536a72d466bffce02dd4ad7d7f79b3b0090038048ccf8580b6'
$Manifest = @{
    'windows-artifacts/DFIR-026-fondamentaux-memoire.md' = '2847d7307cb98fc89d9af90d5d5c1c08ca4dbb5a8c9619a8ea755dba8a747d0e'
    'windows-artifacts/DFIR-027-acquisition-memoire.md' = 'cb9fa0290ff6cf2a4f8b3ca0a8ce611e52ae5b517b1769249e700d01d24bdbed'
    'windows-artifacts/DFIR-028-volatility3.md' = 'd5c925859eb298903200833e71267e48d22f02eef2299f3c09b9800f8931a02f'
    'windows-artifacts/DFIR-029-processus-memoire.md' = '2aefe9ffd1112bb9afdc16d866bcdf361b704d87930053d229abaa764c0a134b'
    'windows-artifacts/DFIR-030-reseau-memoire.md' = '1fa6fd356a0081abcd96d09e8b12093e9c67dc7827846b996b676a9787af403a'
    'DFIR-Lot-006-index.md' = '6d140edba3599e37c6e8c68b16b269366a9e86373c5af8488cee04a23337dad3'
}
function Assert-SafeDirectory([string]$Path) {
    $Item = Get-Item -LiteralPath $Path -Force
    if (-not $Item.PSIsContainer) { throw "Dossier attendu : $Path" }
    while ($null -ne $Item) {
        if ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Point de reanalyse refuse : $($Item.FullName)"
        }
        $Item = $Item.Parent
    }
}
function Get-Sha([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}
$Destination = Join-Path $VaultPath '01 - Cybersécurité\DFIR'
if (-not (Test-Path -LiteralPath $ArchivePath -PathType Leaf)) {
    throw "Archive introuvable : $ArchivePath. Utiliser -ArchivePath avec son chemin exact."
}
if (-not (Test-Path -LiteralPath (Join-Path $VaultPath '.obsidian') -PathType Container)) {
    throw "Coffre Obsidian introuvable : $VaultPath"
}
Assert-SafeDirectory $Destination
Assert-SafeDirectory (Join-Path $Destination 'windows-artifacts')
$Stage = Join-Path ([IO.Path]::GetTempPath()) ('DFIR006-' + [guid]::NewGuid().ToString('N'))
$Created = New-Object 'System.Collections.Generic.List[string]'
$Pending = New-Object 'System.Collections.Generic.List[object]'
$Already = 0
try {
    New-Item -ItemType Directory -Path $Stage | Out-Null
    $StageZip = Join-Path $Stage 'archive.zip'
    [IO.File]::Copy((Get-Item -LiteralPath $ArchivePath).FullName, $StageZip, $false)
    if ((Get-Sha $StageZip) -ne $ExpectedZipHash) {
        throw 'SHA-256 archive incorrect : import annule.'
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Zip = [IO.Compression.ZipFile]::OpenRead($StageZip)
    try {
        $Seen = @{}
        if ($Zip.Entries.Count -ne $Manifest.Count) {
            throw 'Nombre d entrees ZIP inattendu.'
        }
        foreach ($Entry in $Zip.Entries) {
            $Name = $Entry.FullName
            if (-not $Manifest.ContainsKey($Name) -or $Seen.ContainsKey($Name)) {
                throw "Entree ZIP interdite ou dupliquee : $Name"
            }
            $Seen[$Name] = $true
            $Relative = $Name.Replace('/', [IO.Path]::DirectorySeparatorChar)
            $Target = Join-Path $Destination $Relative
            Assert-SafeDirectory (Split-Path -Parent $Target)
            $StagedFile = Join-Path $Stage ([guid]::NewGuid().ToString('N') + '.md')
            [IO.Compression.ZipFileExtensions]::ExtractToFile($Entry, $StagedFile, $false)
            if ((Get-Sha $StagedFile) -ne $Manifest[$Name]) {
                throw "SHA-256 note incorrect : $Name"
            }
            if (Test-Path -LiteralPath $Target) {
                $Existing = Get-Item -LiteralPath $Target -Force
                if ($Existing.PSIsContainer -or ($Existing.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                    throw "Destination non reguliere : $Target"
                }
                if ((Get-Sha $Target) -ne $Manifest[$Name]) {
                    throw "Conflit : fichier existant different. Aucun ecrasement : $Target"
                }
                $Already++
            }
            else {
                $Pending.Add([pscustomobject]@{ Source = $StagedFile; Target = $Target; Hash = $Manifest[$Name] })
            }
        }
    }
    finally {
        $Zip.Dispose()
    }
    if ($CheckOnly) {
        Write-Host "CONTROLE REUSSI : $($Pending.Count) a importer ; $Already deja identiques." -ForegroundColor Green
        return
    }
    foreach ($Note in $Pending) {
        Assert-SafeDirectory (Split-Path -Parent $Note.Target)
        # CreateNew : impossible d'ecraser un fichier existant, meme s'il apparait apres le controle.
        $InputStream = [IO.File]::OpenRead($Note.Source)
        try {
            $OutputStream = [IO.File]::Open($Note.Target, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            try {
                $Created.Add($Note.Target)
                $InputStream.CopyTo($OutputStream)
            }
            finally {
                $OutputStream.Dispose()
            }
        }
        finally {
            $InputStream.Dispose()
        }
        if ((Get-Sha $Note.Target) -ne $Note.Hash) {
            throw "Verification apres copie echouee : $($Note.Target)"
        }
    }
    Write-Host "LOT 006 IMPORTE : $($Created.Count) fichiers ; $Already deja identiques." -ForegroundColor Green
    Write-Host "Destination : $Destination"
}
catch {
    foreach ($Path in $Created) {
        try {
            # Seuls les fichiers crees par cette execution sont concernes.
            Remove-Item -LiteralPath $Path -ErrorAction Stop
        }
        catch {
            Write-Warning "Retour arriere incomplet : $Path"
        }
    }
    throw
}
finally {
    if (Test-Path -LiteralPath $Stage) {
        Remove-Item -LiteralPath $Stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}
