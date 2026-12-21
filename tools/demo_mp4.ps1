# Converts docs/demo/demo.avi (tools/demo.ps1) to a compressed docs/demo/demo.mp4 (H.264 CRF 23 + AAC, both gitignored).
# Needs the portable FFmpeg in tools/ffmpeg/ (provenance: docs/V075_REPORT.md, "FFmpeg").
$Root = Split-Path -Parent $PSScriptRoot
& "$Root\tools\ffmpeg\ffmpeg.exe" -hide_banner -loglevel error -y -i "$Root\docs\demo\demo.avi" -c:v libx264 -preset slow -crf 23 `
	-pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 128k "$Root\docs\demo\demo.mp4"
Get-Item "$Root\docs\demo\demo.mp4" | Select-Object Name, Length
