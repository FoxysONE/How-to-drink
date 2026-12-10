# HANDOFF — read this first in a new session

**Last update:** 2026-12-10 · **Version:** 0.2.0 · **Phase:** 2 done (vertical slice); Phase 3 kit v1 done.

## State in one paragraph
A playable Windows build exists (`builds/windows/HowToDrink.exe`, rebuild with `tools/export.ps1`).
One full day works end to end: flip the sign, customers walk in on the navmesh, sit and order one of
3 fictional drinks, you serve them from the kegs, they pay and tip, they leave dirty mugs that you wash,
a daily troublemaker triggers a 3-option dialogue, the ledger sells 4 upgrades, and last call leads to
the report and an autosave. Main menu, settings (rebinding, FR/EN), pause and save/load all work.
59 headless tests pass.

## How to verify quickly
```
powershell tools/run_tests.ps1      # expect "TESTS: 59 passed, 0 failed"
powershell tools/capture.ps1        # then look at docs/screenshots/*.png
```

## Where things are
See TECHNICAL_ARCHITECTURE.md (layout and patterns) and CLAUDE.md (rules and commands).
Entry points: `scripts/world/saloon_world.gd` (level and gameplay), `scripts/autoload/game.gd` (state),
`scripts/npc/customer.gd` (AI), `scripts/ui/game_ui.gd` (HUD and modals).

## Decisions taken
- No MCP servers; CLIs only (see TECHNICAL_ARCHITECTURE.md table).
- Level built in code instead of hand-authored .tscn, so it is reproducible and diff-friendly.
- Assets are 100 % script-generated (Blender and Python). No external art.
- Mid-day saves restart the day (BUGS #3).

## 2026-12-10 update
The game is renamed **How to Drink**, and the logos are integrated. The GPT Image prompts are in `docs/prompts_gpt_image/`. The reference models are catalogued in `assets/ref-models/REF_MODELS.md` (licences to confirm). Next up is the town remodel (TASKS #0).

## 2026-12-10 — v0.2.0: town rebuilt
- Town models: `tools/refs/convert_refs.py` (a declarative table, `ASSETS`) reads `assets/ref-models/*.zip` and writes `assets/models/town_*.glb`. To add a CITY building, give the name of one of its objects (cluster seed). Facing is checked with a Blender render from +Y.
- GPT images: `tools/refs/extract_gpt.py` (table `USED`). The packs are indexed in `assets/gpt/GPT_ASSETS.md`.
- Layout: `NORTH_ROW` and `SOUTH_ROW` in `saloon_world.gd`, play area x ±34 (`HALF_W`).
- Blocker before release: confirm the Sketchfab licences (REF_MODELS.md).

## Next priority
TASKS.md #1: owner playtest, then customer avoidance, then phase 4 (staff).
