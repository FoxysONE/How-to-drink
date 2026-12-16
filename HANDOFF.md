**Slots / demo / tips / curios / bonds / music / co-op V2 (2026-12-16, 4):** saves: `Game.slot`, `SLOTS`, `save_info`, `latest_slot`, `delete_save`; `Game.save_dir` is redirected by every test and capture that saves (keep doing it: tests delete slots). Demo: `Demo.over(day)` in the day report button, preset "Windows Demo" (feature `demo`), `HTD_DEMO=1` from source. Tips: `GuideTips.TIPS / due`, seen ids in `Game.tips`. Curiosities: `Curios.ITEMS` (design coordinates, reach checked in test_lot10), icons `ICON_ONLY='curio_*'` with tests/item_icon_bench.tscn. Stories: `Bonds` (data, `WARMTH`), strings BOND_<ID>_*, state `Game.bonds`. Music: tools/audio/generate_music.py (`--tuning` measures the guitar), `AudioDirector.score_for / _in_danger`. Co-op: `StoryMirror` (host people on the client; `host_only` decides which), `Net.relay_note`, `Customer.resolve_incident` on a puppet sends the choice, `Game._layout_hold` keeps a guest's furniture edit from being undone by a late state.

**Weed garden (2026-12-15, 7):** state in `Game` (`garden` per-bed dicts, `weed_wet`, `weed`, `WEED_STRAINS`, `garden_plant / water / harvest / roll_joint / buy_seed`, `garden_overnight` from `next_day`, `sanitize_garden`; saved, in NET_KEYS, forwarded). `GardenYard` (scripts/world/garden_yard.gd) builds the yard on the "garden" upgrade and polls Game twice a second. Held items `seed_<strain>` and `water_bucket` (Player.make_item_visual). Joint = `Smoking.ITEMS.joint` with `high`; `Player.high` / `RED_EYES_FROM`; DrunkView `high` uniform; `CharacterVisual.set_red_eyes` (baked in vertex colours, re-merge); `Customer.get_stoned / _munchies`, `WEED_CHANCE`. Models tools/forge/families/garden.py + `joint` in tobacco.py. Capture `CAPTURE_ONLY=garden`.

**Art pass (2026-12-15, 6):** `assets/shaders/poster_post.gdshader` (canvas, layer -2, built by `DayNight._build_post`, driven by `_update_post`: `shimmer`, `horizon_y`, `time_s`). `DayNight.backlight(h, sun_e)` drives the contre-jour grade (ambient towards violet, `fog_sun_scatter`), sun boost and glowing dust. Streak clouds at the end of `warm_sky.gdshader` (azimuth noise crossfaded over two seams). `Settings.detect_quality / quality_for_adapter` only on a first launch.

**Sunset (2026-12-15, 5):** `assets/shaders/warm_sky.gdshader` draws the sun disc: radius `mix(0.03, 0.21, low*low)` rad where `low` = sun closeness to the horizon, HDR yellow core / orange rim (filmic tonemap white 2.6 washes plain 1.0 colours), cut by `d.y >= 0`. `DayNight.sun_dir` elevation = sin^1.6. Capture: `CAPTURE_SUNSET=<label>` in tests/capture.gd -> docs/look/<label>/.

**Skyline / Ultra / loading / inventory (2026-12-16, 2):** far ranges = `SaloonWorld.CANYON_RINGS` + models `canyon_range_a/b` (`_butte`, `_range` in canyon.py). Ultra surfaces = `Visuals.set_detail` (materials registered in `_register_detail`, maps from `tools/textures/make_detail.py`); ground = `GroundDetail`. `LoadingScreen.open / step / done`: `scenes/boot.tscn` is the main scene, `SaloonWorld._ready` calls step and done. Inventory = `InventoryPanel` (`entries(tab)` is pure). Co-op intro = `Net.first_morning` in `_welcome`. One icon only: `ICON_ONLY=darts` with tests/item_icon_bench.tscn.

**Co-op without opening a port (2026-12-16):** `Net.host` -> `open_router` (UPNP on a thread) -> `_router_done` sets `router_state` (trying / open / failed / cgnat) and `public_address`; `_close_router` removes the mapping (leave, quit). `GameUI._pause_address` shows it. `Net.upnp_enabled` is off in headless and capture runs; `tools/run_net_test.ps1 -Internet` turns it on against the real router.

**Train (2026-12-15, 4):** models in `tools/forge/families/vehicles.py` (`train_loco/car/goods/wheel`; `WINDOW_Y`, `BODY`, `DECK`, `FLOOR` must match `Train.SOLIDS / WINDOW_Y / STEP_Z`). `Train` now runs in `_physics_process`; cars get an `AnimatableBody3D` (sync_to_physics off: with it on, the body lagged and pushed riders back) and `Train._carry` moves the local player by the train's dx. `Train.ride_limit` drops a rider before `PLAY_MAX.x - RIDE_MARGIN`. Thirsty passengers: `Train.thirsty_for(day, slot, rep)` (seeded, same on every machine), `Train.WindowPassenger` (prompt / use / mark_served), co-op `Net.train_served`. Test tests/test_train.gd, capture `CAPTURE_ONLY=train` -> docs/look/train/. Slap: `Player._unhandled_input` left click + `Slap.target_in_reach()`; `Slap.swing` puts a hotbar tool away first.

**Finish list (2026-12-15, 3):** poker = `Gamble.poker_score / poker_compare / poker_return / dealer_discards` (pure, test_lot34) + `GambleTable` kind "poker" (`poker_deal`, `toggle_swap`, `poker_draw`); opened from `SaloonCellar.talk_regular`. Co-op thrown items: `Net.throw_item` -> `_throw_item` builds `Player.make_item_visual(item)` (shared with the held view). Mine: `Mine._roll` tweens the coal cart ("RollingCart") along `rail_path()`; save key "mine" = [mine_day, mine_taken]. Guns: `GunStock.draw_time / duel_model / raid_bonus`. Act II: `Story.ROSALIE_DAY`, `TownSim.plays_piano`, `Game.rosalie_playing`, events train_party / moustache. `TutorialArrow` (scripts/ui/tutorial_arrow.gd). Journal: `Journal._page/_step/_stamp`; portraits always `Portrait.texture_for` (live 3D). Captures: CAPTURE_ONLY=journal|confront|casino.

**Concept buildings (2026-12-13):** bank/barber/hotel/houses rebuilt from assets/concepts/ville/ (families bank.py, barber.py, hotel.py, houses.py). Old models town_bank / town_hotel / town_store stay in the repo, unused by those lots. Capture: `CAPTURE_ONLY=concepts2`.

**Tray glass to sweep (2026-12-14):** `ThrownItem.fragile` (set by Tray), lasting shards in `Stains.SHARDS_GROUP` with meta `stain_at`, pruned in `Stains._sync`; broom FX `sweep`. Test in tests/test_props.gd.

**Veiny forearm (2026-12-14):** `RideArm` (scripts/player/ride_arm.gd) on the camera, `Player._ride_arm.step(delta, RideArm.wants(p), horse._phase)`; pose by ELBOW / FIST / KNUCKLES constants, `TAN` tint. Model `ride_arm` in generate_assets.py. Capture `CAPTURE_ONLY=ride_arm`.

**Co-op V1 (2026-12-14, 3):** `Net` autoload (host authoritative ENet). Clients: `Game` mutators start with `if Net.forward(...)` (list `Net.FORWARDED`; a new mutator must be added there and get the guard), `Game._process` and saves are off, state comes from `Game.apply_net_state` (`Game.NET_KEYS`). Customers: the host names them (`Net.name_customer`) and announces them (`Net.customer_spawned`), clients build puppets (`Customer.puppet`, `net_snap` / `net_apply`). SaloonWorld on a client: no spawning, no day end, no staff, story disabled. Check with `tools/run_net_test.ps1` (two headless processes). Arrival on horseback: `Cutscene.play_intro` rides `world.horse` (`Horse.drive_speed`), then `Cutscene.ride_in`.

**Tobacco sales / blackout / ledger (2026-12-14, 2):** upgrade "tobacco" toggles the bar boxes (`SaloonWorld._apply_upgrades`). `Customer.smoke_want` is rolled in `deliver` (`roll_smoke`), sold in `sell_smoke` (prices in `Smoking.ITEMS`), smoked by `NpcSmoke` (head bone). `Blackout` (child of Player) owns the fall: Player's input and physics stop while `blackout.down`; co-op hook `Blackout.coop_partners` + `Player.get_prompt/interact(other)` (the interact ray does not hit layer 2 yet). `GameUI.open_ledger(tab)` builds `LedgerPanel`; `LedgerPanel.MODELS` maps upgrades to models (icons via tools/render_item_icons.ps1). `Showcase.stage` is the 3D preview (gunsmith + ledger).

**Tobacco / drunk view (2026-12-14):** `Smoking` is the held visual for "cigar" / "cigarette" (`Smoking.ITEMS`), `Player.drink()` calls `Smoking.puff`; `Player.puffs_left` survives hotbar switches. Bar boxes `Tobacco_<id>` (`SaloonWorld.TOBACCO`). `DrunkView` is a CanvasLayer (-1) screen shader on the Player, `DrunkView.strength(drunk)`. FX kind "exhale". Test tests/test_smoking.gd, capture `CAPTURE_ONLY=smoke`.

**Upstairs / co-op / blood (2026-12-14, 7):** `Player._step_up` skips walkable slopes (`floor_max_angle`). `Interiors._wall` cuts columns at every hole edge (stacked windows). `Net.slap` -> `_slap` RPC -> `Slap.hit` on the copy; `Game.mine_gold` is in `Net.FORWARDED` and `mine_day` / `mine_taken` are in `NET_KEYS`. `FX.blood(tree, pos, dir, amount)`; `FX.burst` takes a `dir`; a KINDS entry with `"quad"` is sized by its mesh and uses a flat colour. Capture `CAPTURE_ONLY=climb` walks both stairs.

**Free darts (2026-12-14):** `DartThrow` (scripts/interaction/dart_throw.gd), hotbar tool "darts" in `Hotbar.tools` (default order tray, broom, darts). `Dart.mask` (DartThrow.MASK = world | npc | TARGET_LAYER 64); `DartThrow.part_hit` picks mouth / head / body from the flight line's distance to `mouth_point` / `head_point` (head bone + offsets, like CustomerGlass.MOUTH); a stuck dart is reparented to a BoneAttachment3D on "head" (or the visual) and fades after STAY. Mouth hits share Slap's metas (`slap_hits`, `slap_at`) and call `Slap.knock_out`. `Hotbar.use_tool` lets darts take the click on people (`DartThrow.handles`). Co-op: `Net.dart` -> `_dart` RPC -> `DartThrow.remote_throw` (mask adds layer 2: can hit my Player -> `hit_me`); `RemotePlayer._hurtbox` on layer 7. Held tool visuals: Player rewrites `_held_visual.position.y` each frame, so pose a child. Test tests/test_dart_throw.gd, capture `CAPTURE_ONLY=dart_throw`.

**Slap (2026-12-14):** `Player.slap` (Slap, on the camera), input action "slap" (Settings, F). NPC state is metas on the body: `slap_hits`, `slap_at`, `slap_ko`; `Slap.knock_out` disables the body's physics process and tweens `visual.rotation.x` to PI/2, `KoStars` follows the head. Slappable: Customer, Resident, Staff only (`Slap.slappable`). Test tests/test_slap.gd, capture `CAPTURE_ONLY=slap`.

**Item icons / gunsmith catalogue (2026-12-14):** icons from models: `tools/render_item_icons.ps1` (bench `tests/item_icon_bench.gd`: list of pieces, pose via `_posed`, wide 352x200 for gunsmith goods, `zoom` for the broom head, `_outlined` rim). `Hotbar.item_icon(id)` looks for assets/ui/items/<id>.png. `GunsmithShop.build(ui, box, again, tab)`: cards `Card_<id>`, `Detail` panel with a `Preview` SubViewport (`Turntable`), `Buy` button; `_sel` keeps the selection. New goods models in gunsmith.py (`gun_*`, `ammo_*`). Capture: `CAPTURE_ONLY=gunsmith` (shop_panel, _long, _ammo).

**Hotbar skin (2026-12-14):** `HotbarUI` draws each slot with a StyleBoxTexture of assets/ui/skin/hotbar_slot(_on).png; regenerate with `python tools/textures/make_hotbar_slot.py` (Pillow) from art_src/ui/hotbar_slot_source.png. Children of a turned node (e.g. `_piano`) take positions in the parent's space.

**Blocked walks (2026-12-14):** hall tables at x -1.55 / 1.75 (aisle centred on the door, tests aim at x 0.1); `SaloonCellar._prop` gives each solid prop its own StaticBody so PropReact moves the collider with it. Walk checks: test_lot9 `_walkways` / `_pushed_cellar_barrel`.

**Game feel lots 1-7 (2026-12-14):** Story.bank_outcome/inspection_report, scripts/world/inspection.gd, Lasso.slide_move/slip; Contact, Placing, PropReact (scripts/interaction/); SaloonLife + SituationGate, CardDuel (+card_duel_ui), DartsBanter; TalkView.camera_spot/interrupt_open; Surface, AmbienceZones (scripts/audio/); sfx generators tools/audio/sfx_world.py and generate_feel_sfx.py. Tests: test_lot1, test_feel, test_lot34, test_lot57. `SaloonLife.enabled = false` in the test runner. Next: lot 8 (art audit, 8 ending illustrations), lot 9 (playtest build, saves, PLAYTEST_CHECKLIST, 30-min route).

**Round 2 (2026-12-13):** Hotbar (scripts/player/hotbar.gd: `Hotbar.register_tool(id, name_key, visual, use)`), Broom, Stains + `Game.cleanliness()`, CustomerGlass, Darts/Dart (scripts/world/darts.gd), Lasso (scripts/interaction/lasso.gd, `Game.gear`, group `lasso_target` + `on_lassoed`), `Player.activity` locks movement, TalkView (scripts/ui/talk_view.gd; GameUI.open_dialogue & co. use it), town_map.gd rewritten, Snake, TumbleRoll, stove.py. Captures: CAPTURE_ONLY=props|throwing|dialogue|art. Tests: TEST_ONLY=a,b.

**Gunsmith / cellar / mine (2026-12-13):** scripts/world/gunsmith_interior.gd, scripts/ui/gunsmith_shop.gd, scripts/data/gun_stock.gd (`Game.buy_gun`, `Game.arsenal`); scripts/world/saloon_cellar.gd (`SaloonCellar.make`, HATCH rect, splits colliders under world.level); scripts/world/mine.gd (`Mine.build`, `Game.mine_gold`). Lots "gunsmith" before "mine" in Town.LOTS on purpose (design rects overlap, world rects do not; first match wins). Captures: CAPTURE_ONLY=gunsmith|cellar|mine.

**Drink / tray / dominoes / rope (2026-12-13):** `Player.drink()` / `drunk`, `Player.take_drink` / `carries` / `give` / `has_drink` (use these, not `held ==`, when serving), `Tray` (scripts/player/tray.gd), `SaloonWorld._tray_stand`, `_domino_table` (DOMINO_TABLE), `Horse.sync_rope` / `rail_point`. Input action `drink` (H + right click). Captures: `CAPTURE_ONLY=playtest1`.

**Owner playtest 1 (2026-12-13):** triage and status of the 35 notes in docs/PLAYTEST_1.md. New: `Game.autosave` / `session_live`, `Game.saloon_name` (+ `SaloonNamePanel`, facade board via `SaloonWorld._name_sign`), `Customer.closing_time`, `Player._step_up` (STEP_MAX), `ThrownItem` (drop key), `PriceBoard`, `FX.motes`, `SaloonWorld.BASE_TABLES` / `table_target()`, `Game.SFX_RANGE`, `Settings.DEFAULTS_REV`. Town counters need `GameUI` in group `"game_ui"`. Cutscenes now start clear: a scene that opens from black sets `_fade.color.a = 1.0` itself.

**Playtest build (2026-12-13):** `tools/export_playtest.ps1` -> builds/playtest/ (debug exe + checklist + LISEZMOI). Real-window check: `tests/playtest_check.tscn` (69 checks). Version 1.0.0-alpha.

**Game feel (2026-12-13):** `Game.serve_streak/streak_pitch` (customer.deliver), `Horse.ride_bob/_startle`, BARK_HORSE_1..4.

**UI mockups (2026-12-13):** `tests/ui_mockups.tscn` renders docs/ui_figma/13_map, 14_journal, 15_ending, 16_confrontation (+ _en). Refit plan and consistency notes at the end of docs/UI_DESIGN_SYSTEM.md. MOCK_* strings are mockup-only (keep them until the refit reuses or renames them).

**Money sinks (2026-12-13):** `Game.UPGRADES` rooms / brass_taps / icebox / homestead (`upgrade_lock`), `Game.BOOKINGS` + `book_event` (story.booked), `rooms_let/room_rent/prep_mult`, `SaloonUpstairs.sync_guests`. Sim: `SIM_BASELINE=1` for the old set; table in docs/ECONOMY.md.

**Horse (2026-12-13):** `Horse` + `Player.mount_horse/dismount`, `SaloonWorld._add_horse` (rails `Hitch_saloon`, `Hitch_stable`), `Game.horse` saved, layers 5/6 (CLAUDE.md). Next: horse tuning after playtest; stall service in the stable could feed/brush it.

**Town growth (2026-12-13):** `TownGrowth.SITES / EXTRAS / SETTLERS` (design coordinates through `Town.at`), `SaloonWorld.sync_growth()` (PREP + load), settlers use `TownSim.GATES[<site>]` as home. Replace `TownGrowth._cabin` with the house model when the concepts land.

**LOT 7 (2026-12-13):** `Telemetry` autoload (`scripts/autoload/telemetry.gd`, logger `telemetry_logger.gd`), `Settings.telemetry`; `DebugCommands.run(world, line)` (`scripts/debug/`), console added by SaloonWorld in debug builds; `Game.debug_ending` forces the confrontation (cleared by `fair_end`). Checklist: PLAYTEST_CHECKLIST.md.

**LOT 5 (2026-12-13):** nav probe `tests/nav_probe.tscn` (prints paths/widths per entrance; `NAV_PNG=path.png` raster). Fair and EndingMarks are children of `world.level` (NavigationRegion3D): anything with a StaticBody that NPCs must avoid belongs there, followed by `world.rebake()`.

**LOT 4 (2026-12-13):** free play in `Story` (ENDING_PERKS, ENDING_BIAS, town_growth, request_roll, GROWTH_*) and `Game` (`_free_play_morning`, `special_order` = event order or resident request, cached per day, `arrival_mult` shared by SaloonWorld spawn and `serve_capacity`). `story.growth` saved. Design and NG+ plan: docs/FREE_PLAY.md.

**P0 (2026-12-13):** goals in `Game.serve_goal` / `serve_capacity` / `earn_goal` (constants GOAL_SHARE, SEAT_TURN, RUSH_GAIN; `Game.seats` set in `SaloonWorld._add_table`). Notes: use `Game.notify_minor` for routine feedback, `Game.notify` for anything the player must not miss; `Game.begin_cutscene`/`end_cutscene` (Cutscene._ready/_exit_tree, ending screen) hold them.

**Slice 8 (2026-12-12):** see ALPHA_ROADMAP.md (audit, priorities, the 7 endings awaiting owner validation). Rules in `Story` (`fair_event`, `fair_date`, `ending`, ENDINGS, ELECTION_RETRY, AMENDS), state in `story.fair_day` / `election_retry` / `ending`, game side `Game.postpone_fair`, `fair_end`, `make_amends`, recount in `election_end`; scene in `StoryDirector.start_fair_finale` / `fair_done` / `holds_day_end`; UI `GameUI.open_ending`, post office and chapel buttons in `services.gd`. Playtest: `--force-event=fair`.

**North row redesigns (2026-12-12):** `town_general_store` (`general_store.py`), `town_post_office2` (`post_office.py`, extra facade words via the JSON `labels` key read by `Interiors._post_office`), `town_undertaker2` (`undertaker.py`, `vault` interior). Regenerate all: `blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models town_general_store gstore_jar_shelf gstore_counter gstore_scale gstore_banner gstore_rug gstore_back_doors gstore_apple_crate town_post_office2 post_telegraph post_mail_sack town_undertaker2 undertaker_casket undertaker_coffin_upright undertaker_skeleton undertaker_shelves undertaker_chandelier undertaker_drapes undertaker_chest undertaker_candles undertaker_table undertaker_cross`.

**Canyon country (2026-12-12):** scenery models from `tools/forge/families/canyon.py` (regenerate: `blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models canyon_mesa canyon_mesa_long canyon_butte canyon_spire canyon_arch canyon_range_a canyon_range_b`, then `tools/import.ps1`); placement tables `CANYON_MID` / `CANYON_NEAR` and the far ring in `SaloonWorld._build_canyons` (world coordinates, outside the play area, no collision).

**Town spacing (2026-12-12, branch `story/act1`):** coordinates in scripts are *design* positions on the old compact town; wrap new exterior positions in `Town.at()` (`Town.wx` / `wz` for single axes, `Town.rect` for zones, `Town.shift(lot)` for a lot's move). Lots are listed in `Town.LOTS` (design rects); add a lot when a new building or yard must stay rigid. Exterior constants became `static var` because they call `Town`. Old layout: `HTD_COMPACT_TOWN=1`. Compare: `CAPTURE_ONLY=town` -> docs/look/town/.

**Saloon exterior (2026-12-11):** `saloon_exterior` (`tools/forge/families/saloon_exterior.py`), placed by `SaloonWorld._build_saloon` like the old facade (origin, rot PI, Godot x = -Blender x). Its ground-floor holes copy SALOON_WINDOWS and the door: change both together. Step 2 done 2026-12-13: `SaloonUpstairs` (rooms in `SaloonUpstairs.ROOMS`, `STAIR_BLOCK`, `VOID`; old layouts fitted by `Game.fit_layout_to_upstairs`).

## 2026-12-15 (8) - Weed garden lot C

- Game: DOC_DAY, smell / joints_sold / weed_deal / amos_day / amos_report / doc_gift; smell_night, amos_due (static), amos_search, joint_sold (called by Customer on a joint sale), weed_answer, take_doc_gift. Saved as "weed_town", in NET_KEYS.
- GardenYard: _fences (child 0 fence, 1 palisade, 2 collision), _corn multimesh, doc / amos / vander Interactables shown by _process; talk_doc / talk_amos / talk_vander use TalkView.
- Upgrade "garden_hide" (2 levels); "garden" locked until day 3 (UPG_AFTER_DOC).
- Back door (2026-12-16): `SaloonWorld.BACK_DOOR_X / _SIZE / _CLEAR` (node "BackDoor", a SwingDoor.panel); the same hole is `BACK_DOOR` in tools/forge/families/saloon_exterior.py (Blender x = -Godot x). `BuildMode` and `Game.fit_layout_to_upstairs` keep it clear.
- Balance: constants in Game (SMELL_*, VANDER_CUT, REFUSED_ODDS) and `Customer.WEED_CHANCE` per level; after a change run tests/garden_balance.tscn headless (command in the script).
- Next: the owner plays the loop.

## World visibility by distance

- Floating world text uses `Visuals.fade_at_distance`. `Interiors.furnish` keeps room structure visible and applies the distance fade to furnishings. The `OmniLight3D` distance fade handles the interior lights.

## Windmill rotor

- Windmill rotor geometry is extracted by depth and radial distance around the axle in the `ROTOR` specification in `tools/refs/convert_refs.py`. Regenerate with `tools/generate_assets.ps1 town_windmill`.

**Hank (2026-12-11):** resident `hank` (Residents.ROSTER) works at the ranch stables; sociable 0.5 so he does not leave for lunch.

**Sheriff and ranch stables (2026-12-11):** `town_sheriff2` (`tools/forge/families/sheriff.py`, interior `Interiors._sheriff`, cage node `JailCage`) and `town_ranch_stables` (`tools/forge/families/ranch_stable.py`, kind `ranch_stable`, `Interiors._ranch_stable`). All four owner concepts (Gazette, stable, station, sheriff, ranch) are now in game.

**Dusty Spur station (2026-12-11):** `town_depot` from `tools/forge/families/station.py`, interior `Interiors._station`, clock hands driven in `Building._process`. Keep its back canopy before world z 34: the robbery platform (TrainRobbery.PLATFORM) is at z 34.6.

## Build-mode exit

- The build-mode layout shortcut exits in GameUI, then returns before the normal layout entry route.

**The stable (2026-12-11):** `town_stable` from `tools/forge/families/stable.py` (no mirror: seen from the street the viewer's left is +x), interior `Interiors._stable`. Remaining redesign candidates: ranch stables (`town_stables`), station, sheriff.

**The Dusty Creek Gazette (2026-12-11):** the offices lot now holds `town_gazette` (`tools/forge/families/gazette.py`; regenerate with `blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models town_gazette`, then `tools/import.ps1`). The builder lays parts out as seen from behind and mirrors the mesh in x at the end; its JSON writer mirrors too. Interior: `Interiors._offices` (facing the back wall, the viewer's right is -u). Remaining redesign candidates: stables, station, sheriff.

**Town buildings style pass (2026-12-11, branch `story/act1`):** town buildings go through `stylize` in `tools/refs/convert_refs.py` (colour tables `CITY_BASE` and `STYLE`; change a colour there and rerun `blender -b --factory-startup --python tools/refs/convert_refs.py -- <root> town_<name>` then `tools/import.ps1`). The windmill rotor is the `Rotor` node (`ROTOR` table, spun by `Building._process`). `hollow` options: `band` (walls under a roof overhang), `under_roof` (flat roof under the false front). Look: `CAPTURE_ONLY=buildings` -> docs/look/buildings/. Redesign candidates waiting for the owner: stables, station, sheriff (the offices became the Gazette).

## Saloon art pass

House drink meshes and accents are built in `scripts/world/house_drink.gd`. The timing of the first sip and side-eye is in `Customer`. The wall notice and the tornado floorboards follow the existing story state.

Preview from the project root in PowerShell. Use `CAPTURE_ONLY=blue_hour` for screenshots or run the playable setup below and press the Interact key on the seated traveler.

```powershell
$env:CAPTURE_ONLY = "blue_hour_play"
& .\tools\godot\Godot_v4.7.2-stable_win64_console.exe --path . res://tests/capture.tscn
Remove-Item Env:CAPTURE_ONLY
```

## Asset Integration V3

Worktree `How to drink - Asset Integration`, branch `asset-integration/v3`, Forge base `71211c0`, game base `d36c757`. The [V3 report](docs/forge-integration/V3.md) lists the 63 supported furniture IDs, staging and compile commands, shutdown changes, and pending coordination with the animal and TownSim work after this base. Preserve save IDs during rollback. No merge into master was performed.

## Asset Forge integration pilot

Three furniture models from Forge commit `71211c0` are active in the separate `asset-integration/v2` worktree. `HTD_LEGACY_FURNITURE=1` restores the legacy visuals. See [measurements, screenshots and next integration checks](docs/forge-integration/README.md).

**Warm environment look (2026-12-11):** default sky/light is `DayNight.WARM_KEYS` + `assets/shaders/warm_sky.gdshader`, toggle back with `HTD_LEGACY_LOOK=1`. Compare with `tools/capture_look.ps1 after` -> docs/look/board.jpg.

**RAW WESTERN UI (2026-12-11):** UITheme now skins every control with 9-slice textures from `assets/ui/skin` (regenerate: `python tools/ui/generate_ui_skin.py`). Mockups and design system: Figma "How to Drink - UI RAW WESTERN" + docs/ui_figma/. Next: per-screen layouts from the mockups.

# HANDOFF — read this first in a new session

**Slice 1 Act I (2026-12-11, branch `story/act1`):** story data/rules in `scripts/data/story.gd` (`Story`), state in `Game.story` (save v3), scenes in `scripts/world/story_director.gd` (`SaloonWorld.story`, `enabled` is off in tests except test_story_world), journal `scripts/ui/journal.gd` (key J). Owner playtest: new game; day 1 at last call the sheriff visits; day 2 a troublemaker comes early (try the duel, watch Cornelius); day 3 find Bessie on the bank porch and lasso her (journal shows 1/5); day 5 the inspector comes about 20 s after opening, wash the mugs in 60 s (or not, to see him faint); day 6 Ezra's loan appears in the journal and the bank. Judge: pace, text tone, whether 150 $ + 80/200/350 $ feels fair.

**Slice 2 (2026-12-11, branch `story/act1`):** random events now come from `Story.EVENT_TABLE` (GDD 5.3, one row per event group, columns acts I-IV + V/free; later slices add rows) through `Story.roll_event`, with catch-up (`story.help`) and the love-letter wedding in `Game.roll_event`. Comic events: gold rush (`SaloonWorld.gold_rush_out`), photographer and SEIZED tables / Bessie encores in `StoryDirector`, love letter in `Game.deliver_letter` + talk window. Ezra's plan is 150 $ + 150/450/900 $ (docs/ECONOMY.md). Owner playtest: miss the day-10 payment to see SEIZED tables, then pay at the bank; check Bessie on day 6; look at the HUD weekday; when a gold rush, photographer (stand still at 19:00) or love letter day comes up, try it; call the sheriff on a troublemaker several times.

**Slice 3 (2026-12-11, branch `story/act1`):** Monday raid in `scripts/world/raid.gd` (`Raid`, started by `StoryDirector.start_raid` when `Game.event == "raiders"`, which `Story.roll_event` returns on raid Mondays via `Story.raid_due`); money/poster through `Game.raid_won` / `Game.raid_lost` (`story.raids_won`); ambushes are an `ambush` flag on `Game.orders` (`Game.order_crate`, `_on_train`), bandits in `StoryDirector.sync_ambush`. **Force an event (debug builds only):** `tools\godot\Godot_v4.7.2-stable_win64_console.exe --path . -- --force-event=raiders` (any `Game.EVENTS` id; `--force-event=ambush` ambushes every post office order), then New game and open the saloon (the raid starts at 15:00 or when the doors open). Owner playtest: force a raid, try each counter (drink in hand on a raider, lasso a henchman, E on a street dog, Mortimer's menu: duel or sheriff), let one raid run out to see the till loss, look at Mortimer's poster on the saloon's east wall after a win; with `ambush`, order a crate at the post office, walk to the west end of the street and spot the bandits, and once ignore them.

**Slice 4 (2026-12-11, branch `story/act1`):** Dr Quackenbush's tonic: rules in `Story` (`Tonic` steps, `tonic_due`, `green_chance`, `tonic_closed_day`, `tonic_steps`), state changes in `Game.start_tonic` / `tonic_found` / `tonic_choice` / `_tonic_morning`, world scenes in `StoryDirector` (`sync_tonic`, guide, `inspect_crate`, `chase`), the offer in `GameUI.open_tonic`, green customers in `Customer` (`green`, `drain`, `cure`), the free dishwasher is the hidden `dishwasher` role in `Game.STAFF`. **Force it (debug builds):** `tools\godot\Godot_v4.7.2-stable_win64_console.exe --path . -- --force-event=tonic`, then New game: the quest starts on day 1. Owner playtest: open the saloon and spot green customers (captions, faster patience); talk to Nora; E on the green man by the saloon doors and follow him behind the stable (try falling behind once); E on the crate; once pick "Think it over", pull a sarsaparilla and come back to sabotage; on other saves try denounce (watch the chase) and accept (play 3 days to see the closed doors). Judge: readability of green customers, guide pace, 200 $ vs the penalty, chase length.

**Slice 5 (2026-12-11, branch `story/act1`):** the tornado: rules in `Story` (EVENT_TABLE row, day 14 in `ACTIVE` and first in `roll_event`, `tornado_damage`, `tornado_debris`, `debris_expired`), state in `Game.tornado_tomorrow` / `tornado_passed` / `take_debris` / `repair_table` (`story.tornado_day`, `debris`, `broken`), the scene in `scripts/world/tornado.gd` (`Tornado`: prep, passage, aftermath), debris and broken tables in `StoryDirector` (`start_tornado`, `sync_debris`, `sync_broken`), green sky = `DayNight.storm` + `STORM`. **Force it (debug builds):** `tools\godot\Godot_v4.7.2-stable_win64_console.exe --path . -- --force-event=tornado`, then New game: prep starts right after the intro. Owner playtest: nail 2-3 shutters, bring in some barrels, try once with Bessie loose and once tied; open the saloon during prep so customers are seated for the passage; stand in the street, then inside; afterwards repair a table, sell the piano and hand Ezra his tub. Judge: 120 s prep, funnel look, shake, 15 $ repairs.

**Tornado look (2026-12-11):** the funnel is `scripts/fx/tornado_fx.gd` (`TornadoFX`, code-built faceted meshes, no new .glb): rings + rim shells, cloud ceiling, puff MultiMesh, 16 pooled props, CPU mesh particles (counts in `PARTICLES`/`SHEET`/`RAIN`, scaled by `FX._scale()`), `strike()` lightning via `DayNight.flash`. `Tornado` sets `fx.intensity` and drives shake (`Player.tilt`), gusts (`SwingDoor.bang`), lamp sway (group `street_lamp`), slow-mo, and the new `_fly` trajectory. After the countdown it waits for `passage_ready` (seated customer / 25 s open / 120 s). Shots: `CAPTURE_ONLY=tornado`; clip: `CAPTURE_ONLY=tornado_movie` with `--write-movie` then tools/ffmpeg -> docs/look/tornado.mp4. Owner to judge: colour under the green sky, shake strength, the slow-mo beat.

**Slice 6 (2026-12-11, branch `story/act1`):** the robberies. Rules in `Story` (`MANDATORY` days 16 / 23, EVENT_TABLE rows, `train_passengers` / `passenger_caption` / `passenger_answer`, `bank_preps` / `bank_outcome`, `payment_due`, retry days in `roll_event`), state in `Game.accuse_passenger` / `train_robbery_won|lost` / `bank_serve` / `bank_prepare` / `bank_robbery_end` / `add_evidence` (`story.train_retry`, `loco_day`, `bank_*`, `poor_until`, `ghost_until`), scenes in `scripts/world/train_robbery.gd` (`TrainRobbery`, holds the clock with `Game.clock_hold`) and `scripts/world/bank_robbery.gd` (`BankRobbery`), started by `StoryDirector` (plus the locomotive in the churchyard, `sync_loco`); talk window `GameUI.open_passenger`, notebook `GameUI.open_notebook`, "Warn Amos" at the sheriff's counter. **Force them (debug builds):** `tools\godot\Godot_v4.7.2-stable_win64_console.exe --path . -- --force-event=train_robbery` (New game: the 08:30 train is the robbery train, about 40 s in) or `--force-event=bank_robbery` (New game: the Gentleman is at your bar from the first morning; 17:00 comes 30 s after you open). Shots: `CAPTURE_ONLY=robbery` (50-53). Owner playtest: on the platform talk to every lady, read the captions, accuse one real lady once, unmask the rest; on another try let the timer run out and check the locomotive by the church the next morning; for the bank serve 3 drinks, read the notebook, then try each path on separate saves (traps only, flour only, nothing, a duel at the bank door, Amos warned). Judge: tell readability, 90 s, the morning pace for 3 drinks, the 17:00 sequence, bounties.

**Slice 7 (2026-12-11, branch `story/act1`):** the Nation, Vandermolen, sabotages, election. Rules in `Story` (`MANDATORY` + `MANDATORY_EVENT` days 18 / 25, EVENT_TABLE rows `sabotage` and `nation_market`, `NEGOTIATION` / `negotiation_score`, `RETRIES`, `vander_met`, `sabotage_kind`, `election_won`), state in `Game.nation_result` / `nation_gift` / `vandermolen_choice` / `counter_sabotage` / `pay_fake_fine` / `hire_piano_duel` / `leak_tick` / `special_evening` / `election_end` and `Game.votes` (flags `nation_allied`, `nation_chased`, `vander_refused`, `vander_sold` = the "Sold!" ending for slice 8, `election_won` / `election_lost`; keys `nation_retry`, `vander_day`), scenes `Delegation`, `Vandermolen`, `Sabotage` started by `StoryDirector.sync_act4`, windows in `GameUI` (`open_negotiation`, `open_vandermolen`, `open_fake_inspector`, `open_piano_duel`, `open_special_evening`). **Force them (debug builds), then New game:** `tools\godot\Godot_v4.7.2-stable_win64_console.exe --path . -- --force-event=delegation` (barricade at once, the envoys at 9:00), `--force-event=nation_market`, `--force-event=vandermolen` (he walks in when you open), `--force-event=sabotage` (today's kind) or `--force-event=sabotage=rats|inspector|brass|leak|price_war`, `--force-event=election` (open and serve; the result at last call). Shots: `CAPTURE_ONLY=act4` (54-59). Owner playtest: on the delegation day look at the street barricade and the chairless tables, talk to Aiyana and try a bad negotiation on another save (and the "listen to Vandermolen" button) to see the retry market day; refuse Vandermolen, then force each sabotage and try its counter; on the election day serve fast and watch the tally. Judge: tone of the Nation scene (dignified, joke on the settlers), negotiation difficulty, sabotage pressure, the election margin.

**Game script (2026-12-11):** docs/GAME_SCRIPT.md is the official design doc. Lot 0 audit and slice 1 plan: docs/AUDIT_LOT0.md.

**Owner sounds, duels, intro (2026-12-11):** owner files in assets/sound (SOUND.md) -> `tools/audio/import_owner_sounds.py` -> assets/audio. Cutscenes: `Cutscene` (camera, bars, captions, skip; `play_intro`, triggered by `Game.intro_pending` from the menu's New game) and `Duel` (extends Cutscene, started from the incident modal, result via `Customer.resolve_incident("duel_won"/"duel_lost")`). Weapons/clouds: `tools/refs/convert_refs.py` entries `weapon_*`, `sky_cloud_*`. Bench: `tools/cutscene_bench.ps1`.

**Townsfolk in the D style (2026-12-11, branch `characters-ugly-proto`):** the owner validated prototype D; generator `tools/forge/families/townsfolk.py` (parts, AO bake, animations), part names in `Archetypes.roll`, FaceRig wired in `CharacterVisual` (FACE per pose, blink, FACE_RANGE). Animation sheet: `blender -b --factory-startup --python tools/forge/render_anims.py -- <root> [out.png] [actions...]`. Prototype boards: docs/characters_proto/. The legacy generator is `characters.townsfolk_legacy` (unregistered).

**Characters restyled (2026-12-10):** deadpan absurd look (thumb head, bulging pin-pupil eyes, teeth grimace, adult body, mottled facets) in `tools/forge/families/characters.py` (`_head_sections`, `_head`, `_mottle`). The owner rejected the chibi version as childish: keep adult proportions. Bench: `tools/capture_cast.ps1 <tag>` (pose row included). Awaiting owner approval.

**V0.8 gameplay & immersion (2026-12-10):** report and human checklist in [docs/V08_REPORT.md](docs/V08_REPORT.md).
- Staff: `scripts/npc/staff.gd` and `Game.STAFF` / `hire` / `wages`.
- Events: `Game.EVENTS` / `roll_event` / `event_mult`. Rushes: `Game.RUSHES` / `is_rush`.
- Summary causes: `Game.day_insights`. Relations: `Residents.RELATIONS` (strings `REL_<a>_<b>_<n>_A/B`).
- Feel constants are at the top of `player.gd`.
- Codex v4 is merged; coordination is in docs/forge-integration/COORDINATION.md.
- Tests: 416 passed.

**V0.7.5 convergence (2026-12-10):** report and human checklist in [docs/V075_REPORT.md](docs/V075_REPORT.md). Codex Asset Forge V2 was audited, not merged: 39 furniture pieces (`assets/models/forge2/`, vertex colours via `Visuals.texture()`), rooster/donkey/rabbit kept; buildings and characters not adopted (boards in docs/compare/v075/). Catalogue data: `scripts/data/furniture.gd` (category, unlock level). Exe play-through: `tools/autoplay_exe.ps1` (`scripts/debug/autoplay.gd`, `-- --autoplay`). Portable FFmpeg in `tools/ffmpeg/` (gitignored, re-download per the report). Tests 340 passed.

**V0.7 quality update (2026-12-10):** full report and human checklist in [docs/V07_REPORT.md](docs/V07_REPORT.md). UI design system in `scripts/ui/ui_theme.gd` (docs/UI_DESIGN_SYSTEM.md); characters are one vertex-coloured surface; townsfolk/animals rebuilt (forge `Part.loft`); per-file GPT inventory with 7 statuses (`python tools/refs/assets_report.py`). Tests 322 passed. Keep static vars free of runtime engine resources (shutdown crash class).

**Last update:** 2026-12-10 · **Roadmap:** V0.4.0 "Living Town, Asset Forge & Gameplay Expansion"
**Settings and audio:** Settings is a scrollable modal in both menus. Audio categories mute at zero, and train, wind and bell use their category buses. Rebuilt and smoke-tested the local Windows executable.

**Horse pilot:** `assets/models/horse.glb` now uses a 988-triangle sculpted silhouette. [Studio render](docs/compare/horse-pilot-studio.jpg) and [stable capture](docs/compare/horse-pilot-stable.jpg). The local Windows build includes the pilot and exited cleanly after the smoke run.

**3D review:** All 165 GLBs rendered and checked. 27 models regenerated. See [the asset review](docs/asset-review/README.md). Godot imports all 165 models and the latest asset validation run reported 270 passing tests.

**Done and committed:** Lots A (forge/perf), B (saloon), C (characters, town sim, animals, train, dialogues), D (day/night, ambience), E (catalogue, economy, shops, save v2). **Tests: 209 passed.**
**Lot F partial, committed:** `scripts/ui/town_map.gd` (town plan, key M), inventory panel (`Services.open(ui, "inventory")`, key I), V11 marker PNGs in `assets/ui/map/`.
Fixed: V11 markers were white boxes with `draw_texture_rect`; the map now uses TextureRect nodes. Exe rebuilt and smoke-tested (starts, exit 0).

## Remaining roadmap (in order)
- **Lot F:** finish and verify the map + inventory (captures 27_inventory, 28_map); centralised icon loader (one `Icons.get(path)` cache instead of scattered `load()`); use more GPT packs (V7 particles for pouring/serving, V8 mini-games, V9 ranks/skills/rarity/medals/saloon_levels for progression UI, V12 screens for menu/loading, V10 materials); generate missing 3D meshes from 2D refs (V4 furniture/buildings); extend `tools/refs/inventory_gpt.py` so `docs/ASSET_INVENTORY.csv` regenerates automatically (used / reference / unused) and run it.
- **Audio:** wired now: footsteps by surface, animal voices, shop bell, pour, glass clink. Still unused: cork_pop, thud, paper.
- **Gameplay polish:** barber/undertaker/stable have no counter UI yet (utility only); sheriff missions; progression persistence beyond the economy (ranks, achievements); customers should reserve stock; train wheels do not rotate; bar menu counter has no visible prop/sign.
- **Lot G:** full-day automated playthrough test, per-building check, representative perf measurements into `docs/PERFORMANCE.md`, captures + gameplay video (Godot `--write-movie` if feasible), optimisation (merge static wall meshes, LOD, MultiMesh), `tools/export.ps1` to rebuild `builds/windows/HowToDrink.exe` and verify it starts, final report in French (playable features, perf, integrated assets, generated models, limitations).

## Architecture quick map (new in 0.4.0)
- `scripts/autoload/game.gd`: clock (`hour()`, `forced_hour`), economy (stock, pantry, bank, orders, parcels), save v2.
- `scripts/data/catalog.gd`: 43 drinks, ingredients, glasses. `scripts/data/residents.gd` + `archetypes.gd`: townsfolk data.
- `scripts/world/town_sim.gd`, `npc/resident.gd`, `npc/animal.gd`, `world/train.gd`, `world/day_night.gd`.
- `scripts/ui/services.gd`: all counter UIs (store, bank, post, station, hotel, sheriff, church, bar, inventory). `ui/town_map.gd`: map.
- Strings: `localization/strings.csv` (append with the idempotent `tools/data/strings_*.py` or directly; reimport after editing). Escape `%` as `%%` in format strings.
- Capture: `tools/capture.ps1` -> `docs/screenshots/`; only lines starting with SHOT/PERF/ERROR are printed.

---

(Older notes from v0.2.0 follow.)

## State in one paragraph
A playable Windows build exists (`builds/windows/HowToDrink.exe`, rebuild with `tools/export.ps1`).
One full day works end to end: flip the sign, customers walk in on the navmesh, sit and order one of
3 fictional drinks, you serve them from the kegs, they pay and tip, they leave dirty mugs that you wash,
a daily troublemaker triggers a 3-option dialogue, the ledger sells 4 upgrades, and last call leads to
the report and an autosave. Main menu, settings (rebinding, FR/EN), pause and save/load all work.
116 headless tests pass (v0.3.0).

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

## 2026-12-10 — v0.3.0: open town
- Every town building is a `Building` (`scripts/world/building.gd`): trimesh collider, door, porch steps/ramps and windows from the JSON sidecar written by `convert_refs.py` (`ACCESS` table: height, floors, body, floor, ramp_in, drop).
- Interiors are furnished in `scripts/world/interiors.gd` (one function per trade, `STYLE` table, helpers `put`, `usable`, `visit`, `owner_at`). Visit spots (`b.spots`) and the owner spot (`b.work_spot`) are ready for townsfolk.
- Debug tip: when a building is unreachable, probe the navmesh along the door axis (path between consecutive points) and ray-cast the doorway; `test_buildings` already checks both.
- GPT inventory: `python tools/refs/inventory_gpt.py` → `docs/ASSET_INVENTORY.csv`.

## 2026-12-10 — content expansion state
Done: train wheels, stock reservation, trades, progression, game feel, darts+memory, saloon layout (key B), first-day guide, contextual dialogue, full-day test, exe rebuilt. See CHANGELOG and docs/AUDIT.md.
Open: dominoes/other activities, FX system (V7 particles), music/ambience beyond piano, UI redesign + gamepad, 506 undecided GPT assets (inventory CSV not regenerated), NPC-density perf sweep, human playtest, licence confirmation.

## V0.6 state (2026-12-10)
Read docs/AUDIT_V06.md first, then BUILD_MODE.md, AUDIO_VFX.md, GRAPHICS.md, PERFORMANCE.md (lab), ASSET_PIPELINE.md. Tools added: perf_lab.ps1, demo.ps1, smoke_exe.ps1 (use it: it prints the real exit code), tools/refs/assets_report.py. Build mode replaced the fixed layout slots (V0.5 saves migrate in Game.from_dict). Keep static vars free of engine resources created at runtime (shutdown crash class).
## Next priority
P3 townsfolk (TASKS.md), then TASKS.md #1: owner playtest, then customer avoidance, then phase 4 (staff).

- V4 candidate continues in the independent integration worktree. The first merge from Claude preserves all three Forge animals and the historical building identities.

- Final V4 candidate includes all committed upstream work through `a5abbd6` on the integration worktree. See [the V4 report](docs/forge-integration/V4.md) for asset selections, performance, Windows build validation and the human checklist. Preserve the historical building and character setups when applying the convergence commits.

- 2026-12-12 chapel: `tools/forge/families/church.py` builds `town_church2` (+ JSON with `vault: true`, windows `glass: false`) and the `church_*` props; `Interiors._church` furnishes it; `CAPTURE_ONLY=church` shoots it. Masonry courses sit on a 0.35 m grid (`ROW`): keep window sills / arch tops on it (`snap_up`).

**Cellar casino (2026-12-14, 6):** rules in `Gamble` (scripts/data/gamble.gd, returns per dollar staked, stake included). In-world UI in `GambleTable.open(ui, cellar, "dice" | "roulette" | "blackjack")` (scripts/ui/gamble_table.gd): an adopt_modal root with its own Camera3D (`_view()`), props under a "GambleProps" node in the cellar, freed on leave. Money is `Game.gamble(delta)` (in `Net.FORWARDED`), taken at the bet and paid at once; the animation only shows it. Cellar spots: `SaloonCellar.DICE_BARREL` (Sam "DicePlayer", "DiceSpot"), `ROULETTE` ("RouletteWheel" from `GambleTable.make_wheel`, "Croupier", "RouletteSpot"), `DEALER_SEAT` 3 ("CardTable/CardDealer"), "CardSeat" opens blackjack. `SaloonCellar.seat_dir(i)` gives the chair directions. Captures: `CAPTURE_ONLY=casino` (tests/capture_casino.gd).

**Iduna (2026-12-15):** resident `adaeze` (arch `iduna_sister`, job "iduna" with `post: "church"`): `TownSim._go_work` sends a resident with `post` to a street spot beside that building's door (2.2 m right of `entrance(false)`), facing away from it, STAND pose. Parts `Hat_Headband`, `Acc_Collar` in tools/forge/families/townsfolk.py. `Archetypes` entries may carry `skin`.

**Iduna recruitment (2026-12-15, 2):** story flags `iduna_quest`, `iduna_m_<resident id>`, `iduna_done`; `Game.IDUNA_MEN` (3), `IDUNA_REWARD` (30); talk options in `GameUI._iduna_options`. Methods in `Net.FORWARDED`.
