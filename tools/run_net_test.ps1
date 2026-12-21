# Co-op check: a host and a client game process on 127.0.0.1 (tests/net_bench.gd). Exit 0 when both pass.
# -Internet: the host opens the real router (UPnP) and the client joins by the public address; the mapping is removed after.
param([switch]$Internet)
$extra = if ($Internet) { " internet" } else { "" }
. "$PSScriptRoot\env.ps1"
$out = Join-Path $env:TEMP "htd_net"
New-Item -ItemType Directory -Force $out | Out-Null
$h = Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$Root`" res://tests/net_bench.tscn -- host$extra" -PassThru -NoNewWindow -RedirectStandardOutput "$out\host.txt" -RedirectStandardError "$out\host_err.txt"
$c = Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$Root`" res://tests/net_bench.tscn -- client$extra" -PassThru -NoNewWindow -RedirectStandardOutput "$out\client.txt" -RedirectStandardError "$out\client_err.txt"
foreach ($p in @($h, $c)) { if (-not $p.WaitForExit(180000)) { Stop-Process -Id $p.Id -Force } }
$lines = Get-Content "$out\host.txt", "$out\client.txt", "$out\host_err.txt", "$out\client_err.txt" | Select-String "NET CHECK|NET DONE|NET DEBUG|SCRIPT ERROR|Parse Error"
$lines | ForEach-Object { $_.Line }
$failed = ($lines | Where-Object { $_.Line -match "FAIL|SCRIPT ERROR|Parse Error" }).Count
$done = ($lines | Where-Object { $_.Line -match "NET DONE" }).Count
if ($failed -gt 0 -or $done -lt 2) { Write-Output "NET TEST FAILED"; exit 1 }
Write-Output "NET TEST PASSED"
exit 0
