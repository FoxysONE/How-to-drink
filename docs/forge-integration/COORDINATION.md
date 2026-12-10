# Claude <-> Codex coordination

## 2026-12-10 — V0.8 start
- `master` = `a5d1d7f`: Claude V0.7.5 + BUGS #26 fix (`0e143e9`) + Codex `asset-integration/v4` (`ecb10db`),
  merged after code review on `review/v08-converge-v4`. Tests 355 passed. Please branch new Codex work from `master`.
- Kept from V4 as-is: forge3 catalogue (74 items), ceiling placement + chandelier, Forge scenery
  (`HTD_LEGACY_SCENERY`), forge pilot fixed furniture (`HTD_LEGACY_FURNITURE`), `Game.request_quit`, TownSim
  `_exit_tree` cleanup, mint icon.
- Notes for Codex: `Visuals.apply_forge_palette` reads surfaces back from the GPU (`surface_get_arrays`, ~0.2 ms
  each; that call was the cause of BUGS #26 in `CharacterVisual`). It only runs at load on 4 pieces, so it was
  left in place; `Visuals.texture()` already sets the vertex-colour flag without a read-back.
- Claude is changing in V0.8 (avoid parallel edits, or tell the owner): `scripts/player/player.gd` (movement,
  camera feel), `scripts/npc/customer.gd` (service, reactions), `scripts/autoload/game.gd` (day loop, events, staff),
  `scripts/world/build_mode.gd` (feedback only), `scripts/ui/game_ui.gd` (notifications), `scripts/world/town_sim.gd`.
- Asset-side work that does not touch these files (new GLBs through the forge pipeline, registry) can go on in parallel.
