# V0.7.5 Convergence update — report (2026-12-10)

Goal: keep the best of Claude's V0.7 work and of Codex's Asset Forge V2 (branch `asset-forge/overhaul`,
commit 71211c0), without merging blindly and without losing the V0.7 gains. Every integration is its own
commit and can be reverted alone.

## Phase 0: cross-audit
- `asset-forge/overhaul` has 2 commits (eb51add, 71211c0, 2026-12-10), branched from 119d9d8 (before V0.7). It only adds
  files (1679). No newer commit exists. The worktree's `.git` points to WSL paths, so it was read through
  branch refs from the main repo. Nothing was merged. Files were taken one by one with `git archive` / `git checkout <ref> -- <path>`.
- Staging copy: `asset_staging/` (untracked, `.gdignore`). Importable review copy: `asset_review/` (gitignored).

## Decisions per lot
| Lot | What was done | Decision / evidence |
|---|---|---|
| A models | Godot benches with the same light, camera and idle pose (`tools/capture_compare.ps1`, `tools/capture_faces.ps1`) | Boards: `docs/compare/v075/board_characters.jpg`, `board_faces.jpg`, `board_animals.jpg`, `board_face_proposals.jpg`. Characters: **Claude's modular system is kept**. It has 18 archetypes, rolled outfits, women, and 1 surface per character. Codex has 10 fixed outfits and 2-3 surfaces each. Codex faces are more expressive, so face proposals B and C port that language onto our rig. **Face A stays in the game until the owner chooses** (A / B / C / D). Animals: our horse and cat are kept (Codex horse is pony-sized, Codex cat is oversized). Dog, hen and cow are comparable, so no swap. |
| B integration | 39 V2 furniture GLBs (`assets/models/forge2/`), V2 rooster, donkey and rabbit in town (same joints as `animal.gd`) | Not integrated: the 4 bar counters (the saloon bar is fixed), bull (redundant with the cow), coyote (no use yet), the environment set (cliffs, saguaros, fences, wagons) because the current town already covers it. Generator source copied to `tools/asset_forge/`. |
| C catalogue | Build catalogue 15 -> 54 items: categories, search, level unlocks, icons rendered from the real meshes (`tools/render_furniture_icons.ps1`), footprints checked against the meshes | The test caught wrong cactus and rug colliders (fixed). Save IDs unchanged. Prices and comfort are derived from Codex's proposed values. |
| D buildings | Codex's 10 buildings rendered at player eye height (`tools/capture_buildings.ps1`) next to in-game captures: `docs/compare/v075/board_buildings.jpg` | **Not adopted.** They are generic gable houses without false fronts or signs, and much weaker in western identity than the current town. Replacing them would degrade the town just to remove an external dependency, which the brief forbids. The current buildings stay, and their licences remain unconfirmed (see Rights). |
| E living town | Street conversations with a greeting by name and a question/answer by topic (train just arrived, trouble at the saloon, saloon reputation, time of day). The asker reacts (laugh / cheer / angry). Residents turn to an arriving train and one calls it out. New species wander. | 62 new en+fr lines. Daily routines, shop hours and moves between buildings already existed (TownSim). |
| G audio | Procedural donkey bray and rooster crow. Wooden footsteps in every building interior (not only the saloon). | Mix **not validated** (no human listening). Subtitles: speech is already shown in bubbles, and there are no voice lines. |
| H lighting | `tools/capture_light.ps1`: 4 profiles x day / sunset / night x street / saloon / bank -> `docs/compare/v075/board_lighting.jpg` | Same art identity on all profiles, and medium is as good as ultra, so beauty does not depend on Ultra. Low is brighter and flatter (no ambient occlusion), most visibly in the saloon by day. Interiors change little between day and night (interior lights dominate). Neither point was retuned in this pass. |
| I GPT assets | Inventory re-run: used 126 / ready 384 / needs_retouch 41 / 3d_reference 71 / future 56 / duplicate 76 / rejected 39 (793 files) | The catalogue now shows mesh-rendered icons; GPT icons remain the fallback. No image was added just to raise the count. |
| J gamepad | Active-device detection: prompts, guide and build hints switch to pad button names (A/B/X/Y, LB/RB, D-pad, Start) and back to keys | **Software-tested only**: no physical pad was connected. |
| K perf | `perf_lab` medium, two runs (docs/PERFORMANCE.md) | At 50 NPC: 3.83 -> 3.97-4.10 ms, 2156 -> 2214 draws (the 3 animals). V0.7 gains are kept. Open: the saloon view at 36 NPC has a reproducible 1 % low of ~42 fps. It was not measured before, so it is not proven to be a regression (BUGS #26). |
| L exe | `tools/autoplay_exe.ps1` runs the scripted play-through **inside the exported exe** (`scripts/debug/autoplay.gd`, `-- --autoplay`) | 10 steps: new game, walk, store interior, wooden floor, talk to a resident, buy, place in build mode, save, load, night, quit. Real exit code 0, no heap corruption. A physics body still leaks at exit (BUGS #22). |
| M video | Portable FFmpeg + `tools/demo_mp4.ps1` | `docs/demo/demo.mp4`: 72 s, 1600x900, H.264 CRF 23 + AAC, 33 MB. Gitignored, like the 240 MB avi. |
| F game feel | Not reworked in this pass | V0.7 feedback (toasts, build validity chip, sounds) is unchanged. |

## FFmpeg provenance
- Source: `https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip`. Gyan.dev builds are the Windows builds linked from ffmpeg.org/download.html.
- Version: 9.1 essentials_build (gcc 16.2.0, MSYS2). Downloaded 2026-12-10.
- SHA-256 `b9bbbb3acece000cbeec994f856649354e52c773807841e78908374b24d658fd`, matching the published `.sha256`.
- Installed portable in `tools/ffmpeg/` (ffmpeg.exe, ffprobe.exe, LICENSE; gitignored). Nothing is installed system-wide. It is a GPL build used as a local tool only and is not shipped with the game.

## Rights
- Publication rights are **NOT validated**. The forge2 GLBs and V2 animals are Codex procedural output (project-owned candidates; licence not confirmed by the owner). The Sketchfab-derived town buildings remain unconfirmed (REF_MODELS.md). GPT images remain unconfirmed.

## Tests run
- `tools/run_tests.ps1`: **340 passed, 0 failed**. New: furniture catalogue, animal joints, V2 species in town, conversation lines for every topic, greeting by name, pad hints, footstep surface. The runner now stops in about 2 s on a parse error instead of hanging (BUGS #24 fixed).
- Exe: `tools/export.ps1` (132.0 MB; `asset_review/` now excluded from the export, it had added review GLBs and captures), `tools/smoke_exe.ps1` exit 0, `tools/autoplay_exe.ps1` exit 0.
- These are automated captures reviewed by Claude, **not human tests**.

## Human validation checklist
1. Faces: pick A, B, C or D on `docs/compare/v075/board_face_proposals.jpg`.
2. Buildings: confirm keeping the current town over Codex V2 (`board_buildings.jpg`).
3. Catalogue: try the store's furniture tab (categories, search, locked items) and place V2 pieces, both floor and wall.
4. Pasture: donkey, rooster and rabbit look and sound (bray and crow volume).
5. Street conversations: readability and tone in French and English.
6. A physical gamepad: hints, menus, build mode.
7. The mix by ear: new animal voices, footsteps in shops.
8. Lighting: is the low profile acceptable? Do interiors need more day/night difference?
9. Watch `docs/demo/demo.mp4`.
10. Confirm the licences (forge2, town buildings, GPT images) before any publication.

## Remaining issues
- BUGS #22: resources and a physics body still in use at exit (exit code 0).
- BUGS #26: saloon 1 % low at 36 NPC.
- BUGS #23: poker imagery on the loading art, pending owner confirmation.
- Catalogue: V2 wall pieces are covered by the generic wall test (windows and door), but not yet tested one by one in build mode. There is no stairs exclusion test yet. Codex interaction points are not used, and finish variants have no preview.
- Low, high and ultra perf were not re-measured. There is no measurement on other hardware.
