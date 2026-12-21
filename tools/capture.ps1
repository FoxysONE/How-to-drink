# Renders control screenshots into docs/screenshots (opens a window briefly).
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 1600x900 res://tests/capture.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|PERF|ERROR" }
