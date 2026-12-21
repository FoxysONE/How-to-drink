# Per-frame trace of one perf-lab cell (medium profile unless $env:PERF_Q is set): percentiles + worst frames.
# Usage: tools/perf_trace.ps1 36 saloon 1200   -> asset_review/perf_trace_<npc>_<view>.csv
param([int]$Npc = 36, [string]$View = "saloon", [int]$Frames = 1200)
. "$PSScriptRoot\env.ps1"
$env:PERF_TRACE = "$Npc,$View,$Frames"
if (-not $env:PERF_Q) { $env:PERF_Q = "1" }
& $Godot --path $Root --resolution 1600x900 res://tests/perf_lab.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "PERFTRACE|ERROR" }
$env:PERF_TRACE = ""
