# Exports the ALPHA playtest build: a DEBUG export (the F10 console and the debug commands of
# PLAYTEST_CHECKLIST.md work in it) to builds/playtest/, with the checklist and a French README,
# then smoke-runs it (menu, then the game scene) in a throwaway user folder and reports script errors.
# Release builds for players stay tools/export.ps1 (no console).
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\env.ps1"
$out = Join-Path $Root 'builds\playtest'
New-Item -ItemType Directory -Force $out | Out-Null
New-Item -ItemType File -Force (Join-Path $Root 'builds\.gdignore') | Out-Null
$exe = Join-Path $out 'HowToDrink_Playtest.exe'
& $Godot --headless --path $Root --export-debug 'Windows Desktop' $exe 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match 'ERROR|savepack|done' }
if (-not (Test-Path $exe)) { throw 'playtest export failed' }
Copy-Item (Join-Path $Root 'PLAYTEST_CHECKLIST.md') $out -Force
Copy-Item (Join-Path $Root 'docs\LISEZMOI_PLAYTEST.txt') $out -Force
# smoke run in a throwaway APPDATA: the tester's saves and settings are never touched
$previous = $env:APPDATA
$errors = 0
try {
    $env:APPDATA = Join-Path $Root 'builds\playtest-smoke-user'
    Remove-Item -Recurse -Force $env:APPDATA -ErrorAction SilentlyContinue
    # 1) the menu alone; 2) the scripted play-through of the exported build (scripts/debug/autoplay.gd:
    # new game, walk, shop, resident, furniture, save, load, quit; exit code = failed steps)
    foreach ($scene in @('', 'autoplay')) {
        $runArgs = @('--resolution', '1280x720')
        if ($scene -eq '') { $runArgs += @('--quit-after', '1500') } else { $runArgs += @('--', '--autoplay') }
        $p = Start-Process -FilePath $exe -ArgumentList $runArgs -Wait -PassThru -WindowStyle Minimized
        $log = Join-Path $env:APPDATA 'Godot\app_userdata\How to Drink\logs\godot.log'
        $bad = @()
        if (Test-Path $log) { $bad = @(Get-Content $log | Where-Object { $_ -match 'SCRIPT ERROR|Parse Error' }) }
        $errors += $bad.Count + [int]($p.ExitCode -ne 0)
        if ($scene -eq 'autoplay' -and (Test-Path $log)) { Get-Content $log | Where-Object { $_ -match 'AUTOPLAY' } | Select-Object -Last 30 }
        "smoke {0}: exit {1}, script errors {2}" -f ($(if ($scene) { $scene } else { 'menu' })), $p.ExitCode, $bad.Count
        $bad | Select-Object -First 5
    }
} finally {
    $env:APPDATA = $previous
}
Get-Item $exe | Select-Object Name, Length, LastWriteTime
if ($errors -gt 0) { exit 1 }
