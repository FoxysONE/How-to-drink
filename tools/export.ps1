# Exports the Windows release build to builds/windows/HowToDrink.exe
. "$PSScriptRoot\env.ps1"
New-Item -ItemType Directory -Force "$Root\builds\windows" | Out-Null
New-Item -ItemType File -Force "$Root\builds\.gdignore" | Out-Null
& $Godot --headless --path $Root --export-release "Windows Desktop" "$Root\builds\windows\HowToDrink.exe" 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "ERROR|error|savepack|done" }
Get-Item "$Root\builds\windows\HowToDrink.exe" | Select-Object Name, Length, LastWriteTime
