$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'preview-guard.ps1') -TestOnly
$cases = @(
    @{ command='Godot.exe --path C:/Game -- --agent-background'; expected='agent' },
    @{ command='Godot.exe --path C:/Game -- --agent-background --review'; expected='agent' },
    @{ command='Godot.exe --path C:/Game res://addons/agent_background/launch.tscn'; expected='agent' },
    @{ command='Godot.exe --path C:/Game "C:\Game\addons\agent_background\launch.tscn"'; expected='agent' },
    @{ command='Godot.exe --path C:/Game --editor-pid 1234'; expected='player' },
    @{ command='game.exe --agent-backgroundish'; expected='player' },
    @{ command=''; expected='unknown' }
)
foreach ($case in $cases) {
    $actual = Get-LaunchKind $case.command
    if ($actual -ne $case.expected) { throw "Wrong classification for '$($case.command)': $actual" }
}
if (-not (Test-GameWindow ([pscustomobject]@{className='Engine';title='My Game'}))) { throw 'Godot game not recognized' }
if (Test-GameWindow ([pscustomobject]@{className='Engine';title='My Project - Godot Engine'})) { throw 'Godot editor matched as game' }
if (-not (Test-GameWindow ([pscustomobject]@{className='UnityWndClass';title='Game'}))) { throw 'Unity game not recognized' }
$script:calls = [Collections.Generic.List[string]]::new()
function Invoke-Glaze([string[]]$CliArgs) { $script:calls.Add(($CliArgs -join ' ')) }
$window=[pscustomobject]@{id='test-window';className='Engine';title='Test Game'}
Invoke-GamePlacement $window 'Godot.exe -- --agent-background'
Invoke-GamePlacement $window ''
if ($script:calls.Count -ne 0) { throw 'Agent or unknown process was moved' }
Invoke-GamePlacement $window 'Godot.exe --path project'
if ($script:calls.Count -ne 2 -or $script:calls[0] -ne 'command --id test-window move --workspace 1' -or $script:calls[1] -ne 'command --id test-window set-fullscreen --maximized=true --shown-on-top=false') { throw "Unexpected placement commands: $script:calls" }
'PASS: launch classification, editor exclusion and player placement.'
