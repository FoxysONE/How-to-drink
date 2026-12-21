# Starts the exported build for 120 frames and prints its REAL exit code (0 = clean shutdown).
# V0.6 lesson: a bash `echo $?` after a pipeline reported 0 while the exe crashed at exit (heap corruption).
$exe = Join-Path (Split-Path -Parent $PSScriptRoot) "builds\windows\HowToDrink.exe"
$p = Start-Process -FilePath $exe -ArgumentList "--quit-after", "120" -Wait -PassThru -WindowStyle Hidden
"exe exit code = " + $p.ExitCode
exit $p.ExitCode
