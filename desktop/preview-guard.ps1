[CmdletBinding()]
param([switch]$TestOnly)

# Act on new, recognized game windows only. Agent runs must use their quiet
# launcher; never force focus or release another application's mouse capture.
function Test-GameWindow($window) {
    return $null -ne $window -and (
        $window.className -eq 'UnityWndClass' -or
        ($window.className -eq 'Engine' -and $window.title -notmatch '(?i)(Godot Engine|Project Manager)')
    )
}
function Get-LaunchKind([AllowEmptyString()][string]$commandLine) {
    if ([string]::IsNullOrWhiteSpace($commandLine)) { return 'unknown' }
    $normalized = $commandLine.Replace('\','/')
    if ($normalized -match '(?i)(?:^|[\s"=])--agent-background(?=$|[\s"])' -or
        $normalized -match '(?i)(?:^|[\s"/])addons/agent_background/launch\.tscn(?=$|[\s"])') {
        return 'agent'
    }
    return 'player'
}
function Invoke-Glaze([string[]]$CliArgs) {
    $result = (& $script:glazeCli @CliArgs | ConvertFrom-Json)
    if (-not $result.success) { throw $result.error }
    return $result.data
}
function Set-PlayerGamePlacement($window) {
    # Keep the user's current focus: no focus commands or mouse operations.
    Invoke-Glaze @('command','--id',$window.id,'move','--workspace','1') | Out-Null
    Invoke-Glaze @('command','--id',$window.id,'set-fullscreen','--maximized=true','--shown-on-top=false') | Out-Null
}
function Invoke-GamePlacement($window, [AllowEmptyString()][string]$commandLine) {
    if (-not (Test-GameWindow $window) -or (Get-LaunchKind $commandLine) -ne 'player') { return }
    Set-PlayerGamePlacement $window
}
if ($TestOnly) { return }
$ErrorActionPreference = 'Stop'
$script:glazeCli = Join-Path $env:ProgramFiles 'glzr.io\GlazeWM\cli\glazewm.exe'
if (-not (Test-Path -LiteralPath $script:glazeCli)) { throw 'GlazeWM CLI not found.' }
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class GameWindowProcess { [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId); }'
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\HimanStableDesktopPreview', [ref]$created)
if (-not $created) { $mutex.Dispose(); exit 0 }
$subscriber = $null
try {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $script:glazeCli
    $psi.Arguments = 'sub -e window_managed'
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $subscriber = [System.Diagnostics.Process]::Start($psi)
    # Existing windows are deliberately untouched, including active agent runs.
    while (-not $subscriber.HasExited) {
        $line = $subscriber.StandardOutput.ReadLine()
        if (-not $line) { continue }
        try {
            $eventData = ($line | ConvertFrom-Json).data
            if ($eventData.eventType -ne 'window_managed') { continue }
            $window = $eventData.managedWindow
            if (-not (Test-GameWindow $window)) { continue }
            $processId = [uint32]0
            [void][GameWindowProcess]::GetWindowThreadProcessId([IntPtr][long]$window.handle, [ref]$processId)
            if (-not $processId) { continue }
            $process = Get-CimInstance Win32_Process -Filter "ProcessId=$processId" -ErrorAction Stop
            if ((Get-LaunchKind $process.CommandLine) -ne 'player') { continue }
            Start-Sleep -Milliseconds 350
            Invoke-GamePlacement $window $process.CommandLine
        } catch {
            Add-Content -LiteralPath (Join-Path $PSScriptRoot 'preview-guard.log') -Value ("{0:o}: {1}" -f [DateTime]::Now, $_.Exception.Message)
        }
    }
} finally {
    if ($subscriber) { if (-not $subscriber.HasExited) { $subscriber.Kill() }; $subscriber.Dispose() }
    $mutex.ReleaseMutex(); $mutex.Dispose()
}
