[CmdletBinding()]
param([ValidateSet('Left','Preview')][string]$Action = 'Left', [switch]$TestOnly)

function Get-PlacementPlan($monitor, $workspace, $targetId, $action) {
    $rect=$monitor.workingRect
    $width=[int]$rect.right-[int]$rect.left
    $height=[int]$rect.bottom-[int]$rect.top
    if ($width -lt 200 -or $height -lt 200) { throw 'Invalid destination monitor work area.' }
    $leftWidth=[int][Math]::Floor($width/2)
    $rightWidth=$width-$leftWidth
    if ($action -eq 'Preview') {
        return [pscustomobject]@{mode='preview'; target=$targetId; companion=$null; x=([int]$rect.left+$leftWidth); y=[int]$rect.top; width=$rightWidth; height=[int][Math]::Floor($height/2); leftX=[int]$rect.left; leftWidth=$leftWidth; fullHeight=$height}
    }
    $candidate=$null
    foreach($id in @($workspace.childFocusOrder)) {
        $window=@($workspace.children | Where-Object { $_.type -eq 'window' -and $_.id -eq $id -and $_.id -ne $targetId -and $_.state.type -ne 'minimized' -and $_.displayState -eq 'shown' -and $_.className -notin @('Engine','UnityWndClass') }) | Select-Object -First 1
        if($window){$candidate=$window; break}
    }
    if ($candidate) {
        return [pscustomobject]@{mode='split'; target=$targetId; companion=$candidate.id; x=([int]$rect.left+$leftWidth); y=[int]$rect.top; width=$rightWidth; height=$height; leftX=[int]$rect.left; leftWidth=$leftWidth; fullHeight=$height}
    }
    return [pscustomobject]@{mode='full'; target=$targetId; companion=$null; x=[int]$rect.left; y=[int]$rect.top; width=$width; height=$height; leftX=[int]$rect.left; leftWidth=$leftWidth; fullHeight=$height}
}
function Invoke-Glaze([string[]]$cliArgs) {
    $response=(& $script:glazeCli @cliArgs | ConvertFrom-Json)
    if(-not $response.success) {throw $response.error}
    return $response.data
}
function Set-FloatingRect([string]$id,[int]$x,[int]$y,[int]$width,[int]$height) {
    Invoke-Glaze @('command','--id',$id,'set-floating','--shown-on-top=false') | Out-Null
    Invoke-Glaze @('command','--id',$id,'size','--width',"${width}px",'--height',"${height}px") | Out-Null
    Invoke-Glaze @('command','--id',$id,'position','--x-pos',"$x",'--y-pos',"$y") | Out-Null
}
function Invoke-Plan($plan) {
    if ($plan.mode -eq 'split') { Set-FloatingRect $plan.companion $plan.leftX $plan.y $plan.leftWidth $plan.fullHeight }
    Invoke-Glaze @('command','--id',$plan.target,'move','--workspace','4') | Out-Null
    if ($plan.mode -eq 'full') {
        Invoke-Glaze @('command','--id',$plan.target,'set-fullscreen','--maximized=true','--shown-on-top=false') | Out-Null
    } else {
        Set-FloatingRect $plan.target $plan.x $plan.y $plan.width $plan.height
    }
    Invoke-Glaze @('command','focus','--container-id',$plan.target) | Out-Null
}
if ($TestOnly) { return }
$ErrorActionPreference='Stop'
$script:glazeCli=Join-Path $env:ProgramFiles 'glzr.io\GlazeWM\cli\glazewm.exe'
$mutex=New-Object System.Threading.Mutex($false,'Local\HimanWindowShortcut')
$locked=$false
try {
    $locked=$mutex.WaitOne(0)
    if(-not $locked) { return }
    $target=(Invoke-Glaze @('query','focused')).focused
    if(-not $target -or $target.type -ne 'window') {return}
    $monitors=(Invoke-Glaze @('query','monitors')).monitors
    $destination=$null; $workspace=$null
    foreach($monitor in $monitors) {
        $found=@($monitor.children | Where-Object { $_.type -eq 'workspace' -and $_.name -eq '4' }) | Select-Object -First 1
        if($found) { $destination=$monitor; $workspace=$found; break }
    }
    if(-not $destination) {throw 'Left workspace 4 is not on a connected monitor.'}
    $plan=Get-PlacementPlan $destination $workspace $target.id $Action
    # Avoid acting on a stale focus if the user switched windows during lookup.
    $current=(Invoke-Glaze @('query','focused')).focused
    if(-not $current -or $current.id -ne $target.id) { return }
    Invoke-Plan $plan
} catch {
    Add-Content -LiteralPath (Join-Path $PSScriptRoot 'window-shortcuts.log') -Value ("{0:o}: {1}" -f [DateTime]::Now,$_.Exception.Message)
} finally {
    if($locked){$mutex.ReleaseMutex()}
    $mutex.Dispose()
}
