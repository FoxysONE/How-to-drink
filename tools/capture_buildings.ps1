# Asset Forge V2 buildings bench -> docs/compare/v075/bld_<kind>.png (needs asset_review/).
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 1600x900 res://tests/building_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|STAT|ERROR" }
