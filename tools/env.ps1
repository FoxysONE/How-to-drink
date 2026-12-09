# Shared paths for the automation scripts. Dot-source it: . "$PSScriptRoot\env.ps1"
$Root    = Split-Path -Parent $PSScriptRoot
$Godot   = Join-Path $Root "tools\godot\Godot_v4.7.2-stable_win64_console.exe"
$Blender = "C:\Program Files\Blender Foundation\Blender 5.0\blender.exe"
if (-not (Test-Path $Godot)) { throw "Godot not found at $Godot (see README: Setup)" }
