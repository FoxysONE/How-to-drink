# Local asset forge

Python 3 with Pillow, Blender 5.0.1 and Godot 4.7.2. The core modelling uses Blender's bundled Python and the project's existing palette. No service, model download or LLM call is used during generation.

From the worktree root:

```powershell
python tools/asset_forge/forge.py audit
python tools/asset_forge/forge.py build
python tools/asset_forge/forge.py build bar_counter table_round --look aged --seed 42
python tools/asset_forge/forge.py verify
python tools/asset_forge/forge.py report
python tools/asset_forge/forge.py gallery
python tools/asset_forge/gpt_audit.py
python tools/asset_forge/test_forge.py
```

If the portable Godot executable is outside the worktree, set `ASSET_FORGE_GODOT` to its absolute path or pass `--godot PATH` before the command. Blender defaults to the workstation's installed version. Override it with `ASSET_FORGE_BLENDER` or `--blender PATH`.

- `build` accepts selected model IDs or the full catalogue. The stable staging path incorporates variant and seed. The build hashes Blender version, shared recipe files, family dependencies and parameters. Valid matching outputs are cache hits. Successful replacements are published from a temporary build directory and write their metadata last.
- `audit` reads the existing GLBs and produces the model CSV, four views per model and seven contact sheets. The audit cache stays in `builds/asset-forge-audit`.
- `verify` imports the staging candidates into a standalone test project in `builds/asset-forge-godot`. Run it before `report` so per-model flags and the central manifest are in sync.
- `report` generates the manifest, contact sheets and local multi-angle candidate boards. Review notes are keyed to the SHA-256 of the approved-for-review GLB. A changed mesh defaults to `renders_ready` until someone checks its new previews.
- `gallery` renders the original and candidate furniture under the same camera and lighting. It requires the default honey seed 42. The first run may take longer while Godot imports GLBs.
- `gpt_audit.py` produces the full separately cleaned PNG library in `builds/asset-forge-gpt/library` and the CSV and contact sheets in `docs/asset-forge`.
- To add a family, register stable IDs with their Blender callables, triangle limits and collision proposals, then add its family dependencies to `forge.py`. Keep mounted and articulated pivot roles explicit. Prefer large shape changes and silhouette reviews over automatic detail modifiers.

[Batches, validation and integration guide](../../docs/asset-forge/README.md)
