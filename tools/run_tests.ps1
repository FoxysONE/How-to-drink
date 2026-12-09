# Runs the headless test suite. Exit code 0 = all tests passed.
. "$PSScriptRoot\env.ps1"
$out = & $Godot --headless --path $Root res://tests/test_runner.tscn 2>&1 | ForEach-Object { "$_" }
$out | Where-Object { $_ -match "FAIL|TESTS:|SCRIPT ERROR|Parse Error|ERROR" }
exit $LASTEXITCODE
