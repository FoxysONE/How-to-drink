# Runs the headless test suite. Exit code 0 = all tests passed.
# Watchdog (BUGS #24): a script that fails to parse leaves Godot running forever, so the log is polled and the
# run is stopped at the first "Parse Error" / failed script load, or after 15 minutes.
. "$PSScriptRoot\env.ps1"
$log = Join-Path $env:TEMP "htd_tests_out.txt"
$err = Join-Path $env:TEMP "htd_tests_err.txt"
$p = Start-Process -FilePath $Godot -ArgumentList "--headless", "--path", "`"$Root`"", "res://tests/test_runner.tscn" `
	-RedirectStandardOutput $log -RedirectStandardError $err -PassThru -NoNewWindow
$h = $p.Handle # keeps the exit code readable after the process ends
$deadline = (Get-Date).AddMinutes(15)
$broken = $false
$timeout = $false
while (-not $p.HasExited) {
	Start-Sleep -Milliseconds 1500
	$text = (Get-Content $log, $err -Raw -ErrorAction SilentlyContinue) -join ""
	if ($text -match "Parse Error|Failed to load script") { $broken = $true; break }
	if ((Get-Date) -gt $deadline) { $timeout = $true; break }
}
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
Get-Content $log, $err -ErrorAction SilentlyContinue | Where-Object { $_ -match "FAIL|TESTS:|SCRIPT ERROR|Parse Error|ERROR" }
if ($broken) { "TESTS ABORTED: a script failed to parse or load"; exit 2 }
if ($timeout) { "TESTS TIMEOUT"; exit 124 }
# a script error cuts the function it happens in: the checks after it never ran, whatever the count says
if ($p.ExitCode -eq 0 -and (Select-String -Path $log, $err -Pattern "SCRIPT ERROR" -Quiet)) { "TESTS FAILED: script errors above"; exit 3 }
exit $p.ExitCode
