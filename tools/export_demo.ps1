# Exports the demo (days 1 to Demo.LAST_DAY, scripts/data/demo.gd) to builds/demo/HowToDrink_Demo.exe
. "$PSScriptRoot\env.ps1"
New-Item -ItemType Directory -Force "$Root\builds\demo" | Out-Null
New-Item -ItemType File -Force "$Root\builds\.gdignore" | Out-Null
& $Godot --headless --path $Root --export-release "Windows Demo" "$Root\builds\demo\HowToDrink_Demo.exe" 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match "ERROR|error|savepack|done" }
Get-Item "$Root\builds\demo\HowToDrink_Demo.exe" | Select-Object Name, Length, LastWriteTime
