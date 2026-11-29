# Himanshu's Windows setup for Real Bizarre Software

A portable version of my windows workstation config. I use this configuration for my windows machines for game development. It emulates a fun and simple linux dev environment, but in windows:

* GlazeWM work modes
* A custom YASB taskbar
* OneCommander’s dark dual-pane preferences
* PowerToys Command Palette

## What this sets up

| Workspace | Purpose | Automatically routed apps |
| --- | --- | --- |
| `1 GAME` | game development and build testing | Godot, ChatGPT |
| `2 VIDEO` | editing, recording, and encoding | DaVinci Resolve, OBS, HandBrake, Shutter Encoder |
| `3 CREATE` | art, 3D, and audio | Krita, Blender, FL Studio, Lively |
| `4 BIZ` | planning and studio operations | Chrome, Canva, Discord |

Workspace shortcuts use left Alt so right Alt/AltGr remains available:

- `Alt+Shift+1–4`: switch workspaces
- `Ctrl+Alt+Shift+1–4`: move the focused window and follow it
- `Alt+Shift+Space`: float/tile a window
- `Alt+Shift+F`: fullscreen
- `Alt+Shift+P`: pause tiling
- `Alt+Shift+R`: reload GlazeWM

The YASB bar replaces the visible Windows taskbar. Its two workflow widgets are:

- Codex shows the percentage of included usage remaining. At 0%, it shows the time until reset. Left-click opens the credit balance, reset timing, and any banked resets. Middle-click refreshes.
- `FOCUS`: Windows Do Not Disturb. Left-click toggles it, middle-click reveals the state name, and right-click cycles Off → Priority → Alarms.

The bar includes `WIFI` for Windows Wi-Fi settings, `BT` for the Bluetooth
menu, and `BAT` for charge information (right-click opens power settings). The
Windows battery icon is enabled in the tray when supplied by Windows; on
Windows 10 its flyout can provide the performance slider. Power plans and the
Windows power-mode slider are separate controls.

Quiet Godot agent runs cannot be assigned to a GlazeWM workspace because their
windows cannot take focus. The background-window helper lowers only unfocusable
Godot windows whose command lines contain `--agent-background` or the dedicated
`addons/agent_background/launch.tscn` scene. It does not move them to GAME,
send input, or change ordinary interactive play. A launch marked only through
an environment variable is not covered. The helper starts with Windows via
AutoHotkey v2, and can be disabled by removing its Startup shortcut and exiting
its process.

Discord's maximize button is guarded separately: when the active Discord
window enters GlazeWM's maximized fullscreen state, it becomes a floating
window sized to the current workspace, keeping the reserved bar space clear.
Other apps and deliberate game fullscreen are unaffected. The guard starts
with Windows; removing its Startup shortcut and exiting its process disables it.

## Put it on another Windows PC

Clone the private repository, open PowerShell in it, and run:

```powershell
gh repo clone Hkattelu/windows-workstation-config
Set-Location windows-workstation-config
Set-ExecutionPolicy -Scope Process Bypass
.\setup.ps1 -InstallApps -ArchiveDesktopShortcuts
```

`-InstallApps` installs or updates GlazeWM, YASB, PowerToys, AutoHotkey v2, and OneCommander with WinGet. Omit it if they are already installed.

`-ArchiveDesktopShortcuts` moves `.lnk` and `.url` files from your personal Desktop into a dated folder under `~\.desktop-shortcut-archive`. It is recoverable and never touches ordinary desktop files. The setup creates only Startup and Start menu shortcuts—never desktop shortcuts.

Useful optional parameters:

```powershell
.\setup.ps1 -CodePath D:\Code -EditingLibraryPath D:\Video\Editing
.\setup.ps1 -NoRestart
```

The script backs up every overwritten settings file beside the original, resolves installed application paths for the current account, replaces machine-specific placeholders, and recreates the startup launchers.

## Codex widget requirement

The Codex widget uses the installed Codex CLI and its existing ChatGPT login. Setup builds a small adapter with Windows .NET Framework so YASB can display the decimal credit balance returned by Codex. The adapter runs the CLI's app server over standard I/O and leaves authentication to Codex. If the entire widget shows dashes, open Codex, sign in, and middle-click the widget to refresh. The credit field can also be unavailable independently of the allowance.

Setup adds the countdown and popup table widget to YASB 2.0.7's bundled Python archive and saves a backup next to it. If the archive is replaced by a reinstall or update, rerun setup. For other YASB versions, setup configures the built-in percentage widget.


## Layout

```text
glazewm/                         workspace and routing rules
onecommander/                    sanitized portable preferences
powertoys/settings.json          enabled/disabled PowerToys modules
powertoys/command-palette/       palette preferences and aliases
powertoys/windows-key-launcher/  Windows-key tap helper
yasb/                            bar layout, widgets, and theme
setup.ps1                        idempotent laptop installer
```
