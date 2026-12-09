# Regenerates every 3D model (Blender) and sound (Python), then reimports in Godot.
. "$PSScriptRoot\env.ps1"
& $Blender -b --factory-startup --python "$Root\tools\blender\generate_assets.py" -- "$Root\assets\models" $args 2>&1 | Where-Object { $_ -match "EXPORTED|Error|Traceback" }
python "$Root\tools\audio\generate_sfx.py" "$Root\assets\audio"
& "$PSScriptRoot\import.ps1"
