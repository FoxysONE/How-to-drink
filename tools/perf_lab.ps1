# Benchmarks NPC densities x quality profiles (opens a window). Optional: $env:PERF_Q = 0..3 to test one profile.
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 1600x900 res://tests/perf_lab.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "PERFLAB|ERROR" }
