# Control renders of the forge models -> docs/forge/<family>.png (optional args: families or model names)
. "$PSScriptRoot\env.ps1"
& $Blender -b --factory-startup --python "$Root\tools\forge\render_previews.py" -- "$Root" $args 2>&1 | Where-Object { $_ -match "Error|Traceback" }
python "$Root\tools\forge\contact_sheet.py"
