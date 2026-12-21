# Renders the intro cinematic and a duel into docs/screenshots/42_* .. 44_* (opens a window).
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 1600x900 res://tests/cutscene_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|RESULT|ERROR|SCRIPT" }
