# Face proposals bench -> docs/compare/v075/faces_{a,b,c,d}.png (needs asset_review/ for row D).
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 1600x900 res://tests/face_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|ERROR" }
