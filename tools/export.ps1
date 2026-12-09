# Exports the Windows release build to builds/windows/HowToSaloon.exe
. "$PSScriptRoot\env.ps1"
New-Item -ItemType Directory -Force "$Root\builds\windows" | Out-Null
& $Godot --headless --path $Root --export-release "Windows Desktop" "$Root\builds\windows\HowToSaloon.exe" 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "ERROR|error|savepack|done" }
Get-Item "$Root\builds\windows\HowToSaloon.exe" | Select-Object Name, Length, LastWriteTime
