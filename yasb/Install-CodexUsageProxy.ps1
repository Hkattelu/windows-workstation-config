[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ConfigDirectory,
    [Parameter(Mandatory)]
    [string]$CodexPath
)

$ErrorActionPreference = 'Stop'
$compiler = Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'csc.exe'
if (-not (Test-Path -LiteralPath $compiler -PathType Leaf)) {
    # PowerShell 7 runs on .NET, while the compiler ships with Windows .NET Framework.
    $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
}
if (-not (Test-Path -LiteralPath $compiler -PathType Leaf)) {
    Write-Warning 'The Windows .NET Framework compiler was not found. YASB will use Codex directly.'
    return $CodexPath
}

$proxyDirectory = Join-Path $ConfigDirectory 'codex-usage'
$null = New-Item -ItemType Directory -Path $proxyDirectory -Force
$staging = Join-Path $proxyDirectory ([Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $staging
$name = 'CodexUsageProxy.exe'
$proxy = Join-Path $proxyDirectory $name
$stagedProxy = Join-Path $staging $name
try {
    $source = Join-Path $PSScriptRoot 'CodexUsageProxy.cs'
    & $compiler /nologo /target:exe /optimize+ /reference:System.Web.Extensions.dll "/out:$stagedProxy" $source | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Could not compile the YASB Codex usage proxy (exit $LASTEXITCODE)." }

    $pathFile = Join-Path $proxyDirectory 'codex-cli.path'
    [IO.File]::WriteAllText($pathFile, $CodexPath, [Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $stagedProxy -Destination $proxy -Force
    return $proxy
} finally {
    if (Test-Path -LiteralPath $stagedProxy) { Remove-Item -LiteralPath $stagedProxy }
    Remove-Item -LiteralPath $staging
}
