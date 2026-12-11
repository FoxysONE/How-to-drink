# Environment look pass: same cameras (wide town, street, saloon, train) at golden hour, noon, morning,
# dusk, night on Ultra, plus golden hour on Low -> docs/look/<label>/. Usage: tools/capture_look.ps1 after
# Set $env:HTD_LEGACY_LOOK = "1" first to render the old look (e.g. tools/capture_look.ps1 before).
param([string]$Label = "after")
. "$PSScriptRoot\env.ps1"
$env:CAPTURE_LOOK = $Label
& $Godot --path $Root --resolution 1600x900 res://tests/capture.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|ERROR" }
$env:CAPTURE_LOOK = ""
python "$Root\tools\refs\look_board.py"
