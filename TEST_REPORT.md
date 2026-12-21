## 2026-12-16 (4) - Save slots, credits, demo, curiosities, stories, music, co-op V2

- Full suite: 2403 passed, 0 failed, no script error. New tests/test_lot10.gd (109 checks). One earlier run had 5 failures: 3 intermittent tests and 2 caused by editing files while it ran; it also caught a wrong call in the new danger music (fixed).
- The three intermittent checks (raid clock, served raiders, photo) waited 3 frames for a 10 ms countdown; they now wait for the result.
- `tools/run_tests.ps1` now fails on any script error: such an error cut a test function short while the count still said "0 failed".
- Tests write to user://test_saves/ and no longer share the player's save folder.
- `tools/run_net_test.ps1`: PASSED, now with the mirrored cleaner, host notes, a troublemaker settled by the guest, furniture placed and removed by the guest, a curiosity, a story chapter.
- tests/econ_sim.tscn now works the garden and can run 60 days (`SIM_DAYS=60`, `SIM_GARDEN=0` without it): see docs/ECONOMY.md.
- Builds: windows, demo, playtest. The playtest exe passed its scripted run (11 steps, 0 failure). The demo exe started and shows its tag; its end after day 3 is tested in the suite, not by playing the exe.
- Music: pitch of the guitar measured (0 cent off), levels printed; nobody has listened to it yet.
- Captures looked at: docs/look/lot10/, docs/steam/.
- Not tested: co-op between two PCs, any of this played by hand, how the tips feel in pace.

## 2026-12-16 (3) - Weed garden: back door and balance

- Full suite: 2279 passed, 0 failed (twice). New in test_garden: the door, a clear walk from the hall to Doc (player-sized sphere sweep), no poster on the door, old furniture leaves the doorway, demand per garden level.
- `tools/run_net_test.ps1`: PASSED; it now covers Doc's free packet and the answer to the mayor, from the client.
- tests/garden_balance.tscn, 20 customers a day, Old Cactus, no hiding, mayor not answered: net per day at level 1 / 2 / 3 was 55 / 38 / 1 $, now 64 / 91 / 109 $ (level 3 with corn: 132 $). It assumes a gardener who never misses a day and does not count the upgrade prices or the munchies' extra drinks.
- Captures looked at: docs/look/garden/back_door_hall.png, back_door_yard.png, doc.png.
- Not tested: the loop played by hand, the exported exe.

## 2026-12-16 (2) - Skyline, Ultra, loading, inventory, co-op intro

- New tests/test_look2.gd (36 checks). Full suite: 2270 passed, 0 failed.
- `tools/run_net_test.ps1`: PASSED, with the arrival cinematic checked on the host and on the client.
- Real start recorded frame by frame (--write-movie): painting, bar, fade into the menu. It caught the loading screen not attaching at boot (fixed).
- Captures looked at: docs/look/horizon/ (CAPTURE_ONLY=horizon, CAPTURE_TAG=before_/after_).
- Ultra at 1600x900 on the owner's PC: 83 to 133 fps in the street (before: 102 to 129); single runs, crowds differ.
- Not tested: High / Medium / Low by eye, higher resolutions, a small graphics card, the feel in play.

## 2026-12-16 - Co-op without opening a port

- `tools/run_tests.ps1`, 4 runs: 0, 2, 1 and 0 failed (last: 2234 passed, 0 failed). The failures are intermittent: test_raid_world "the clock runs out" (2 runs, known) and test_story_world "the photo hangs" (1 run, new); both wait only 3 frames. Not fixed. New in test_coop: no router touched in headless runs, private / public address detection, router texts exist.
- `tools/run_net_test.ps1 -Internet` (new switch): PASSED twice on the owner's real router. The host opened the port by UPnP, the client joined by the public address and played the whole bench. `tools/run_net_test.ps1` (local): PASSED.
- Router mapping table read by SOAP: mapped during the session, absent before and after.
- Captures looked at: docs/look/coop/coop_panel.png, pause_host.png.
- Not tested: a friend on another connection (the -Internet client runs on the same PC, through the router's NAT loopback), the exported exe, a router without UPnP, CGNAT.

## 2026-12-15 (8) - Weed garden lot C

- `tools/run_tests.ps1`: 2216 passed, 0 failed (exit 0). A first run had 1 failure in test_raid_world ("the clock runs out", raid not done after 3 frames); it passed on the rerun with no change, so it is a timing flake.
- test_garden: 55 checks (19 new: Doc's day and free packet, smell by stage and hiding level, palisade/corn shown, Amos due rules, search fine and seizure, Vandermolen offer and cut, save round trip and clamping).
- `tools/run_net_test.ps1`: NET TEST PASSED (weed_answer / take_doc_gift not covered by it).
- Captures docs/look/garden/palisade.png, people.png, corn.png looked at. Not played by hand.

## 2026-12-15 (7) - The weed garden

- Full suite: **2196 passed, 0 failed** (exit 0). New tests/test_garden.gd (36 checks: beds per level, plant / water / overnight growth / dry death / harvest / rack / roll, save sanitizing, the yard in the world, a joint smoked to red eyes, a customer sold a joint then the munchies, the share of customers asking). test_smoking now loops over the bar tobacco only.
- `tools/run_net_test.ps1`: NET TEST PASSED (pose RPC now carries the high level). The garden RPCs have no check of their own in the net test.
- Captures looked at: docs/look/garden/ (top, yard, plants).
- Not tested by a human: the feel of the loop, the high effect on screen, red eyes on a co-op partner.

## 2026-12-15 (6) - Art direction pass

- Full suite: **2159 passed, 0 failed** (exit 0). New checks: sun sets along -x, contre-jour only with a low sun, first-launch quality per GPU type.
- Captures looked at: docs/look/sunset_da/ (13:00 and 16:30 -> 20:11, west and street).
- Not tested: the heat haze and grain in motion (stills only), Low/Medium look, the GPU detection on a real integrated chip.

## 2026-12-15 (5) - A real sunset

- Full suite: **2156 passed, 0 failed** (exit 0). New checks in test_runner: noon sun high, 17:30 sun low, sun set by 18:48. The test_raid_world till check passed in this run.
- Captures looked at: docs/look/sunset_before/ and docs/look/sunset_after/ (`CAPTURE_SUNSET=<label>`, looking west 16:30 -> 20:11).
- Not tested by a human: the look in motion, Low quality (no glow).

## 2026-12-15 (4) - Slap on left click, the new train

- Full suite: **2152 passed, 1 failed** (exit 1). The failure is `test_raid_world` "the clock runs out: the till is robbed" (money 200, raid not done: `Game.ui_blocking` is on, so the raid clock never ticks). It fails the same way with the old train.gd restored, so it is not from this change; see BUGS.
- New: tests/test_train.gd (12 checks: seeded passengers, station side, serve at double price, rider carried by the moving coach, jump off at the town limit). test_slap: no slap with a glass, F with the broom out puts it away and slaps.
- `tools/run_net_test.ps1`: NET TEST PASSED. The `Net.train_served` RPC has no check of its own in the net test.
- Captures looked at: docs/look/train/ (station_front, windows, loco, riding) and Blender renders of the new models.
- Not tested by a human: the left-click slap feel, riding the train, reaching up to the windows from the ground.

## 2026-12-15 (3) - Finishing the open list

- Full suite: **2138 passed, 0 failed** (exit 0). New checks: Iduna in the journal, gun draw / raid bonus, shards in the inspection, picking up a thrown item, the calendar (19 days), Rosalie at the piano, the tutorial arrow, poker hand ranking / wheel / kickers / split / dealer draw and a poker round at the table, the rolling mine cart, the vein count surviving a save round trip.
- The test_raid_world till check ("the clock runs out: the till is robbed") passes again.
- `tools/run_net_test.ps1`: NET TEST PASSED (after the slap sync, and again after the thrown-item sync). The thrown-item RPC has no check of its own in the net test.
- Captures looked at: docs/screenshots/42_journal.png, 43_confrontation.png, docs/look/casino/poker_dealt.png and poker_result.png.
- `tools/export.ps1` built builds/windows/HowToDrink.exe; the icon extracted from the exe is the game's mug. `tools/smoke_exe.ps1`: exit code 0.
- `tools/perf_lab.ps1` on this PC: 104 to 209 fps average depending on the profile and the view; worst 1% low 73 fps (50 NPCs, street, quality 2). The owner's other hardware was not measured.
- Not played by a human: the poker pace, Rosalie, the events, the arrow, the rolling cart.

## 2026-12-15 (2) - Iduna's recruitment

- Full suite: **2113 passed, 0 failed** (exit 0). New checks in test_dialogue: no recruiting before the quest, women and unknown ids refused, a man counted once, finish needs 3, paid once, all quest strings exist.
- `CAPTURE_ONLY=iduna` rerun: the bun shows dark pink bordeaux (docs/look/iduna/iduna_face.png).
- The talk options themselves (game_ui.gd `_iduna_options`) were not clicked through in a capture or by a human.

## 2026-12-15 - Woman of Iduna

- Full suite: **2096 passed, 0 failed** (exit 0). New checks in test_town_sim: she reaches a spot outside, within 3.5 m of the church door, and her look has the headband and the collar. Her dialogue lines are covered by test_dialogue.
- `CAPTURE_ONLY=iduna` (tests/capture_iduna.gd): docs/look/iduna/iduna_post.png and iduna_face.png looked at; the running town sim put her beside the door at 11:00, facing the street.
- Not looked at in a capture: the earrings (too small at this distance). Not played by a human.

## 2026-12-14 (8) - Dropping off the tray

- Full suite: **2092 passed, 0 failed** (exit 0). New tests/test_props.gd `_drop_from_tray` (4 checks): a drink in hand is thrown; with 2 glasses on the tray, the drop throws only the top one (fragile) and the count goes 2 -> 1 on the tray, the hotbar and the held name; the last glass goes and the tray stays; dropping the empty tray gives back the drink waiting in slot 1. The temporary tests/probe_drop.gd left by the previous session was turned into these checks and removed.
- The suite ran on a tree that also held another session's uncommitted UPnP work in scripts/autoload/net.gd (not part of this commit).
- Not played by a human.

## 2026-12-14 (7) - Upstairs, co-op, blood

- Full suite: **2087 passed, 0 failed** (exit 0). A run just before gave 2086 passed, 1 failed; that run happened while another session was adding casino tests to the same tree, and the failure was not identified. tests/test_art.gd: new check "stacked windows both stay open in the lining".
- `tools/run_net_test.ps1`: NET TEST PASSED, with new checks: the client's slap lands on the host's real customer, the slap shows on the client, a nugget picked on the client is paid on the host (512 -> 516).
- New `CAPTURE_ONLY=climb` (tests/capture_climb.gd): the player holds "forward" up the saloon and hotel stairs, with a POS line every 0.5 s. Before the fix: "floor false" all the way up the saloon stair. After: "floor true" on every step. Hotel shots (h_*) looked at before and after: the walled-up windows (slits) are open, the ceiling is planks. The saloon upstairs captures (`CAPTURE_ONLY=upstairs`) were rerun and looked at; nothing else was found.
- Blood looked at in docs/look/slap/slap_hand.png: red spurt off the face. The darts capture was rerun, but its shots are taken after the spurt is over, so the dart blood was not seen in a capture (it uses the same `FX.blood` call).
- Not tested by a human: the climb feel, the blood amount, and co-op on two real PCs.

## 2026-12-14 (6) - Cellar casino

- Full suite: **2087 passed, 0 failed** (exit 0). tests/test_lot34.gd has new checks. `_gamble`: wheel and colours, every roulette bet, dice win/push/loss, blackjack natural / bust / dealer bust / push, round-down payouts, each die face lands on top. `_casino`: the three spots, the dealer, croupier and Sam; each table takes the camera, ALL IN stakes the whole cash, the bet is settled at once, leaving gives the eye back, and with no cash there is no bet.
- The log still ends with the known shutdown leak lines (#22 family).
- Captures looked at (docs/look/casino/, `CAPTURE_ONLY=casino`): the room, the dice in the air and landed, the wheel spinning and stopped, and a blackjack hand dealt and played out (with a top view). Fixed from them: the panel ran off the screen (button widths), the roulette camera was too low (the pads were hidden), and the owner's own cards were under the panel (camera raised, FOV 70, hand moved closer in). Also fixed: the stake was zeroed while on the table, and the cash label showed the outcome before the animation.
- Not tested by a human: whether it is fun, the pacing, and how readable the cards are on real screens.

## 2026-12-14 (5) - Free darts

- Full suite: **2051 passed, 1 failed**. The failure is `test_raid_world` "the clock runs out: the till is robbed", which also fails on the same tree without the darts change (checked: 2035 passed, same 1 failed), so it predates this step (see BUGS.md). New tests/test_dart_throw.gd (16 checks): slot, dart flies, cooldown, aimed at the mouth -> mouth and stays planted at the mouth, belly -> body, 3 mouth hits knock out, wall -> world, partner hurtbox takes a mouth hit, a partner's dart in my face. Hotbar-related subset rerun after the last hand-pose change: 331 passed, 0 failed.
- `tools/run_net_test.ps1`: NET TEST PASSED (the new `Net._dart` RPC does not disturb the session; the dart itself over the network is not in the bench yet).
- Captures looked at (docs/look/dart_throw/, `CAPTURE_ONLY=dart_throw`): darts in hand, a dart in a customer's mouth (first person and side close-up), a partner's dart in my face. Fixed from them: the darts in hand were out of view (Player rewrites the held visual's position.y every frame: the pose now lives on a child "Fist"), the dart in my face was hidden behind the hotbar. Not played by a human.

## 2026-12-14 (3) - Co-op V1, arrival on horseback

- Full suite: **2036 passed, 0 failed** (exit 0). New tests/test_coop.gd (17 checks): solo never forwards, net state round trip with signals, puppet customer follows snapshots / shows its glass / leaves, RemotePlayer standing / riding / dead drunk with the mouth-to-mouth prompt, the arrival mounts the player.
- Two real game processes on 127.0.0.1 (`tools/run_net_test.ps1`, tests/net_bench*.gd): **NET TEST PASSED**, 18 checks: join, host state received, each sees the other, a client purchase paid on the host, a client serves the host's customer and the host is paid, the client passed out is brought round by the host's mouth-to-mouth.
- Captures looked at: docs/look/coop/ (partner standing with a drink, on horseback, lying dead drunk with the prompt, the co-op panel with an example address), docs/screenshots/42_intro_* (riding into town, face from the saddle, in the saddle at the start). Not played by humans on two machines yet.

## 2026-12-14 (2) - Tobacco sales, blackout, ledger

- Full suite: **2019 passed, 0 failed** (exit 0). tests/test_smoking.gd now 66 checks: boxes hidden until the upgrade, ask rate, wrong smoke refused, sale paid and the cigar at their mouth, request dropped on leaving; passing out at 3.0, no moving / drinking while down, view on the floor, waking alone still tipsy, co-op mouth-to-mouth by a second Player; ledger cards, pictures, buy keeps it open, pips, staff tab.
- Captures looked at (docs/look/smoke/): customer asking and smoking, a side close-up of the cigar in the mouth, the fall with stars, the black screen, waking, the ledger (upgrades, piano selected, staff). Fixed from them: previews and icons showed the models from the back; a customer's blown smoke was added among the customers (typed list, script errors). Not played by a human.

## 2026-12-14 - Tobacco, drunk view

- Full suite: **1984 passed, 0 failed** (exit 0). New tests/test_smoking.gd (31 checks): boxes on the bar, hands full, take, unlit then lit, one puff at a time, burns shorter, kept in the hotbar, smoked to the stub, thrown without breaking, HUD key hint, drunk view off when sober and strong after five shots.
- Captures looked at: docs/look/smoke/ (boxes on the bar, cigar in hand, puff, exhale, cigarette, tipsy and very drunk). The first versions drew the ember's smoke as big black shapes right in front of the eyes (particles under the scaled hand, dark texture): replaced by a few hand-driven sprites. Not played by a human.

## 2026-12-14 - The slap

- Full suite: **1953 passed, 0 failed** (exit 0). New tests/test_slap.gd (17 checks): rebindable key, no slap with a tool, reach, one hit, KO after 3 in a row, stops moving, lies flat, stars at the head, overhead icons hidden then back, slapping a KO'd person does not count, gets up, a slow chain restarts the count, animals excluded.
- Captures looked at: docs/look/slap/ (hand mid-swing, angry reaction, KO from the owner and from the side). Not played by a human.

## 2026-12-14 - Hotbar icons, gunsmith catalogue

- Full suite: **1936 passed, 0 failed** (exit 0). test_gunsmith: every piece has its icon and model, one card per revolver with its picture, the 3D preview exists and turns, clicking a card shows that piece, the long-guns tab, buying from the panel's button, an owned gun cannot be bought twice.
- Captures looked at: docs/look/gunsmith/shop_panel*.png, docs/look/props/hotbar_*.png, assets/ui/items/*.png. Not played by a human.

## 2026-12-14 - Doorway stool, parchment hotbar, cellar barrel

- test_lot9 alone: 40 passed, 0 failed (new: piano stool at the keys; stair foot -> stock shelf walk clear of the barrel table). Full suite: **1915 passed, 0 failed** (exit 0).
- Captures looked at: docs/look/props/hotbar_*.png (parchment slots, gold halo, readable keys), docs/look/cellar/cellar_stair_foot.png, docs/look/cellar/door_inside.png. Not played by a human.

## 2026-12-14 - Blocked walks

- Full suite: **1913 passed, 0 failed**. test_lot9: door aisle, cellar stair foot -> arch -> card room swept with a player-sized sphere; a shoved cellar barrel slides with its collider. test_props: aisle positions follow the new tables; the "clean floor" check now expects 0 stains (the shards step sweeps the last one). Not walked by a human yet.

## 2026-12-14 - Lot 8

- Full suite (lot8 agent, lock held): **1868 passed, 0 failed**. Ending screen and illustrations seen in captures only.

## 2026-12-14 - Veiny forearm on the reins

- Headless suite: **1843 passed, 0 failed** (exit 0). test_horse: 4 new checks (a gallop calls for the arm, it comes up, a trot lets go, it leaves the view).
- Looked at: docs/screenshots/ride_arm_trot.png (no arm) and ride_arm_gallop.png (arm across the lower right). Not played by a human: timing of the swing and the bob at a real gallop.

## 2026-12-14 - Game feel lots 1-7

- Headless suite (private log, after reimport): **1839 passed, 0 failed**. New: test_lot1, test_feel, test_lot34, test_lot57.
- Captures looked at by the agents: docs/look/lot1, lot26, lot34, lot57 (lot1 bank_lasso_amos is badly framed). Nothing played by a human: feel, sound mix and NPC situation frequency are NOT validated.

## 2026-12-13 - Round 2 (hotbar, broom, sipping, darts, lasso, talk, map, art, snakes)

- Headless suite (private log, after reimport): **1635 passed, 0 failed**, no SCRIPT ERROR. New: test_props, test_throwing, test_talk_map, test_art. `TEST_ONLY=name1,name2` runs a subset.
- A run before the tray-test fix had 1 failure (tray topple, noise-dependent): fixed and rerun. A subagent saw `test_raid_world` "the till is robbed" fail once and pass on rerun: watch it.
- Captures looked at (docs/look/props, throwing, dialogue, art). Not played by a human: feel of darts, lasso, broom, hotbar, talk camera.

## 2026-12-13 - Gunsmith, cellar, mine

- Headless suite (private log, after reimport): **1480 passed, 0 failed**. New test_gunsmith (lot, door reachable on the navmesh, counter/racks/owner, goods on show, buying, once-only guns, stacking ammo, save/load), test_cellar (hatch toggles and won't close on the player, the stair walked down by a Player to the cellar floor, shelves follow stock), test_mine (lot clear of others/street/railway, gallery walkable, navmesh path from the street to the vein, vein pays via Game with a daily cap).
- Captures looked at: docs/look/gunsmith/, docs/look/cellar/, docs/look/mine/. Not played by a human.

## 2026-12-13 - Drinking, tray, dominoes, rope

- Headless suite (private log): **1391 passed, 0 failed**. New `test_tray_drink_dominoes`: drinking raises drunkenness, 31 glasses in 5 layers, a customer served from the tray, a tall stack shoved back and forth drops its top glass while a single layer never does, the tray goes back, the domino table has its opponent, the rope shows only while hitched and reaches the rail.
- Looked at on screen (docs/look/playtest1/): hall from the door and from the back (wallpaper, 5 tables), domino table, price board, wash tub, facade name board, horse rope, tray with 24 glasses. Not played by a human: the feel of the sway and of drunkenness needs the owner.

## 2026-12-13 - Concept buildings

- `tools/run_tests.ps1`: **1377 passed, 0 failed** (after the navigation fixes; first run had 4 failures: bank/hotel interiors unreachable, hotel upper floor, banker route).
- In-game captures: docs/look/buildings/{bank,barber,hotel}_game_{front,34,in}.png, docs/look/growth/*.png. Not walked by a human.

## 2026-12-13 - Owner playtest 1 fixes

- Headless suite (private log, a second session was running tests at the same time): **1376 passed, 1 failed**. The failure ("the banker walks to the bank counter") belongs to the bank redesign of the other session, which is fixing it.
- New: `test_step_up` (20 cm step and 2 cm lip are walked up, a 1.2 m wall still stops), `test_playtest_fixes` (cutscene opens clear, autosave refused without a live game, door range, Ultra default, last call sends waiting customers home, saloon name cleaned / capped / saved / panel, the price board lists the house taps, a thrown glass moves under physics), and in `test_ui_panels` each of the five town counters opens its panel when pressed.
- Updated: base table count (5), SEIZED-table seating with more tables.
- Not seen on screen yet: wallpaper, door models, price board, name board, dust motes, new table layout. Not judged by a human: none of the fixes has been played.

## 2026-12-13 - Playtest preparation (real window, automated)

- `tools/run_tests.ps1`: **1350 passed, 0 failed**.
- `tests/playtest_check.tscn` in a real 1600x900 window: **69 ok, 0 failed** - F10 opens/closes the console (input blocked, mouse freed), help/money/rep/day/event/report/unknown commands, Settings telemetry switch on/off, report button writes a file, save/load (money, day, story, upgrades, horse), all 8 endings reach their ending screen through the finale and are recorded, notes held during the ending screen and released after, next morning in free play, growth after 10 days. Screenshots: docs/look/playtest_check/.
- First run found a side effect: the driver recorded the 8 endings in the real profile (user://profile.cfg did not exist before, so it was deleted again); the driver now backs up and restores the profile.
- Exported playtest exe (`tools/export_playtest.ps1`): menu smoke exit 0, scripted play-through 10/10 steps, 0 script errors.
- Still not done by a human: no one has played the build. These checks prove the features run, not that they are fun.

## 2026-12-13 - Game feel

- `tools/run_tests.ps1`: **1350 passed, 0 failed**. New `test_game_feel`: streak counts and resets, pitch climbs to its cap, gallop bob vs standstill, a resident shouts once at a galloping horse.
- Not judged by a human: whether the streak sound and the riding bob feel good (motion setting scales the bob).

## 2026-12-13 - UI mockups

- `tools/run_tests.ps1`: **1343 passed, 0 failed** after the focus style change.
- Mockups rendered and checked by eye (docs/ui_figma/13..16, FR and EN). The new focus rule was not seen on screen yet (menu capture is taken before the buttons appear): to look at during the playtest pass.

## 2026-12-13 - Money sinks

- `tools/run_tests.ps1`: **1343 passed, 0 failed**. New `test_money_sinks`: rent needs a name (rep 1.5), rent and linen in the report and cash, taps prep x0.8, homestead locked until free play then +1 growth step without upkeep, one booking that becomes the next event, sinks saved, let rooms show their guests (4 props each).
- econ_sim before/after: see docs/ECONOMY.md. Capture: docs/look/upstairs/room1_let.png.

## 2026-12-13 - Horse

- `tools/run_tests.ps1`: **1330 passed, 0 failed**. New `test_horse`: waits at the saloon rail, jointed model, mount, gallop covers more than running, horse follows the rider, saloon doorway blocks the rider, dismount beside it, on-foot shape restored, open-ground and stable hitch saved, whistle back, save round trip.
- Not tested by a human: riding feel, camera comfort, gallop speed in the streets.

## 2026-12-13 - Town growth

- `tools/run_tests.ps1`: **1314 passed, 0 failed**. New `test_town_growth`: sites off lots/street/each other and inside the play area, no growth during the campaign, 2 cabins at day 52, all 5 steps and each settler once at day 90, every cabin door reachable on the navmesh.
- Captures checked by eye: docs/look/growth/ (aerial, cabins). Placeholder cabins: final look waits for the house concepts.

## 2026-12-13 - Saloon upstairs

- `tools/run_tests.ps1`: **1302 passed, 0 failed**. New `test_upstairs`: rooms, landing and balcony on the navmesh from the hall, all seats reachable, no seat approach on the stair, the player's body climbs the stair with real physics (driven directly: headless has no captured mouse), layout fitting (moved / stored / idempotent), build mode refuses the stair and the void.
- Captures checked by eye: docs/look/upstairs/ (day/night hall, gallery, trusses, rooms, landing, balcony, facade). Not played by a human: stair feel, camera on the steps, light levels.

## 2026-12-13 - LOT 7

- `tools/run_tests.ps1`: **1285 passed, 0 failed**. New `test_playtest_tools`: each of the 8 endings reached by the debug command from day 12, money/evidence/signatures/act/freeplay commands, telemetry report contents, telemetry off by default.
- `tests/econ_sim.tscn` rerun: numbers in docs/ECONOMY.md. The F10 console and the settings toggle were not opened in a window (no human session).

## 2026-12-13 - LOT 5

- `tools/run_tests.ps1`: **1271 passed, 0 failed**. New in `test_fair_world`: a stall is a navmesh obstacle after the rebake, the street stays passable past it.
- Nav probe (manual, headless): 12 entrances reachable, detour ratio 1.00-1.13, min street width 6 m on all routes except a 0.4 m pinch where the stable route hugs the sheriff's porch corner (open street beside it: not a choke).
- Captures checked by eye: docs/look/circulation/. Not tested: horse riding (no rideable horse in the game), human feel of distances.

## 2026-12-13 - LOT 4

- `tools/run_tests.ps1`: **1269 passed, 0 failed**. New `test_free_play`: 200 free-play days for each of the 8 endings (weekly perk, growth notes once, requests on ~60 % of days for sellable drinks, no unique campaign event, >= 8 kinds of days), bias/perk tables complete, achievement texts.

## 2026-12-13 - P0

- `tools/run_tests.ps1`: **1193 passed, 0 failed**. New: goal scaling on days 1/30/100/200, capacity and event effect; notes held/dropped through a cutscene and through the ending screen.

## 2026-12-12 - Endings identity

- `tools/run_tests.ps1`: **1180 passed, 0 failed**. New `test_fair_world` (Fair dressed with seat goal, finale switch + train + day hold, ending played, mark in town, packed away next day, no second Fair) and a completeness check (texts, choices, town talk, view, picture for all 8 endings).
- Ending pictures and the ending screen checked by eye (docs/look/fair/fair_confront.png).

## 2026-12-12 - Fair staging

- `tools/run_tests.ps1`: **1173 passed, 0 failed** (Fair goal by seats, switch time by distance).
- `CAPTURE_ONLY=fair` (and `FAIR_CRASH=1`): docs/look/fair/ street dressing, Governor, switch, both outcomes, confrontation/ending. Checked by eye. Not played by a human: timing, fun and the 3D music level need a playtest.

## 2026-12-12 - Slice 8 adjustments

- `tools/run_tests.ps1`: **1171 passed, 0 failed**. New checks: open endings and choice, broke is not a sale, tycoon, real save file round trip (Fair eve, election tally, recount day, event, ending), benefit collection.

## 2026-12-12 - Slice 8

- `tools/run_tests.ps1`: **1164 passed, 0 failed**. New `test_fair` (Fair dates and events, postponement, 7 endings by precedence, fair_end once then free play, ending saved, election recount, chapel amends, late Bessie objective).
- `CAPTURE_ONLY=fair`: the switch on the platform and the ending screen ("The Saloon Holds", French UI) checked by eye in docs/look/fair/. The finale was not played by a human: switch reachability on foot in 45 s needs a playtest.

## 2026-12-12 - General store, post office, undertaker

- `tools/run_tests.ps1` after integration (all three builders rerun in one Blender pass, reimport): **1140 passed, 0 failed**. Town layout checks pass with the grown lots (no overlap, alleys > 5 m).
- Captures checked by eye: docs/look/buildings/general_store*, post_office*, undertaker* and docs/look/town/after/street_west.png.

## 2026-12-12 - Boot splash

- Launched from source: screen captures during start-up show the whole logo centred, then the main menu (~8 s on this machine). `tools/export.ps1` + `tools/smoke_exe.ps1`: exe exit code 0. Test suite not affected (project setting only; last run 1140 passed).

## 2026-12-12 - Chapel

- `tools/run_tests.ps1`: **1140 passed, 0 failed** (twice). New checks: chapel has the vaulted roof flag, the organ gallery, >= 5 candle lights and nothing closes the room at the lining top. The stylized-material check now accepts extra surfaces only if they glow (lanterns, stained glass).
- `CAPTURE_ONLY=church` (new): docs/look/buildings/church_front, _34, _side, _back, _in, _in_door, _in_side checked by eye against the concept sheet. Night lighting and real-hardware FPS not checked.

## 2026-12-12 - Canyon country

- `tools/run_tests.ps1` on the shared working tree: 1135 passed, 2 failed; both failures are `test_buildings` checks on `town_church2`, the other session's uncommitted church rebuild (not in this commit). The committed tree adds scenery only.
- `CAPTURE_ONLY=town` after shots checked by eye (street ends, behind the south row, aerial oblique). PERF 3.1-5.6 ms per frame on this machine (was 2.3-3.9 ms without the canyons; not real-hardware validation).

## 2026-12-12 - Town spacing

- `tools/run_tests.ps1`: **1137 passed, 0 failed**. New `test_town_layout`: saloon lot fixed, rigid lots, monotonic stretch, no lot overlap, north row order with alleys > 5 m, street > 12 m, bank on its spread lot. Existing navigation, robbery, tornado, act 4 and town sim world tests pass on the spread layout.
- Captures `CAPTURE_ONLY=town` before (`HTD_COMPACT_TOWN=1`) and after, checked by eye (aerial, street, north row). PERF lines on this machine 2.3-3.9 ms per frame in the street (not real-hardware validation).
- Not tested by hand: playing the forced events (tornado, delegation, robberies) on the spread layout; walking times.

## World visibility by distance

- The full suite passed (1130 passed, 0 failed). The town checks cover nearby speech, distance-faded furnishings and permanent room lining. Two story checks now wait for the expected state instead of assuming it arrives within three physics frames.
- Inspected Forward+ captures by the bank at 4 m and 18 m. The nearby dialogue was readable and the distant view kept the facade without the dialogue.
- The updated Windows release executable opened and shut down with exit code 0 after 120 frames.

## 2026-12-11 - Saloon exterior
- `tools/run_tests.ps1`: **1127 passed, 0 failed** (whole tree; two other runs failed only the known flaky tonic walk, once also the flaky dirty-mug and raid checks). New checks: the saloon exterior model is present and shows SALOON and HOW TO DRINK. Captures docs/look/buildings/saloon_front.png, saloon_34.png, saloon_back.png, saloon_in.png checked by eye against the concept.

## Windmill rotor

- The full suite passed (1127 passed, 0 failed). The building regression checks blade tips above and below the axle, the static shell and rotor motion. Godot logged a freed lambda capture and a resource still in use at shutdown.
- The updated Windows release executable started and shut down with exit code 0 after 120 frames.

## 2026-12-11 - Hank the ranch stable hand
- `tools/run_tests.ps1`: **1123 passed, 0 failed** (whole working tree). New checks: one resident works at the ranch stables; Hank walks from the west gate to his post in the ranch stables during the morning (this check found the TownSim hidden-worker bug).

## 2026-12-11 - Sheriff and ranch stables
- `tools/run_tests.ps1`: **1121 passed, 0 failed** (whole working tree). New checks: ranch stables enterable (reachable, back wall, roof, doorway, material), sign labels, four horses, apart from the town stable; sheriff sign label and jail cage with solid bars. Captures sheriff_front/34/in/in_door and ranch_front/near/in/in_back checked by eye against the concepts.

## 2026-12-11 - Dusty Spur station
- `tools/run_tests.ps1`: **1109 passed, 0 failed** (whole working tree, before the sheriff and ranch work landed). New checks: station sign and ticket board labels, timetable lists every train, two clock hands, hour hand matches the game time. Captures docs/look/buildings/station_front.png, station_34.png, station_back.png, in_station.png checked by eye against the concept.

## Build-mode exit

- The world test sends the layout action through the viewport to enter and exit. One press closes both build-mode flags.
- The full suite passed on rerun (1103 passed, 0 failed). The first run failed the intermittent tonic guide restart check.

## 2026-12-11 - The stable
- `tools/run_tests.ps1`: **1103 passed, 0 failed** (whole working tree). The building checks cover the new stable (interior reachable through the aisle, back wall solid: the back gate's top rail was raised to 1.32 m so it closes the opening at the test height, roof over the interior, doorway clear, stylized material). Captures docs/look/buildings/stable_front.png, stable_34.png, in_stable.png checked by eye.

## 2026-12-11 - The Dusty Creek Gazette
- `tools/run_tests.ps1`: **1103 passed, 0 failed** (whole working tree, with the other session's pending work). New checks: the Gazette shows both sign lines, has its printing press; the town material check now allows one extra lantern-glow surface. Existing building checks cover it (interior reachable, back wall solid, roof over the interior, doorway clear).
- Blender renders from the concept's angles, then `CAPTURE_ONLY=buildings`: docs/look/buildings/gazette_front.png, gazette_34.png, gazette_in.png, in_offices.png checked by eye. The first pass came out mirrored (door right of the big window, cabinets on the left); fixed and recaptured.

## 2026-12-11 - Slice 7 Nation, Vandermolen, sabotages, election
- New test_act4 (day 18 / 25 mandatory even while catching up, weights, sabotage only in Act IV once refused and never while catching up, market only after day 18, every sabotage kind, negotiation scoring, alliance unlocks and regulars, the basket, chased then retry on its day with the ingredients still lost, listening to Vandermolen, his day by date and by level and never on a mandatory day, refuse / sell / ignored, each sabotage counter and its money, the fake fine at last call, votes and the tally, won / lost / tie / no second vote, save/load and sanitising, strings) and test_act4_world (barricade and lent tables, 9:00 arrival, the negotiation window, Silas pops out, alliance brings the chairs back, market basket, golden train and the bar, the sell confirmation sells nothing when closed, each sabotage scene packs up after its counter, polling sign). Counts: see the commit report.
- `CAPTURE_ONLY=act4`: 54-59 looked at; the brass band got red-and-gold uniforms (it blended with the townsfolk) and the golden train / bar shots were re-angled.

## 2026-12-11 - Town buildings style pass
- `tools/run_tests.ps1`: **963 passed, 0 failed**. New checks in test_buildings: each enterable building has a roof over its interior (a ray going up from the interior centre hits the shell; this caught the store and barber, which had no roof, on top of the stable), every town building shell uses the single vertex-coloured `ForgePalette_town` material, the windmill has one rotor wired to `DayNight` and it turns.
- Blender audit renders of every building before and after (scratch), then `CAPTURE_ONLY=buildings` in Godot: docs/look/buildings/*.png checked by eye (colours match the Blender renders, so the vertex colour import is right).
- Layout JSONs: only town_shed and town_store changed on purpose. The other files only changed window order and `top_step_z` on buildings without `ramp_in` (unused): the cluster order depends on Python's string hashing.
- Not tested: windmill speed on screen at real time (the test only checks that it turns), real-hardware FPS.

## Saloon art pass

- "tools/run_tests.ps1" finished with **932 passed, 0 failed** with isolated test logs. An earlier run failed the tonic guide restart check. The successful run still reported the known resource-in-use message on exit.
- The blue-hour capture rendered the counter, Cactus Fizz in hand and the reaction after service. Reviewed the counter and reaction images in `docs/look/blue_hour/`.
- The customer flow checks cover the house glass, first-sip pause, glance and attachment cleanup. The story world checks cover Ezra's notice before and after the late instalment is paid.

## 2026-12-11 - Slice 6 robberies
- `tools/run_tests.ps1`: **932 passed, 0 failed** (was 844). New: test_robberies (days 16 / 23 mandatory even while catching up, weights, free-play frequency over 1000 days, none in Acts I-II, none while catching up, retry after a lost day-16 robbery and none once the map is found, passengers 4-6 / fakes 2-3 / one tell each, accusation reputation, locomotive sermon morning, 3 drinks and the notebook, Amos refuses without it, outcome priority, each outcome's money / reputation / tips / ghost mornings / evidence / signature / -30 % payment paid at the bank, save/load and sanitising, strings) and test_robbery_world (platform passengers, clock hold, outraged lady, talk window, all fakes unmasked, departure lost, locomotive decor, Gentleman prompts, sleep, notebook, traps, flour swap, he leaves at opening, 17:00 exit, run into the trough with flour, duel at the exit). A first version of the world test called `StoryDirector._morning()` and left two "Lambda capture was freed" errors at exit (older scenes freed mid-tween); it now calls `sync_loco()` only and the final run is clean.
- `CAPTURE_ONLY=robbery` capture: screenshots 50-53 (see HANDOFF).

## 2026-12-11 - Tornado visual overhaul
- `tools/run_tests.ps1`: **844 passed, 0 failed** (was 836). New checks in test_tornado_world: funnel FX (8 rings, 28 puffs, 16 pooled props), particle budget capped, no tutorial hint during a tornado, barrel brought inside has a world-layer collider, `Tornado.passage_ready` rule, the funnel waits after the countdown with doors closed, prep toasts cleared at the passage, only one Ezra (walking one kept home while in the tub, released when the tub is handed back). Log still ends with "1 resources still in use at exit" (#22 family).
- `CAPTURE_ONLY=tornado` capture ran three times while iterating on the look (colours pushed redder against the green light, thicker foot, wider sway, back-face culling so you can see out from inside the funnel). Kept: 47_tornado_prep, 47b_tornado_buildup, 48_tornado_funnel, 48a_street_calm, 48b_tornado_passage, 48c_tornado_inside, 49_tornado_after (all looked at).
- Perf (1600x900, vsync off, same viewpoint): calm 48a 2.79 ms / 1269 draws vs peak 48b 3.03 ms / 1427 draws (+0.24 ms); the previous iteration run gave 2.94 vs 3.48 ms (+0.54 ms). Under the 2 ms budget.
- Clip: `--write-movie` at 30 fps, `CAPTURE_ONLY=tornado_movie`, trimmed to 13.8 s with tools/ffmpeg: docs/look/tornado.mp4 (contact sheet checked: build-up, lightning, debris, the eye from inside).
- Not tested by hand: shake and slow-motion feel at real speed, gust door bangs and lamp sway on screen, audio mix of the rumble, the 25 s / 120 s wait in real play, fun.

## 2026-12-11 - Slice 5
- `tools/run_tests.ps1`: **836 passed, 0 failed** (was 778). New: test_tornado (day 14 mandatory even in catch-up / on a Monday, weights 0/0/15/10/8, free-play frequency over 1000 days, none in Acts I-II, none while catching up, never twice in a row, the warning at last call and its agreement with tomorrow's roll, damage formula, debris list, Game.tornado_passed / take_debris / repair_table, longhorn to the decor inventory, save/load and sanitising, expiry after 3 days, objectives, strings) and test_tornado_world (prep props, HUD checklist, nailing, barrel in, Bessie tied, green palette applied, passage hides the town, loose things fly, broken tables match the formula and refuse customers, piano on a roof, repair, debris taken, next-morning cleanup and clean sky). test_story's calendar check now allows the day-14 tornado in `Story.ACTIVE`. Log still ends with "1 resources still in use at exit" (#22 family).
- `CAPTURE_ONLY=tornado tools/capture.ps1` rendered `docs/screenshots/47_tornado_prep.png` (HUD checklist, nailed shutter), `48_tornado_funnel.png`, `48a_street_calm.png`, `48b_tornado_passage.png`, `49_tornado_after.png` (looked at: green sky, funnel down the street, piano and Bessie on roofs, Ezra in his tub). 00_main_menu.png was restored to its previous working copy.
- Perf (same machine, 1600x900, vsync off, same viewpoint looking down the street): calm 2.73 ms (1269 draws) vs passage 2.75 ms (1334 draws). An earlier split run measured the funnel's overdraw at about 0.7 ms.
- Not tested by hand: the opening shot, nailing and the lasso in real play, the camera shake feel, flying props on screen at full speed, the debris drop, Amos and Cornelius staging, fun and pacing.

## 2026-12-11 - Slice 4
- `tools/run_tests.ps1`: **778 passed, 0 failed** (was 723). New: test_tonic (trigger by day 6 or level 5, step progression and journal steps, objective keys, green patience x2, save/load mid-quest and after sabotage, sanitising, accept = +200 $ / no signature / -0.5 rep x3 / closed on the 3rd day / doors close at once, denounce = Hattie + Honest Tonic + fading green, sabotage = cure + rep + dishwasher free for 5 days then gone, Honest Tonic data, strings) and test_tonic_world (crate behind the stable, Nora's line, navmesh path of the guide, losing the guide resets, green customers spawn, crate opens the offer, sabotage needs a sarsaparilla, everyone cured, dishwasher appears, chase ends with the arrest). test_catalog now expects 44 drinks. Log still ends with "1 resources still in use at exit" (#22 family).
- `CAPTURE_ONLY=tonic tools/capture.ps1` rendered `docs/screenshots/44_tonic_green.png`, `45_tonic_crate.png`, `46_tonic_dilemma.png` (looked at: green faces and captions readable, crate visible behind the stable, offer menu with the worst choice last).
- Not tested by hand: following the guide in real play, the hop chase on screen, the dishwasher at the sink, the closed day flow, fun and pacing.

## 2026-12-11 - Slice 3
- `tools/run_tests.ps1`: **723 passed, 0 failed** (was 659). New: test_raid_rules (Monday scheduling per act, catch-up, free-play 50 %, gang size, bounty, till loss, poster bounty, ambush roll and loss with wheat kept, ambush kept in saves, Game.raid_won / raid_lost) and test_raid_world (raid in the world: residents hide, serve, lasso, dog freeze, sheriff, duel solidarity faint, all served tip, clock out = till robbed, WANTED text, bandits spotted). Log still ends with "1 resources still in use at exit" (#22 family).
- `tools/capture.ps1` ran once for `docs/screenshots/43_raid.png` (raid at the doors, coffee break and roped tags); the other re-rendered shots were reverted. The raiders were spread wider and their tags staggered after that shot.
- Not tested by hand: the opening shot, the duel against Mortimer from his menu, the dog running at the barrel, residents running home, the poster text inside the frame, the bandits behind cactuses, fun and pacing.

## 2026-12-11 - Slice 2
- `tools/run_tests.ps1`: **659 passed, 0 failed** (was 612). New checks in test_story (weekdays, GDD 5.3 weights, weighted roll over 2000 days, catch-up, love letter wedding, Amos rotation, late payment, save migration) and test_story_world (Bessie encore + tip, SEIZED tables refused by claim_seat, gold rush, photographer). Log still ends with "1 resources still in use at exit" (#22 family).
- `tests/econ_sim.tscn` ran headless (4 profiles, 30 days, Ezra's plan): all pay, see docs/ECONOMY.md.
- No screenshots taken. Not tested by hand: Bessie's encore spots seen in game (porch offsets reused from the bank), the photo on the east wall, navmesh walks of Cornelius/inspector, the photographer's timing, fun of the three comic events.

## 2026-12-11 - Slice 1 Act I
- `tools/run_tests.ps1`: **612 passed, 0 failed** (was 578; new: test_story, test_story_world). One of three runs ended with "1 resources still in use at exit" (#22 family).
- `tools/capture.ps1` ran; only the new docs/screenshots/42_journal.png was kept (checked by eye, French locale). Other re-rendered shots were reverted.
- Not tested: playing days 1-5 by hand, the Bessie porch spot and the inspector/Cornelius staging seen in game, balance of the loan (150 $ vs 80/200/350 $), fun.

## 2026-12-11 - Escape freeze fix
- Reproduced in a windowed run (new game with intro, Escape every 2 s): paused stayed true forever. After the fix pause toggles every press.
- `tools/run_tests.ps1`: **578 passed, 0 failed**.

## 2026-12-11 - Warm environment look
- `tools/run_tests.ps1`: **571 passed, 0 failed** (new: test_warm_look). Also 522/0 with `HTD_LEGACY_LOOK=1` before the new test was added. Log still ends with "1 resources still in use at exit" (#22 family).
- `tools/capture_look.ps1 before` (old code) and `after`: boards docs/look/board.jpg, board_profiles.jpg checked by eye.
- Not tested: real-hardware FPS (sky shader is per-pixel only when DayNight updates it), owner taste.

## 2026-12-11 - RAW WESTERN UI skin
- `tools/run_tests.ps1`: **520 passed, 0 failed**.
- `tools/capture.ps1` re-rendered docs/screenshots; checked main menu, HUD (06_customer), inventory, pause by eye.
- Not tested: real-hardware look at other resolutions, pad focus feel by a human.

## 2026-12-10 - V0.8
- `tools/run_tests.ps1`: **416 passed, 0 failed** (new: same look gives same mesh, closed-door prompt, level banner, rush windows, day insights, staff hire/serve/clean/wages/save, events rules + event goal, relations lines, event talk, every wall piece vs openings). Log ends with "2 resources still in use at exit" (#22 family).
- Exe re-exported: `smoke_exe` exit 0, `autoplay_exe` 0 failures.
- perf_lab low profile before/after the sun shadow (docs/PERFORMANCE.md). Not run on a low-end PC.
- Not tested by a human: game feel, balance, events, staff, mix.

## Asset Integration V3

- `tools/run_tests.ps1` completed with 341 passed and 0 failed. Direct shutdown logged one resource still in use.
- Godot opened 64 selected GLBs and checked 128 icons, model dimensions and floor and wall pivots with zero failures.
- Windows QA executable completed two cycles and exercised 73 catalog items. Windows returned code 0 and the verbose shutdown log showed no remaining resources. Measured real-level rendering at 26, 35 and 50 NPCs.

## Asset Forge furniture integration

- `tools/run_tests.ps1` completed with 333 passed, 0 failed. Godot reported one resource still in use at shutdown.
- Pilot checks cover imported vertex colors, counter/table/chair colliders, existing seat navigation, tap interaction, customer service and save/load.
- Paired captures and 26/35/50 NPC rendering results are recorded in [the integration report](docs/forge-integration/README.md).


## 2026-12-10 - V0.6
- `tools/run_tests.ps1`: **304 passed, 0 failed** (new: settings/input/buses, build mode on the live world, audio director, head gaze, dominoes, free layout + migration).
- Windows exe rebuilt (128.5 MB); `tools/smoke_exe.ps1` real exit code 0 after the shutdown fix (earlier claims of exit 0 were unreliable, see CHANGELOG).
- Performance lab and demo tour run on the dev PC only (docs/PERFORMANCE.md, docs/demo/contact_sheet.png; the 243 MB avi is not committed).
- NOT tested by a human: feel of build mode, gamepad (no pad was connected: bindings are only checked in the InputMap), subjective quality of grading, domino pacing, audio mix.
# TEST REPORT

## 2026-12-11 - Sounds, duels, intro
- `tools/run_tests.ps1`: 571 passed, 0 failed (new `test_duel`: outcome rule, strings, imported sounds and models, duel poses).
- `tools/cutscene_bench.ps1`: intro and duel frames in docs/screenshots/42_* to 44_*; win +$20, loss -$25 checked.
- Not tested by a human: duel timing/fun, audio levels, intro pacing.

## 2026-12-11 - D-style townsfolk
- `tools/run_tests.ps1`: 520 passed, 0 failed.
- Visual: cast bench (docs/compare/models/cast_v11_*.png), animation sheet (docs/characters_proto/anim_sheet.png), full `tools/capture.ps1` run checked on 06_customer and 17_town_morning.
- Perf (`tools/perf_lab.ps1`, docs/perf_lab_raw_v11.txt, this PC): q1 street 50 NPC 4.87 ms avg (was 5.79 ms), saloon 2.77 ms (was 1.94 ms); triangles up ~17%, draws down. Real-hardware FPS still needs a human test.

## 2026-12-10 - Prototype D
- `tools/run_tests.ps1`: **520 passed, 0 failed** (test_character_protos now covers D). Visual: Blender and Godot studio/world/expression captures, animation video. Not measured: 26/35/50 NPC perf. Not tested by a human.

## 2026-12-10 - Character prototypes
- `tools/run_tests.ps1`: **494 passed, 0 failed** (new: test_character_protos). Visual checks: Blender renders, Godot studio/world/pose captures, animation video. Not measured: 26/35/50 NPC perf. Not tested by a human.

## 2026-12-10 - Deadpan characters
- `tools/run_tests.ps1`: **416 passed, 0 failed**. Visual check through `tools/capture_cast.ps1 v10` (standing, close, back, poses with a saloon chair). Not tested in a human play session.

## 2026-12-10 - V0.7.5
- `tools/run_tests.ps1`: **340 passed, 0 failed** (new: furniture catalogue + footprints, animal joints, V2 species in town, conversation lines/greeting, pad hints, footstep surface). The watchdog aborts in 2 s on a parse error (checked with a deliberate error).
- Exe rebuilt (132.0 MB, review folder excluded from the export): `tools/smoke_exe.ps1` exit 0; `tools/autoplay_exe.ps1` (play-through in the exported build: new game, walk, store, talk, buy, place, save, load, night, quit) all steps ok, exit 0.
- `tools/perf_lab.ps1` medium twice, `tools/capture_light.ps1` (4 profiles), comparison benches, demo re-recorded and converted to mp4.
- NOT tested: physical gamepad, audio mix by ear, real-hardware FPS on other PCs, low/high/ultra perf, fun/pacing. The boards are automated captures reviewed by Claude, not human tests.

## 2026-12-10 - V0.7
- `tools/run_tests.ps1`: **322 passed, 0 failed** (new since V0.6: one-surface characters, settings tabs + build rebinding, window/door check in build mode, WANTED portraits). Godot still logs 1-2 resources in use at exit (see BUGS #22).
- `tools/capture.ps1` full pass (no ERROR lines), `tools/capture_res.ps1` (1280x720, 2560x1080), `tools/capture_cast.ps1` bench before/after. Reviewed by Claude on screenshots: this is an automated visual check, not a human test.
- `tools/perf_lab.ps1` medium profile only (docs/PERFORMANCE.md). Exe rebuilt, `tools/smoke_exe.ps1` exit code 0 (starts to the menu and quits; no in-exe gameplay run). Demo tour recorded (2152 frames).
- NOT tested: physical gamepad, real-hardware FPS on other PCs, audio mix by ear, fun/pacing, low/high/ultra re-measure.

## 2026-12-10 — Settings and audio
- Rendered the French settings at 1280 × 720, clicked a volume slider, scrolled at 150% UI scale and clicked Back.
- Verified that all four buses mute at zero and unmute on increase. Verified train and bell routing and measured coin playback below full scale on the live SFX bus.
- Rebuilt the Windows executable and verified exit code 0 in the smoke run.
- Verified Escape returns from settings to pause before resuming the game. The full suite returned 310 passed, 0 failed, with one resource still in use at shutdown.

## 2026-12-10 — Horse art pilot
- Blender rendered the studio view and side profile. Godot rendered the revised horse and its three coat variants in the stable. The GLB has 988 triangles against a 3,000-triangle budget, with zero zero-area triangles.
- The Windows executable was rebuilt. `tools/smoke_exe.ps1` exited with code 0.
- `tools/run_tests.ps1` reported 304 passed, 0 failed. Godot logged one resource still in use at shutdown.

## 2026-12-10 — 3D asset review
- Godot 4.7.2 loaded and instantiated all 165 GLBs with mesh surfaces.
- Blender 5.0.1 rendered two views per GLB. The final mesh scan found no zero-area triangles. All 136 models with a declared triangle budget fit it.
- `tools/capture.ps1` produced 60 captures. Eight representative in-game views and all isolated render pairs are included in [the asset review](docs/asset-review/README.md).
- `tools/run_tests.ps1` reported 270 passed, 0 failed on the revised assets. Godot logged one resource still in use at shutdown.

## 2026-12-10 — Lot F partial + export
**Automated: 209 passed, 0 failed** (town map and inventory open). Captures 20-28 reviewed (store, bar menu, bank, post, map). Exe smoke run: starts, Vulkan device found, exit 0. **Not done:** full-day automated playthrough, gameplay video, human playtest, FPS on other hardware.

## 2026-12-10 — Lots C2, D, E
**Automated: 207 passed, 0 failed.** New: `test_town_sim` (residents, benches, doors, banker commute), `test_catalog` (43 drinks have icon/glass/name/recipe, mixing, stock, orders by train, parcels, bank, loan, licenses, save v2, v1 compatibility, sanitising) and all 8 counter UIs open.
**Visual**: 30 more captures (dawn/noon/sunset/dusk/night, train, benches, dialogues, store, bar menu, bank, post, station, sheriff) reviewed.
**Perf (capture, RTX 4060 Ti 1600x900)**: street 1318-2947 draws / 2.3-4.8 ms; night 670 draws / 3 ms.
**Not checked**: human playtest of the economy balance, real-hardware FPS, wheels do not rotate on the train.

## 2026-12-10 — v0.3.0
**Automated: 165 passed, 0 failed.** New `test_characters`: every archetype yields a head and a torso, is deterministic per seed, all 14 poses map to an exported animation, parts are merged into one mesh. Earlier:  New `test_buildings`: 11 buildings exist and have visit spots; navmesh path from the street to the first spot inside each building; back wall solid; doorway clear at +0.5 m and +1.5 m; hotel upper floor reachable through the stairs.
**Visual check**: 31 captures in `docs/screenshots/` (9 general, 11 interiors `in_*`, 11 entrances `door_*`), reviewed: church, hotel, undertaker, bank, sheriff, store and others.
**Perf (RTX 4060 Ti, 1600x900, vsync off, headless capture run)**: before the open town, street views 350–1105 draws, 119k–262k primitives, 467–650 fps. After: street views 929–1962 draws, 134k–322k primitives, 410–730 fps; interiors 160–1296 draws, 410–806 fps; VRAM 259 → 267 MB. The offices and barber interiors see the whole town through their windows (~1200 draws).
**Not checked**: real-hardware FPS on a modest PC, night lighting, NPCs walking into buildings (the navmesh allows it, no townsfolk yet), human playtest.

## 2026-12-10 — v0.2.0
**Automated: 60 passed, 0 failed.** New check: town buildings get colliders fitted to their mesh. The navmesh test (street spawn → seat) passes on the widened street (x ±34).
Visual check of 9 captures in `docs/screenshots/`: menu, interior, bar, stage, saloon facade, street west, street east, north row, customer with drink icon. **Not checked:** the summary illustration is not covered by a capture; real-hardware FPS with the heavier town (≈90k extra triangles).

## 2026-12-10 — v0.1.0
**Automated (`tools/run_tests.ps1`, headless Godot 4.7.2): 59 passed, 0 failed, run 3× consecutively (stable).**

| Suite | Covers |
|---|---|
| test_economy | earn, spend, overspend refusal, reputation clamps |
| test_upgrades | purchase, charge, max level, insufficient funds |
| test_save_load | round trip of money, day, reputation and upgrades |
| test_corrupt_save | corrupt JSON → .bak restore; future version rejected |
| test_localization | fr and en strings |
| test_day_cycle | prep → open → last call → report fields + goal bonus → next day |
| test_world_and_nav | world builds, player spawns, 3 tables, navmesh path street → seat |
| test_interaction | player raycast finds a keg, the prompt names the drink, the drink is picked up |
| test_customer_flow | customer walks in, sits, orders → served → pays → drinks → leaves → dirty table → mugs collected → despawn |
| test_incident | troublemaker goes rowdy → calm succeeds within 3 tries → peaceful stat → escort |
| test_ui_panels | ledger blocks input, pause pauses the tree |

**Exported build smoke test**: `builds/windows/HowToDrink.exe --headless --quit-after 600` → exit 0, no errors.

**Visual check** (`tools/capture.ps1`, RTX 4060 Ti, 1600×900): 6 screenshots in docs/screenshots, reviewed.

**Not yet tested**: human playtest of fun and pacing, FPS measurement, multiplayer (not implemented), gamepad.

## 2026-12-10 — content expansion
- `tools/run_tests.ps1`: **270 passed, 0 failed** (new: tutorial, layout, dialogue, full-day scenario, UI panels incl. layout).
- Captures 32/33 (layout) reviewed.
- Exe: rebuilt, boots 300 frames and exits 0, no error output. NOT played by a human.
- Not tested: fun/balance, gamepad (not implemented), real-hardware FPS beyond the dev RTX 4060 Ti.

- V4 first convergence pass returned 349 successes and zero failures. The dedicated smoke exercised 74 catalog entries, including ceiling placement.

- Consolidated V4 at upstream `a5abbd6` passed 353 tests. The historical headless suite still logged one resource at exit. The Windows QA scenario covered 74 articles and furnished save/load, exited 0 and logged no remaining resources. The production executable smoke also returned 0.
