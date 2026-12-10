## Asset Integration V3

- [x] Stage and verify all 64 Forge furniture entries and publish 63 compatible floor or wall IDs.
- [x] Measure the fixed furniture swap at 26, 35 and 50 NPCs. Run the catalog smoke scenario in a Windows executable.
- [ ] Add ceiling placement, deeper arrangement checks and finish character, building, environment and sprite integration.

## Asset Forge integration

- [x] Integrate the counter, round table and chair with reversible rendering and 26/35/50 NPC measurements.
- [ ] Stage a small compatible construction selection from the full Forge catalog. Check save IDs, placement support and localization.
- [ ] Pilot one cast member and one building before staging wildlife or sprite replacements.

- [x] V0.7 lots A (UI/UX design system, all screens), B (characters, animals, trough), D (NPC draw calls), H (per-file GPT inventory, WANTED portraits), K (exe + smoke + demo). Partial: E (window/door check only), J (build rebinding, dead zone). Open: C (conversations/gestures/furniture use), F, G (furniture/door sounds, subtitles, licence audit), I (same-camera lighting boards), J (device-adaptive key hints, physical gamepad test), Lot B follow-ups (barrels/crates/benches/porch steps, buildings), low/high/ultra perf re-run, compressed demo video (needs ffmpeg), human playtest. Details: docs/V07_REPORT.md.
- [x] V0.6 lots A, D, E, F(partial), G, H(partial), I(partial), J. Open: full UI redesign (design-system pass beyond transitions/focus/wrapping), forge model quality pass beyond cactus/rock, per-file GPT asset review (488 reserved), conversations/gestures/activities for residents, loading and pause screens, subtitles, rebinding for build keys, human playtests, licence confirmation.
# TASKS

## Next (priority order)
- [ ] Owner review of the comic character style (docs/compare/models/cast_v09_*.png); then check seated customers at every table type and portraits (`assets/ui/portraits/` still show the old proportions).
- [x] V0.8 lots A, B, C, D, E (cleaner/waiter/musician), G, H, K, L (automated). Partial: F (checks only, no expansion), I (banner, gates), J (a few sounds). Open: stock manager + host, construction expansion (needs a decision), indoor/outdoor audio, subtitles, human playtest of feel/balance/events, low-end PC test. See docs/V08_REPORT.md.
- [x] V0.7.5 convergence: lots A, B (furniture + 3 species), C (catalogue), D (buildings compared, not adopted), E (conversations, train reaction), G (bray/crow, footsteps), H (lighting board), I (inventory re-run), J (device hints, software only), K (perf re-run), L (exe autoplay), M (mp4). Open: owner face choice, physical pad test, mix by ear, saloon 1 % low at 36 NPC (BUGS #26), V2 wall pieces one by one + stairs test, low/high/ultra perf, lot F polish, licence confirmation. See docs/V075_REPORT.md.
- [x] Repair settings layering and scrolling, and balance and verify audio routing.
- [x] Build and export one redesigned 3D model for review. The horse pilot is playable in the stable.
- [x] Review all 165 3D models and record the results in [the asset review](docs/asset-review/README.md).
**V0.4.0 roadmap:** Lots A-E done (forge, saloon, characters, town sim, day/night, catalogue/shops). Remaining: Lot F (town map UI with V11 markers, inventory view, icon loader, more GPT use, auto ASSET_INVENTORY), Lot G (full-day test, perf doc, video, exe).
**Open-town brief (v0.3.0): P0/P1 done** (all buildings open, trimesh collisions, interiors per trade, kit of 40 models, navmesh tests). Remaining in order:
- P3 townsfolk: owners at their work spot during opening hours, visitors walking between buildings, station arrivals, animals; evolving sun and night lights.
- P4: `SaloonWorld.next_train_text()`, town map UI (`open_map()`, V11 map), general-store catalogue (`open_shop()`, fictional items, saloon decoration).
- P2: portraits (V6) in dialogues, loading screen art (V12), saloon interior brought to the new town quality.
- P5: shadows/instancing pass for the ~2000-draw street views; docs/PERFORMANCE.md; provenance registry (docs/ASSET_PROVENANCE.md).
0. **Town remodel: done (v0.2.0).** Still open: the owner must confirm the Sketchfab licences (REF_MODELS.md); the saloon interior and characters still use the procedural kit; GPT buttons and panels for a UI restyle (GPT_ASSETS.md).
1. **Owner playtest** of the vertical slice (one full day), with feedback on pacing, difficulty and readability.
2. Customer avoidance (NavigationAgent3D avoidance or a simple separation force) so queues don't overlap.
3. Phase 4: staff system (data Resource, hiring board UI, waiter auto-serve and cleaner automation first).
4. Entrance control: registry book and wanted posters with fictional names; the player can refuse entry.
5. Mini-game framework (countdown, score, win condition, result screen, rematch) plus a first duel: a reflex "draw" with cork guns.
6. Cellar (basement level and stairs) with abstract barrel maturation and a collection book.
7. Co-op spike: two local instances over ENet with host authority on `Game`.

## Backlog
- An interaction hint for first-time players (contextual arrows on the sign, kegs and ledger on day 1).
- Footstep variation per surface (sand vs wood).
- Menu: show customers in the background scene.
- Exe icon (rcedit) and a splash screen.
- Measure FPS at Low/Med/High on owner hardware plus a modest PC.
- [x] Lots 1-7, 12, 14 of the expansion brief (see CHANGELOG). Open: FX/audio, UI+gamepad, GPT assets triage, dominoes, perf sweep, human playtest.

- V4 candidate validates ceiling placement, camera selection, overlap refusal and undo/redo. Sync the committed contextual conversation changes and verify the consolidated build next.

- V4 checked 18 live character types, ten Forge cast pairs, 74 catalog entries, furnished save/load, and Windows lifecycle. The ten Forge building shells remain reserved after visual and interface review.
