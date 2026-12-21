# Quick UI pass at other window sizes: HUD + UI screens into docs/screenshots/res_<WxH>/.
# Usage: tools/capture_res.ps1 1280x720 2560x1080
param([string[]]$Sizes = @("1280x720", "2560x1080"))
. "$PSScriptRoot\env.ps1"
foreach ($s in $Sizes) {
	$env:CAPTURE_UI = $s
	& $Godot --path $Root --resolution $s res://tests/capture.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|ERROR" }
}
$env:CAPTURE_UI = ""
