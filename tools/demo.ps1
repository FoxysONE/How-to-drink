# Records the scripted presentation tour to docs/demo/demo.avi (opens a window, ~1.5 min of fixed-fps rendering).
. "$PSScriptRoot\env.ps1"
New-Item -ItemType Directory -Force "$Root\docs\demo" | Out-Null
& $Godot --path $Root --resolution 1280x720 --write-movie "$Root\docs\demo\demo.avi" --fixed-fps 30 res://tests/demo.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SCRIPT|ERROR|Movie" }
