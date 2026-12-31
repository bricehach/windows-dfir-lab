<#
.SYNOPSIS
Importe les six notes DFIR du lot 005 dans le coffre Brain.
.DESCRIPTION
Controle SHA-256 de l'archive et de chaque note, liste autorisee,
prevalidation des conflits, import sans ecrasement et retour arriere
des fichiers crees si une erreur survient. Compatible Windows PowerShell 5.1.
CheckOnly effectue la validation sans modifier le coffre.
#>
[CmdletBinding()]
param(
    [string]$ArchivePath = (Join-Path $env:USERPROFILE 'Downloads\DFIR-Lot-005-v0.1.0.zip'),
    [string]$VaultPath = 'D:\1000 - Brain\Brain',
    [switch]$CheckOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ExpectedZipHash = 'd733d02a90e758232801650c791a6d89d773f78ca1f8d9f471df68f806ff3ec7'
$Manifest = @{
    'windows-artifacts/DFIR-021-corbeille-windows.md' = '878844cea6211ee9e2fc239ee5230747a1b6968661ebda665e3e48c7bbb45f0d'
    'windows-artifacts/DFIR-022-navigateurs-web.md' = '5cc411828a0998a76942a37db4f9968593c18e91678f21566347b703d1294614'
    'windows-artifacts/DFIR-023-bam-dam-userassist.md' = 'eebdfefca5b10ed239e5012c513d6fd567ca8611a3336fda370008c78c2513c4'
    'windows-artifacts/DFIR-024-usb-supports-amovibles.md' = '12d61e8114e5b2371c471fc40ea4bd5721c643f437d2392999d1178d70d4600d'
    'windows-artifacts/DFIR-025-taches-planifiees-services.md' = 'a9951c30f069640e1d1f76cbf71e6a6d1c2dfea3efe9f18fa3a435f33d30b58b'
    'DFIR-Lot-005-index.md' = 'b5fbffe11029bbc3ea84c829d6bb16755e3023cc95d78460a65d8effceca3e19'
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
$Stage = Join-Path ([IO.Path]::GetTempPath()) ('DFIR005-' + [guid]::NewGuid().ToString('N'))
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
    Write-Host "LOT 005 IMPORTE : $($Created.Count) fichiers ; $Already deja identiques." -ForegroundColor Green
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
