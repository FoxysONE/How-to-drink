# Regenerates every 3D model (Blender) and sound (Python), then reimports in Godot.
. "$PSScriptRoot\env.ps1"
& $Blender -b --factory-startup --python "$Root\tools\blender\generate_assets.py" -- "$Root\assets\models" $args 2>&1 | Where-Object { $_ -match "EXPORTED|Error|Traceback" }
& $Blender -b --factory-startup --python "$Root\tools\refs\convert_refs.py" -- "$Root" $args 2>&1 | Where-Object { $_ -match "EXPORTED|Error|Traceback" }
python "$Root\tools\refs\extract_gpt.py"
python "$Root\tools\ui\generate_ui_skin.py"
python "$Root\tools\audio\generate_sfx.py" "$Root\assets\audio"
python "$Root\tools\audio\generate_ambience.py" "$Root\assets\audio"
python "$Root\tools\audio\generate_feel_sfx.py" "$Root\assets\audio"
python "$Root\tools\audio\generate_music.py" "$Root\assets\audio"
python "$Root\tools\audio\import_owner_sounds.py" "$Root"
& "$PSScriptRoot\import.ps1"
