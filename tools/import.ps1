# Re-imports all assets headlessly (run after generating models/audio).
. "$PSScriptRoot\env.ps1"
& $Godot --headless --path $Root --import 2>&1 | Where-Object { $_ -match "ERROR|WARNING|error" }
exit $LASTEXITCODE
