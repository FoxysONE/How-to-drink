# Claude vs Codex model comparison bench -> docs/compare/v075/*.png and STAT lines (needs asset_staging/v2 extracted).
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 1600x900 res://tests/compare_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|STAT|ERROR" }
