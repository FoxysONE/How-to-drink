# Lighting comparison: 4 quality profiles x day / sunset / night x street / saloon / bank -> asset_review/light/
# (gitignored), then the labelled board docs/compare/v075/board_lighting.jpg.
. "$PSScriptRoot\env.ps1"
$env:CAPTURE_LIGHT = "1"
& $Godot --path $Root --resolution 1600x900 res://tests/capture.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "ERROR" }
$env:CAPTURE_LIGHT = ""
python "$Root\tools\refs\compare_v075.py" lighting
