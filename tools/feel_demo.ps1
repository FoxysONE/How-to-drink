# Records the scripted game-feel clip (tests/feel_demo.gd) -> docs/demo/feel_<tag>.mp4 (gitignored) + stills
# docs/compare/v08/feel_<tag>_<n>.png. Usage: tools/feel_demo.ps1 before | after
param([string]$Tag = "after")
. "$PSScriptRoot\env.ps1"
$env:FEEL_TAG = $Tag
$avi = "$Root\docs\demo\feel_$Tag.avi"
& $Godot --path $Root --resolution 1280x720 --write-movie $avi --fixed-fps 30 res://tests/feel_demo.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SCRIPT|ERROR" }
$env:FEEL_TAG = ""
# the first ~8.3 s are the hidden fast-forward pre-roll
& "$Root\tools\ffmpeg\ffmpeg.exe" -hide_banner -loglevel error -y -ss 8.4 -i $avi -c:v libx264 -crf 23 -pix_fmt yuv420p -an "$Root\docs\demo\feel_$Tag.mp4"
Remove-Item $avi
Get-Item "$Root\docs\demo\feel_$Tag.mp4" | Select-Object Name, Length
