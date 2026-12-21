# Character bench: renders every archetype with the game materials into docs/compare/models/cast_<tag>_*.png.
# Usage: tools/capture_cast.ps1 [tag]
param([string]$Tag = "now")
. "$PSScriptRoot\env.ps1"
$env:CAST_TAG = $Tag
& $Godot --path $Root --resolution 1600x900 res://tests/cast_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|ERROR" }
$env:CAST_TAG = ""
