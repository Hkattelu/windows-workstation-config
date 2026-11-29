[CmdletBinding()]
param(
    [string]$YasbcPath,
    [switch]$RestartRunning
)

$ErrorActionPreference = 'Stop'
if (-not $YasbcPath) { return $false }
$installDirectory = Split-Path -Parent $YasbcPath
$app = Join-Path $installDirectory 'yasb.exe'
$library = Join-Path $installDirectory 'lib\library.zip'
if (-not (Test-Path -LiteralPath $app -PathType Leaf) -or
    (Get-Item -LiteralPath $app).VersionInfo.FileVersion -ne '2.0.7.0' -or
    -not (Test-Path -LiteralPath $library -PathType Leaf)) {
    Write-Warning 'The custom Codex widget requires YASB 2.0.7. The setup will use the built-in widget.'
    return $false
}

$source = Join-Path $PSScriptRoot 'workstation_codex.py'
$entryName = 'core/widgets/yasb/workstation_codex.py'
$staged = "$library.$([Guid]::NewGuid().ToString('N')).tmp"
$restart = $false
try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($library)
    try {
        if (-not $archive.GetEntry('core/widgets/yasb/codex_usage.pyc')) {
            throw 'The built-in Codex widget was not found in library.zip.'
        }
        $installed = $archive.GetEntry($entryName)
        if ($installed) {
            $reader = [IO.StreamReader]::new($installed.Open())
            try {
                if ($reader.ReadToEnd() -ceq [IO.File]::ReadAllText($source)) { return $true }
            } finally { $reader.Dispose() }
        }
    } finally { $archive.Dispose() }

    [IO.File]::Copy($library, $staged)
    $archive = [IO.Compression.ZipFile]::Open($staged, [IO.Compression.ZipArchiveMode]::Update)
    try {
        $installed = $archive.GetEntry($entryName)
        if ($installed) { $installed.Delete() }
        $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $source, $entryName)
    } finally { $archive.Dispose() }

    if ($RestartRunning) {
        $running = Get-Process -Name yasb -ErrorAction SilentlyContinue |
            Where-Object { $_.Path -eq $app } | Select-Object -First 1
        if ($running) {
            & $YasbcPath stop --silent | Out-Host
            if ($LASTEXITCODE -ne 0) { throw 'YASB could not be stopped to update its archive.' }
            $restart = $true
            if (-not $running.WaitForExit(10000)) { throw 'YASB did not close its archive in time.' }
        }
    }

    $backup = "$library.backup-$(Get-Date -Format 'yyyyMMdd-HHmmssfff')"
    [IO.File]::Replace($staged, $library, $backup)
    Write-Host "Installed the custom Codex widget. Original YASB library saved at $backup."
    return $true
} catch {
    Write-Warning "Could not install the custom Codex widget. The setup will use the built-in widget. $($_.Exception.Message)"
    return $false
} finally {
    if ($restart) {
        & $YasbcPath start --silent | Out-Host
        if ($LASTEXITCODE -ne 0) { Write-Warning 'YASB did not restart automatically.' }
    }
    if (Test-Path -LiteralPath $staged) { Remove-Item -LiteralPath $staged }
}
