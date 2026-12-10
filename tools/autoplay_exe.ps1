# Plays a scripted game in the EXPORTED exe (scripts/debug/autoplay.gd) and returns its REAL exit code:
# 0 = every step passed and the process shut down cleanly; N = N failed steps; anything else = crash.
$exe = Join-Path (Split-Path -Parent $PSScriptRoot) "builds\windows\HowToDrink.exe"
$log = Join-Path $env:TEMP "htd_autoplay.txt"
$p = Start-Process -FilePath $exe -ArgumentList "--", "--autoplay" -PassThru -RedirectStandardOutput $log
$h = $p.Handle
if (-not $p.WaitForExit(300000)) { Stop-Process -Id $p.Id -Force; "AUTOPLAY TIMEOUT"; exit 124 }
Get-Content $log | Where-Object { $_ -match "AUTOPLAY|ERROR|leak|still in use" }
"exe exit code = " + $p.ExitCode
exit $p.ExitCode
