# Desktop game windows

The desktop's `preview-guard.ps1` listens for newly managed Godot and Unity
game windows. It leaves explicitly marked `--agent-background` and
`addons/agent_background/launch.tscn` runs alone. Ordinary, readable command
lines are treated as player runs and placed maximized on workspace 1. If a
process's command line cannot be read, it leaves the window unchanged. The
helper never repositions existing windows at startup or requests focus. Some
Godot projects create their window unfocusable and later make it focusable;
GlazeWM may miss the initial manage event, so normal player launches still need
end-to-end verification. If GlazeWM never manages the window, this helper will
not resize it.

This is placement, not a universal mouse-capture prevention system. A game can
capture the pointer after startup. Agents must use the project's existing quiet
launcher or the dedicated background scene, verify its protections, and avoid
plain player runs. Environment-only agent markers cannot be read by this helper;
include an explicit command-line marker. Existing background runs must remain
unfocusable, silent, input-safe and isolated from player saves.

On Himan's two-monitor desktop, the installed copy is
`%USERPROFILE%\.glzr\glazewm\preview-guard.ps1`, started by `desktop-start.ps1`.
The live GlazeWM configuration keeps games floating until the helper places a
player launch. To undo, restore the dated `preview-guard` and `config.yaml`
backups in that directory and restart the preview helper or sign in again.
Do not restart game editors or touch existing game windows to apply a change.

Run `powershell -NoProfile -File desktop/Test-PreviewGuard.ps1` for the focused
classification and placement-command checks. These do not prove input behavior
or replace a manual playtest.
