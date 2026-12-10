# Export a local QA variant whose entry scene runs the real menu and game.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\env.ps1"
$build = Join-Path $Root 'builds\windows'
New-Item -ItemType Directory -Force $build | Out-Null
New-Item -ItemType File -Force (Join-Path $Root 'builds\.gdignore') | Out-Null
$project = Join-Path $Root 'project.godot'
$presets = Join-Path $Root 'export_presets.cfg'
$projectBytes = [IO.File]::ReadAllBytes($project)
$presetBytes = [IO.File]::ReadAllBytes($presets)
$qa = Join-Path $build 'HowToDrinkQA.exe'
$originalScene = 'run/main_scene="res://scenes/main_menu.tscn"'
$originalFilter = 'exclude_filter="tests/*"'
$projectText = [Text.Encoding]::UTF8.GetString($projectBytes)
$presetText = [Text.Encoding]::UTF8.GetString($presetBytes)
if (!$projectText.Contains($originalScene) -or !$presetText.Contains($originalFilter)) {
    throw 'Unexpected production export configuration'
}
try {
    [IO.File]::WriteAllText($project, $projectText.Replace($originalScene,
        'run/main_scene="res://tests/forge_integration_smoke.tscn"'))
    [IO.File]::WriteAllText($presets, $presetText.Replace($originalFilter, 'exclude_filter=""'))
    & $Godot --headless --path $Root --export-release 'Windows Desktop' $qa
    if ($LASTEXITCODE -ne 0) { throw "QA export failed ($LASTEXITCODE)" }
} finally {
    [IO.File]::WriteAllBytes($project, $projectBytes)
    [IO.File]::WriteAllBytes($presets, $presetBytes)
}
$previousAppData = $env:APPDATA
try {
    $env:APPDATA = Join-Path $Root 'builds\forge-exe-test-user'
    $process = Start-Process -FilePath $qa -ArgumentList '--verbose' -WorkingDirectory $Root -Wait -PassThru -WindowStyle Hidden
    $log = Join-Path $env:APPDATA 'Godot\app_userdata\How to Drink\logs\godot.log'
    if (Test-Path -LiteralPath $log) {
        Get-Content -LiteralPath $log | Where-Object { $_ -match 'FORGE_SMOKE|Leaked instance|still in use|SCRIPT ERROR' }
    }
    "QA executable exit code = $($process.ExitCode)"
    exit $process.ExitCode
} finally {
    $env:APPDATA = $previousAppData
}
