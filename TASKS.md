## Owner request (2026-12-16, 4): "implement everything you can"

- [x] Save slots, credits, demo, tips, curiosities, regulars' stories, music, economy over 60 days, co-op V2, store texts and shots.
- [x] Found already done while checking: Fair finale (train, trough, Governor), town growth in free play, train passengers who come for a drink.
- [ ] Owner: full campaign by hand; listen to the music; co-op on two PCs; licences; Steamworks account; trailer.
- [ ] GodotSteam (lobbies, invites, achievements): needs the App ID and the owner's go-ahead to install it.
- [ ] Co-op, still on the host's screen only: cutscenes, story talks, duels, the tornado's funnel and event props. Notes arrive in the host's language.
- [ ] Owner decision: what to spend money on after the Fair (about 9 000 to 20 000 $ idle by day 60 in the simulator).

## Owner request (2026-12-16, 2): loading, Ultra detail, co-op intro, horizon walls, inventory

- [x] All five done.
- [ ] Owner: judge Ultra in motion, the new skyline at sunset, the inventory with a full saloon.

## Owner request (2026-12-16): co-op without opening ports

- [x] UPnP on hosting, address in the pause menu, clear failure messages, real-router check (`tools/run_net_test.ps1 -Internet`).
- [ ] Owner: one session with a friend on another connection, with a fresh build for both.
- [ ] Relay for homes where UPnP cannot work (Steam lobbies, see Co-op V2; needs the Steamworks account).

## Owner request (2026-12-15, 7): beuh / weed, plantations behind the saloon

Decisions: legal 1870 "remedy" with pressure from the mayor and Amos; the player smokes (red eyes when it's a lot); names "beuh" and "weed".
- [x] Lot A: the yard, strains, plant / water / grow / harvest / dry / roll, save, co-op, models (tools/forge/families/garden.py).
- [x] Lot B: joints smoked (high, red eyes) and sold (stoned customers: red eyes, calm, munchies).
- [x] Lot C: Doc Hempley (day 3), the Smell gauge, Amos's searches, palisade and corn, Vandermolen's cut.
- [x] Garden: a back door from the saloon to the yard, Doc Hempley in reach, numbers measured and retuned, co-op gift and mayor's answer in the net test.
- [ ] Owner: playtest the loop (is 2-4 days of watering fun, prices, how often customers ask).

## Owner request (2026-12-15, 6): apply the 5 art-direction ideas, Ultra by default with a graphics card

- [x] Sun down the Main Street axis; contre-jour grade; streak clouds; poster grade (posterize, vignette, grain); heat haze and glowing dust.
- [x] First-launch quality from the GPU type (`Settings.detect_quality`).
- [ ] Owner: judge in motion (heat haze strength, grain amount, posterize) and on a laptop with an integrated GPU.

## Owner request (2026-12-15, 5): art direction, a sun that really sets

- [x] Big sunset sun (reference: poster western sun over the street), cut by the horizon and the mesas, lingering low.
- [ ] Owner: look at it in game around 17:00-18:30 and say if the size / colour are right.
- [ ] Next art-direction ideas to pick from (owner's choice).

## Owner request (2026-12-15, 4): slap on left click, remodel the train and give it a use

- [x] Left click with the empty hand on a person slaps; F puts a tool away and slaps.
- [x] New train models (loco, coaches, boxcar, wheels) in tools/forge/families/vehicles.py.
- [x] Ride the train (solid cars, side steps, jump off at the town limit); thirsty passengers in the windows pay double.
- [ ] Owner: try it in game with friends (are double prices worth the walk to the station, is the ride fun, window reach).
- [ ] Ideas not done: a prompt hint "left click: slap" on people; ride to another place (the line leaves the play area); passengers who get off and come to the saloon after being served.

## "Finish everything" (2026-12-15, 3)

- [x] Iduna quest in the journal; bought guns useful (duel draw time, raid time); glass shards in the inspection; thrown items picked up again and synced in co-op; co-op slaps on townsfolk and staff.
- [x] Act II: Rosalie arrives day 4 and plays the piano in the evening (patience bonus), Sunday train party (day 6), moustache contest (double price for moustaches).
- [x] Tutorial arrow over the keg / sign / first ordering customer; exe icon (export checked).
- [x] Journal and confrontation refits from the mockups; portraits always from the 3D look.
- [x] Real poker (five-card draw against the dealer); a rolling mine cart; mine vein count saved.
- [ ] Owner: playtest all of the above, then merge story/act1.

## Owner request (2026-12-15, 2): pink bun and a funny quest with Adaeze

- [x] Bun in dark pink bordeaux.
- [x] Quest "Iduna's recruitment": 3 men told they are chosen, Adaeze refuses them, $30 reward (test in test_dialogue).
- [ ] Owner: play it through (are 3 men the right number, is $30 right, are the lines funny in French).
- [ ] Ideas not done: the chosen men really walk to the church and get turned away in front of the player; a quest journal entry.

## Owner request (2026-12-15): a woman of Iduna beside the church

- [x] Sister Adaeze at her post beside the church door, 08:00-18:00, own look and lines (`CAPTURE_ONLY=iduna` -> docs/look/iduna/).
- [ ] Owner: check the look in game (headband reads like a small cap from the front?) and the name / lines.
- [ ] Ideas not done: Iduna lore or quests, a reaction from Reverend Ambrose, a portrait for the talk view.

## Owner request (2026-12-14): dropping things on the floor

- [x] Drop key on the tray: one glass at a time, an empty tray is put away (tests/test_props.gd `_drop_from_tray`).
- [ ] Owner: try it in game (throwing speed, the "poured" note on each glass).
- [x] Picking up a thrown item from the floor; thrown items fly on every co-op machine (2026-12-15, 3).

## Owner request (2026-12-14): co-op check, upper floors, blood

- [x] Co-op: net bench passes; slap and mine nugget now synced (new checks in tests/net_bench_run.gd).
- [x] Saloon and hotel upstairs walked by a real player (`CAPTURE_ONLY=climb`): stair hop fixed, hotel windows reopened, lobby ceiling.
- [x] Blood particles on darts, slaps and the duel.
- [ ] Owner: climb both stairs in game and say if anything still looks wrong (give a screenshot or the spot).
- [ ] Owner: is the blood amount right (it is quite generous on a slap)? A fade-out needs the vertex-colour issue below solved.
- [x] Slaps on townsfolk and staff synced in co-op (2026-12-15, 3).
- [ ] Not done: blood stains on the floor.

## Owner request (2026-12-14): a real casino downstairs

- [x] Sam the dice player in the cellar (replaces the Memory chair), real-money bets with ALL IN at any time.
- [x] Roulette with a croupier: red / black / green, even / odd, halves, single number.
- [x] Blackjack in 3D at the felt with the regulars and a dealer, short hands.
- [ ] Owner: try it (camera framing at each table, pacing of the dice / 4 s spin / deal, payouts). Decide whether gambling needs a limit or a house edge beyond the zero.
- [ ] Ideas not done: several roulette bets at once, double down / split at blackjack, co-op players at the same table.

## Owner request (2026-12-14): darts in my mates' and customers' mouths

- [x] Free darts as a hotbar tool, thrown anywhere, mouth / head / body hits on people and co-op partners, KO after 3 in the mouth, co-op sync.
- [ ] Owner: try it in game (aim feel, 14 m/s speed, 0.33 s between throws, 3 mouth hits to KO); co-op on two PCs.
- [ ] Item icon for the darts slot (tools/render_item_icons.ps1 bench), a select sound.

## Owner request (2026-12-14): tobacco, getting drunk

- [x] Cigars and cigarettes to take at the bar and smoke.
- [x] Drunkenness you can see (swimming double view, hiccups), slower to wear off.
- [x] Owner decisions: tobacco is an upgrade sold to customers; dead drunk = passing out (mouth-to-mouth in co-op); slapping customers costs nothing.
- [x] Ledger redone as a catalogue.
- [x] Co-op V1 (Net, CoopPanel, RemotePlayer, puppet customers, mouth-to-mouth).
- [x] New game starts on horseback.
- [ ] Co-op V2: story events and cutscenes for everyone, staff and troublemakers synced, build mode, shared residents, Steam lobbies (GodotSteam, needs the owner's Steamworks account).
- [ ] Owner: play a real co-op session on two PCs (LAN), and over the internet with port 24565 open.
- [ ] Owner: judge tobacco prices (8 / 4 $), the 40 % ask rate, the 9 s blackout.

## Owner request (2026-12-14): the slap

- [x] Slap people with the empty hand; knocked out with stars after 3 in a row, up again after a few seconds.
- [ ] Owner: try it (hit count, KO time, hand size, sounds); decide if slapping customers should cost reputation or calm a troublemaker.

## Owner request (2026-12-14): hotbar icons, gunsmith GUI

- [x] An icon for every hotbar item (rendered from the models).
- [x] Gunsmith panel redone: cards with icons, 3D preview, tabs.
- [ ] Owner: judge the new panel and icons in game.

## Owner playtest (2026-12-14, round 2)

- [x] Remove the stool at the saloon entrance (piano stool offset bug).
- [x] Hotbar slots with the owner's parchment texture.
- [x] Cellar barrel off the stair.
- [ ] Owner: check the hotbar readability and the cellar walk in game.

## Owner requests (2026-12-14)

- [x] Veiny forearm gripping the reins at a gallop (meme).
- [ ] Owner: judge the forearm in game (size, pose, swing timing).
- [x] Glasses off the tray break and must be swept (shards stay until then); broom dust instead of beer icons.

## Owner playtest 1 (2026-12-13), full list in docs/PLAYTEST_1.md

- [x] Lot A: counters, black screen and closing, saves, step-up, Ultra default, doors (sound and models), wash tub, balcony bench.
- [x] First saloon items: wallpaper, price board, saloon name, more tables, throw physics, street dust motes.
- [ ] Saloon: bunting bug, design defects and boarded windows (needs captures), drinking, hotbar and tray, glasses and sip animation, stains and broom, 3D darts.
- [ ] World: church arch, map refit, dialogue in the world (no window), stove and tumbleweed models.
- [x] Owner answers (2026-12-13): dominoes at a real table vs a seated opponent, a visible rope for the hitched horse, drinking with drunkenness, an endless tray that sways; concept sheets for gunsmith (lots of guns: room), cellar + secret game room, mine.
- [x] Dominoes table, hitch rope, drinking, tray.
- [x] Gunsmith, saloon cellar + secret card room, mine (from the owner's sheets).
- [x] Round 2: hotbar, broom/stains, sipping, darts, lasso, in-world talk, map, bunting/saloon fixes, arch, stove, tumbleweed, snakes.
- [x] Follow-ups (2026-12-15, 3): glass shards in the day-5 inspection (stains were already there); led animals already slide along walls; old 2D DartsGame deleted; test_raid_world till check passes again; bought guns draw faster in duels and add raid time; real poker in the card room; a rolling mine cart; mine vein count saved.
- [ ] Furniture icon for the new stove.
- [ ] New content after the go: gunsmith, lasso with physics, coloured snakes, liquor cellar, mine.

## Alpha 1.0 finalisation (2026-12-13)

- [x] Saloon upstairs, option A (stair, gallery, rooms, owner's room, balcony, layout fitting).
- [x] Visible town growth (cabins, fences, outbuildings, settlers) on the five steps.
- [x] Rideable horse v1 (mount, three gaits, doorway blocks, rails at the saloon and the stable, saved).
- [x] Money sinks with a use (rooms to let, brass taps, icebox, booked evenings, homestead fund) + sim before/after.
- [x] UI mockups: map, journal, ending, confrontation (docs/ui_figma/13-16) + consistency review.
- [x] Game feel: serve streak, riding bob and dust, residents shout at galloping horses.
- [x] Playtest build (`tools/export_playtest.ps1`) and real-window check (69/69).
- [x] Bank, barber, hotel, six houses rebuilt from the concept sheets; growth cabins swapped.
- [ ] Owner: judge the new buildings in game (proportions of the hotel, sign colours).
- [x] UI refit of map, journal, ending, confrontation from the mockups (journal and confrontation 2026-12-15).
- [x] Recompose the ending pictures (done in 8e18586, 2026-12-14).
- [ ] Owner: first human playtest with builds/playtest/ and PLAYTEST_CHECKLIST.md; send the exported report.

## LOT 7 playtest prep (2026-12-13)

- [x] Local opt-in telemetry + report export, debug console, PLAYTEST_CHECKLIST.md, difficulty study.
- [ ] Owner: first playtest with the checklist, send the exported report.

## LOT 6 art (2026-12-13)

- [x] Inventory from code: remaining old models bank, barber, hotel; no houses; UI mockups missing for map, journal, ending, confrontation (docs/LOT6_ART_PLAN.md).
- [ ] Owner: drop the concept sheets for bank, barber, hotel, houses in assets/concepts/ville/.
- [ ] Owner: pick the saloon upstairs option (A interior stair + gallery, recommended / B exterior stair).

## LOT 5 circulation (2026-12-13)

- [x] Navmesh audit of all routes, Fair and ending-mark obstacles baked, captures.
- [ ] Owner: walk saloon -> ranch / stable / station / church and judge the distances. Horse riding does not exist yet (design decision if wanted).

## LOT 4 free play (2026-12-13)

- [x] Ending perks, ending-flavoured events, residents' requests, town growth, long-run achievements, retries stopped after the ending. NG+ studied (docs/FREE_PLAY.md).
- [ ] Owner: play 10+ free-play days and judge whether the requests and perks feel worth it.
- [ ] Later: visible town growth (houses, residents), secrets/rare collectibles, NG+ after the reference balance.

## P0 balance and cutscene notes (2026-12-13)

- [x] Daily goals follow the saloon's capacity; notes quiet during cutscenes and the ending screen.
- [ ] Owner: play a late day (day 30+) and judge whether the goal feels fair.

## Slice 8 (2026-12-12)

- [x] Fair appointment + postponement, runaway-train switch, 7 endings, free play, recount / Bessie / amends recoveries. Tests `test_fair`.
- [ ] Owner: validate the 7 endings and the postponable Fair (ALPHA_ROADMAP.md). Play an Act V to the end.
- [ ] Fair dressing (bunting, stalls, Governor NPC, train in the trough), richer finale staging. Next: P0.2 circulation, P0.3 balancing, playtest checklist.

## North row redesigns (2026-12-12)

- [x] General store, post office and undertaker from the owner's concept sheets.
- [ ] Owner: judge them in game (chimney of the store sits on the viewer's right, over the stove; coffins by the undertaker's door are dark under the noon porch shadow).

## Chapel (2026-12-12)

- [x] Rebuild the church exterior and interior from the owner's concept sheet (Blender generator, Godot furnishing).
- [ ] Owner: judge the chapel in game (exterior colours, tower proportions, interior light at night).

## Canyon country (2026-12-12)

- [x] Stratified mesas, buttes, hoodoos, a natural arch and far canyon walls in three depth layers.
- [ ] Owner: provide the rock/canyon reference images if they exist (none found in the repo); judge the colours and the arch placement.

## Town spacing (2026-12-12)

- [x] Spread Dusty Spur without changing its organisation (`Town`), adapt every world-coordinate system, before/after captures.
- [ ] Owner: walk the town and judge the distances (street width, walk saloon -> station / church).
- [ ] Environment and canyon depth layers (lot 4).

## World visibility by distance

- [x] Limit floating text range and remove abrupt interior visibility changes when backing away.

## Windmill rotor

- [x] Regenerate the windmill rotor and verify that the tower has no fixed blade fragments.

## Build-mode exit

- [x] Fix build-mode exit through the layout shortcut and cover it in the world test.

## Slice 7: the Nation, Vandermolen, sabotages, election

- [x] Delegation day 18 + market visits and retry, Vandermolen's arrival and offer, 5 sabotages with counters, the day-25 election, journal objectives, save/load, tests, screenshots 54-59.
- [ ] Owner playtest: negotiation tone, the barricade read, sabotage difficulty, election margin; slice 8 builds the "Sold!" ending from `vander_sold`.

## Saloon art pass

- [x] Counter, house drinks, first-sip reaction and story-dependent decoration.
- [x] Blue-hour capture and playable setup in the capture scene.
- [ ] Owner playtest for reaction timing and readability across graphics profiles.

## Warm environment look

- [x] Sky, lighting, palette, horizon rocks; before/after boards (docs/look/).
- [x] Building material coherence pass (style sheet palette, per-face AO, one material; shed and store shells fixed; windmill spins).
- [ ] Owner review on real hardware; close-range low-poly boulders tinted to match.
- [x] Offices redesigned as The Dusty Creek Gazette (owner concept).
- [x] Stable rebuilt from the owner concept.
- [x] Station rebuilt from the owner concept.
- [x] Ranch stables and sheriff rebuilt from the owner concepts.
- [x] Hank Rourke works at the ranch stables.
- [x] Saloon redesign step 1: two-storey exterior, warm interior, bunting.
- [ ] Saloon redesign step 2 (owner decision): staircase, upstairs gallery and rooms. (see HANDOFF); flat colour for the saloon facade and furniture too?

## RAW WESTERN UI

- [x] Theme-level skin (planks, paper, key caps, sliders) applied to every screen through UITheme.
- [ ] Per-screen layouts from the Figma mockups (HUD money plank + day sign, hotbar, signpost main menu, construction catalog grid, ledger summary).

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
- [x] Lot 0 audit of docs/GAME_SCRIPT.md (now the official design doc): docs/AUDIT_LOT0.md.
- [x] Slice 1 "Act I playable" built on branch story/act1 (story core, director, days 1/2/3/5, Cornelius gag, Ezra's 3 payments, journal J). Free loan kept (owner decision).
- [ ] Owner: playtest days 1-5 on story/act1 (checklist in HANDOFF.md) and judge the loan grant (150 $) vs payments; then merge.
- [x] Slice 2: loan calibrated (150 $ + 150/450/900 $), SEIZED tables, save migration, evidence in journal, Bessie encores, navmesh for Cornelius/inspector, weekdays, weighted roll per act + catch-up, 3 comic events (gold rush, photographer, love letter), Amos's excuses.
- [ ] Owner: playtest slice 2 (checklist in HANDOFF.md). Rosalie day 4 and the moustache contest are in (2026-12-15, 3).
- [x] Slice 3: Monday Raiders (5 counters, bounty, till loss, WANTED poster), ambushes on post office orders, `--force-event` debug flag, love letter button fix.
- [ ] Owner: playtest slice 3 (checklist in HANDOFF.md): raid fun and clock length (75 s), whether 25 % of the cash is fair, the ambush walk to the west road.
- [x] Slice 4: Dr Quackenbush's Miracle Tonic (green customers, guided walk, crate behind the stable, 3-way dilemma, chase, cure, free dishwasher, Honest Tonic, Hattie's signature, `--force-event=tonic`).
- [ ] Owner: playtest slice 4 (checklist in HANDOFF.md): green customer readability, guide pace, 200 $ vs the 3-day penalty, chase length. Moustache contest, Sunday train party and Rosalie day 4 are in (2026-12-15, 3).
- [x] Slice 5: the Tornado (day 14 + weighted Acts III/IV/free, Tobias's warning, green sky, 2-minute prep checklist, funnel passage, flying props, broken tables, debris to sell/keep for 3 days, running gags, `--force-event=tornado`).
- [x] Tornado visual overhaul: faceted low-poly funnel (TornadoFX), cloud ceiling, dust skirt, mesh-particle debris helix, wind sheet, debris rain, orbiting prop pool, lightning, gusts/shake/slow-mo; prep toasts cleared, Silas toast, no tutorial hint, solid barrels, single Ezra, passage waits for an audience.
- [ ] Owner: playtest slice 5 (checklist in HANDOFF.md): prep length (120 s), damage vs 15 $ repairs, funnel look, shake strength.
- [x] Slice 6: the train robbery (day 16 + weighted, fake ladies on the 15:30 platform, tells, accusation, evidence 1, stolen locomotive, retry) and the bank robbery (day 23 + weighted, the Gentleman, 3 drinks and the notebook, traps / flour / Amos / duel, evidence 3, Ezra's signature and -30 % payment), `--force-event=train_robbery|bank_robbery`.
- [ ] Owner: playtest slice 6 (checklist in HANDOFF.md): are the tells readable, 90 s on the platform, 3 drinks pace in the morning, the 17:00 sequence, bounties 60 / 100 / 80 / 50 $.
- [ ] Owner: play a duel (troublemaker incident -> duel) and a new game (intro); check audio levels; confirm the licences of the sounds and the weapon/cloud packs (ASSET_LICENSES.md).
- [ ] Owner: review the D-style townsfolk in game (docs/compare/models/cast_v11_*.png, docs/characters_proto/anim_sheet.png) and the new animations; UI portraits are now always rendered from the 3D look (2026-12-15, 3).
- [ ] Owner review of the deadpan character style (docs/compare/models/cast_v10_*.png); then seated customers at every table type in game and the UI portraits (`assets/ui/portraits/` still show the old faces).

## Backlog
- An interaction hint for first-time players (contextual arrows on the sign, kegs and ledger on day 1).
- Footstep variation per surface (sand vs wood).
- Menu: show customers in the background scene.
- Exe icon (rcedit) and a splash screen.
- Measure FPS at Low/Med/High on owner hardware plus a modest PC.
- [x] Lots 1-7, 12, 14 of the expansion brief (see CHANGELOG). Open: FX/audio, UI+gamepad, GPT assets triage, dominoes, perf sweep, human playtest.

- V4 candidate validates ceiling placement, camera selection, overlap refusal and undo/redo. Sync the committed contextual conversation changes and verify the consolidated build next.

- V4 checked 18 live character types, ten Forge cast pairs, 74 catalog entries, furnished save/load, and Windows lifecycle. The ten Forge building shells remain reserved after visual and interface review.
