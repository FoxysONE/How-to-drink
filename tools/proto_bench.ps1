# Character overhaul bench: tools/proto_bench.ps1 [studio|world|anim] -> docs/characters_proto/godot/
param([string]$Mode = "studio")
. "$PSScriptRoot\env.ps1"
$env:PROTO_MODE = $Mode
& $Godot --path $Root --resolution 1280x960 --quit-after 30000 res://tests/proto_bench.tscn 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "SHOT|FRAMES|ERROR|SCRIPT" }
$env:PROTO_MODE = ""
if ($Mode -eq "anim") {
	$f = "$Root\docs\characters_proto\godot\frames"
	& "$PSScriptRoot\ffmpeg\ffmpeg.exe" -y -loglevel error -framerate 20 -i "$f\f%04d.png" -c:v libx264 -pix_fmt yuv420p -crf 22 "$Root\docs\characters_proto\proto_cowboy_d_animations.mp4"
	Remove-Item -Recurse -Force $f
	"VIDEO docs/characters_proto/proto_cowboy_d_animations.mp4"
}
