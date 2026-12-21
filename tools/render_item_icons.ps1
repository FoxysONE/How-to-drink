# Renders the item icons (gunsmith goods, hotbar tools) from the real models -> assets/ui/items/<id>.png, then reimports.
. "$PSScriptRoot\env.ps1"
& $Godot --path $Root --resolution 640x360 res://tests/item_icon_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "ICONS|AABB|ERROR" }
& "$PSScriptRoot\import.ps1"
