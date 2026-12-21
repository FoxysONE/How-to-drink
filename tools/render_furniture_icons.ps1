# Renders the build-catalogue icons from the real models -> assets/ui/furniture3d/<id>.png, then reimports.
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 640x360 res://tests/icon_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "ICONS|ERROR" }
& "$PSScriptRoot\import.ps1"
