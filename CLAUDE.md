# CLAUDE.md — permanent instructions for HOW TO DRINK

## Roles
- The owner is the **creative director**. Claude is technical director / producer: it builds, tests, fixes and documents.
- Talk to the owner in **French**. Code, identifiers, commit messages and file names in **English**.
- Ask the owner only for: system permissions, external installs, payments, logins, major creative decisions, irreversible actions. Never publish or pay anything.

## Stack (decided, see TECHNICAL_ARCHITECTURE.md)
- Godot **4.7.2-stable**, portable, at `tools/godot/` (gitignored). Typed GDScript.
- Blender **5.0** (`C:\Program Files\Blender Foundation\Blender 5.0\blender.exe`) run headless for assets.
- Python 3 (stdlib only) for procedural audio.
- No MCP server: Godot/Blender CLIs cover everything (decision 2026-12-09, see HANDOFF.md).

## Commands (PowerShell, from the project root)
| Task | Command |
|---|---|
| Regenerate models + sounds + reimport | `tools/generate_assets.ps1` (optional asset names: `tools/generate_assets.ps1 table chair`) |
| Reimport only | `tools/import.ps1` |
| Test suite (headless, exit code) | `tools/run_tests.ps1` |
| Screenshots → `docs/screenshots/` | `tools/capture.ps1` |
| Windows build → `builds/windows/HowToDrink.exe` | `tools/export.ps1` |

## Rules
- Never hand-edit `assets/models/*.glb` or `assets/audio/*.wav`: edit the generator in `tools/` and rerun.
- Model material names are palette keys (ART_DIRECTION.md). Godot recolors by name via `Visuals.tint()`.
- Model "front" = Blender +Y = Godot −Z.
- All game-state mutations go through the `Game` autoload (future host authority for co-op).
- Interactables: any node with `get_prompt(player) -> String` and `interact(player)`. Use `Interactable.make()` for props; no per-object input code.
- Every user-facing string goes through `tr()` with a key in `localization/strings.csv` (en + fr).
- Avoid fancy Unicode glyphs in UI text (default font coverage); use plain ASCII markers.
- Physics layers: 1 world, 2 player, 3 npc, 4 interact-only, 5 mount-block (doorways, mounted player only), 6 parked horse (player on foot only), 7 dart hurtbox (co-op partners, only free darts look at it).
- Run `tools/run_tests.ps1` before every commit; add a test for new non-trivial logic.
- After each step update CHANGELOG.md, TASKS.md, TEST_REPORT.md, BUGS.md and HANDOFF.md, then commit.
- Never claim a test ran if it did not. Gameplay fun and real-hardware FPS need human testing.
