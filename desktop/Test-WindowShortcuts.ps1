$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'window-shortcuts.ps1') -TestOnly
$monitor=[pscustomobject]@{workingRect=[pscustomobject]@{left=-1920;top=0;right=0;bottom=1040}}
$minimized=[pscustomobject]@{type='window';id='old';className='Chrome_WidgetWin_1';displayState='shown';state=[pscustomobject]@{type='minimized'}}
$active=[pscustomobject]@{type='window';id='codex';className='Chrome_WidgetWin_1';displayState='shown';state=[pscustomobject]@{type='fullscreen'}}
$game=[pscustomobject]@{type='window';id='game';className='Engine';displayState='shown';state=[pscustomobject]@{type='floating'}}
$workspace=[pscustomobject]@{children=@($minimized,$active,$game);childFocusOrder=@('game','old','codex')}
$split=Get-PlacementPlan $monitor $workspace 'current' 'Left'
if($split.mode -ne 'split' -or $split.companion -ne 'codex' -or $split.leftX -ne -1920 -or $split.x -ne -960 -or $split.width -ne 960 -or $split.height -ne 1040) {throw 'Incorrect side-by-side placement'}
$solo=Get-PlacementPlan $monitor $workspace 'codex' 'Left'
if($solo.mode -ne 'full' -or $solo.width -ne 1920) {throw 'Minimized/game windows should not force a split'}
$preview=Get-PlacementPlan $monitor $workspace 'current' 'Preview'
if($preview.mode -ne 'preview' -or $preview.x -ne -960 -or $preview.y -ne 0 -or $preview.height -ne 520) {throw 'Incorrect preview placement'}
$script:calls=[Collections.Generic.List[string]]::new()
function Invoke-Glaze([string[]]$cliArgs) { $script:calls.Add(($cliArgs -join ' ')) }
Invoke-Plan $split
$expected=@('command --id codex set-floating --shown-on-top=false','command --id codex size --width 960px --height 1040px','command --id codex position --x-pos -1920 --y-pos 0','command --id current move --workspace 4','command --id current set-floating --shown-on-top=false','command --id current size --width 960px --height 1040px','command --id current position --x-pos -960 --y-pos 0','command focus --container-id current')
if(($script:calls -join "`n") -ne ($expected -join "`n")) {throw "Wrong command sequence: $script:calls"}
$script:calls.Clear()
Invoke-Plan $solo
if(($script:calls -join '|') -ne 'command --id codex move --workspace 4|command --id codex set-fullscreen --maximized=true --shown-on-top=false|command focus --container-id codex') {throw 'Incorrect solo command sequence'}
'PASS: dynamic split, solo maximize, preview bounds and targeted command order.'
