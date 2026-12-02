param(
  [string]$CodePath = (Join-Path $env:USERPROFILE 'code'),
  [string]$GodotPath = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot.exe')
)

$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
  Write-Warning "Skipping Godot launchers. Supply -GodotPath for an installation outside the desktop."
  return
}

$programs = [Environment]::GetFolderPath('Programs')
$shell = New-Object -ComObject WScript.Shell
function Install-Shortcut($name, $target, $arguments, $directory, $icon = $GodotPath) {
  $shortcut = $shell.CreateShortcut((Join-Path $programs "$name.lnk"))
  $shortcut.TargetPath = $target
  $shortcut.Arguments = $arguments
  $shortcut.WorkingDirectory = $directory
  $shortcut.IconLocation = "$icon,0"
  $shortcut.Save()
}

Install-Shortcut 'Godot' $GodotPath '--project-manager' (Split-Path $GodotPath)
$projectList = Join-Path $env:APPDATA 'Godot\projects.cfg'
foreach ($folder in @('death-by-deadline', 'channel-rat')) {
  $project = Join-Path $CodePath $folder
  if (!(Test-Path -LiteralPath (Join-Path $project 'project.godot'))) { continue }
  $section = '[' + $project.Replace('\', '/') + ']'
  if (!(Test-Path -LiteralPath $projectList) -or
      !(Select-String -LiteralPath $projectList -Pattern $section -SimpleMatch -Quiet)) {
    [IO.Directory]::CreateDirectory((Split-Path $projectList)) | Out-Null
    [IO.File]::AppendAllText($projectList, "`n$section`n`nfavorite=false`n")
  }
  if ($folder -eq 'death-by-deadline') {
    $icon = Join-Path $project 'icon.ico'
    if (!(Test-Path -LiteralPath $icon -PathType Leaf)) { $icon = $GodotPath }
    Install-Shortcut 'Death by Deadline Fullscreen' $GodotPath "--fullscreen --path `"$project`"" $project $icon
  } else {
    $play = Join-Path $project 'tools\play-current.ps1'
    if (Test-Path -LiteralPath $play) {
      $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
      $icon = Join-Path $project 'assets\branding\house-party.ico'
      if (!(Test-Path -LiteralPath $icon -PathType Leaf)) { $icon = $GodotPath }
      Install-Shortcut 'House Party' $ps "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$play`" -MainPlaythrough" $project $icon
    }
  }
}
