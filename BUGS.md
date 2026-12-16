## Skyline, Ultra, loading, inventory (2026-12-16, 2)

- FIXED: far canyon read as a grey wall around the town; co-op partner had no arrival cinematic; white squares in the street.
- Known: the loading bar moves in steps (the town is built on the main thread), and the engine's own start before it shows the painting without a bar.
- Known: on the building posts the wood grain runs across, not along.
- Known: "Host my saloon" continues a save, so it has no arrival cinematic (by design).

## Co-op without opening a port (2026-12-16)

- FIXED: the UPnP code showed raw keys (NET_ROUTER_*), and its result was lost when it came before the town had loaded.
- Known: needs UPnP on the host's router and a public IPv4. Otherwise: another host, Tailscale, or later a relay (Steam).
- Known: Windows asks to allow the game through the firewall at the first hosting; refusing blocks the friends.
- OPEN: intermittent tests, test_raid_world "the clock runs out" and test_story_world "the photo hangs" (3-frame waits suspected, cause not confirmed).
- Known: a crash leaves the mapping on the router until the next hosting.

## 2026-12-15 (8) - Weed garden lot C

- Still no back door to the yard (see TASKS).
- test_raid_world "the clock runs out" failed once (3 frames may be short); passed on rerun.
- Doc Hempley stands outside the fence: behind the palisade he is only reachable from the outside corner.
- Co-op client: Doc's gift is forwarded, but the packet appears in the client's hand only if the host still had it to give (no reply RPC).

## The weed garden (2026-12-15, 7)

- Known: no back door: the yard is reached by walking around the saloon (open front corners).
- Known: the watering bucket never empties (one trip waters every bed).
- Known: red eyes rebuild a character's merged mesh (one-off, like the tonic cure): a small hitch when a customer lights a joint.

## Art direction pass (2026-12-15, 6)

- Known: the heat haze is a screen-space band around the horizon (no depth): a near character crossing the horizon line wobbles a little too.
- Known: the poster grade is a CanvasLayer at -2 on every scene with DayNight; menus without DayNight do not get it.

## A real sunset (2026-12-15, 5)

- Known: the sun sets along -x (west end of Main Street); looking east down the street you only see the long shadows, not the disc.
- Known: the morning sun also rises lower and slower (same curve).

## Slap on left click, the new train (2026-12-15, 4)

- Known: the train's collision moves through its parent, so riders are carried by `Train._carry` (local player only, on the floor). A rider in mid-jump is not carried and lands behind.
- Known: a player standing on the rails is shoved aside by the moving cars (depenetration), not knocked down.
- OPEN (pre-existing, not from this change): `test_raid_world` "the clock runs out: the till is robbed" fails every run: during the fourth raid `Game.ui_blocking` is on (a modal is open), so `Raid._process` never counts down. Same result with the previous train.gd. To investigate: which panel opens around day 35 in that test (the uncommitted UPnP work in net.gd is a suspect).
- Known: other models that reuse train_loco (fair, Vandermolen, ending marks, story director) still place their smoke at the old stack height.

## Finishing the open list (2026-12-15, 3)

- FIXED: `test_raid_world` till check passes again.
- FIXED: a reload refilled the day's mine nuggets (the count was not saved).
- FIXED: thrown items could not be picked up and were local only in co-op.
- Known: the rolling mine cart is a moving StaticBody (tweened). A player standing on its track gets pushed through, not shoved aside smoothly.
- Known: in co-op, a partner's thrown item cannot be picked up on my machine (only the thrower's copy can be).
- Known: poker is against the dealer only; the regulars do not play poker hands.

## Woman of Iduna (2026-12-15)

- Known: from the front, the black headband over the black bun reads more like a small cap than a band.

## Dropping things (2026-12-14, 8)

- FIXED: the drop key on the tray threw every glass at once ("it goes to 0").
- FIXED 2026-12-15 (was known): thrown items are local only in co-op, and they cannot be picked up again (they break or vanish after `ThrownItem.LIFETIME`).

## Upstairs / co-op / blood (2026-12-14, 7)

- FIXED: the player was airborne all the way up every stair (`_step_up` stepped on the ramp collider every frame).
- FIXED: hotel upstairs windows walled up with a slit (lining holes, one per column); any building with stacked windows.
- FIXED (co-op): a slap on a customer was only seen by the slapper; a client's mine nugget was erased by the host's state.
- Known: FX particles' `scale_amount` has no effect on screen (every FX quad draws about 1 m wide). The blood kinds size the quad itself (`"quad"` key). The older kinds (dust, splash...) were left as they are, because they have always looked that way.
- Known: through the vertex-colour ramp, newborn blood particles drew black for a few frames in captures. Blood uses a flat material colour instead, so it does not fade out.
- Known: the saloon corridor upstairs has a small white square floating near the trusses (seen in docs/look/climb/saloon_corridor_02.png); not investigated.

## Cellar casino (2026-12-14)

- Known (by design): leaving a blackjack hand before it is played out forfeits the stake on the felt. Leaving mid-roll or mid-spin loses nothing, because the bet is settled when it is placed.
- Known: in co-op, only the host's machine has the tables in sync; a client plays its own tables, with money forwarded through `Game.gamble`.
- Known: the card table model carries a few blank cards of its own in the middle of the felt; they stay visible during blackjack.

## Free darts (2026-12-14)

- FIXED 2026-12-15 (was open, pre-existing): `test_raid_world` "the clock runs out: the till is robbed" now fails every run (was flaky before); reproduced without the darts change.
- Known: on a co-op client, reactions of the host's customers to a dart are played on the local puppet only (each machine flies the dart and reacts on its own; nothing goes through Game).

## Owner playtest round 2 (2026-12-14)

- FIXED: a bar-style stool stood in the saloon doorway after buying the piano (piano stool placed in hall coordinates under the turned piano node).
- FIXED: cellar barrel table still in the way off the stair foot.

## Broom and tray (2026-12-14)

- Fixed: sweeping showed beer-mug icons (the "foam" FX texture beer_foam.png is a mug icon; the beer taps and the fair still use it on purpose).
- Known: shards are not saved (the stain is): after a reload the stain is there without its broken glass. Outside the saloon hall a broken glass leaves no stain and its shards fade.

## Blocked walks (2026-12-14)

- FIXED: chair in the saloon doorway line; cellar barrel blocking the way (barrel table on the walk + pushed props left their collider behind + handrail end and cask pinching the stair foot).

## Veiny forearm (2026-12-14)

- Known: the forearm is drawn in the world (not a separate viewmodel layer): very close walls could clip through it at a gallop.

## Concept buildings (2026-12-13)

- Fixed: 18 cm lip in the new bank doorway; street lamp standing on the new hotel steps; hotel stair foot and the banker's way blocked by props.
- Known: hotel sign is dark text on a cream panel (the sheet has cream letters on red); hotel upstairs keeps two rooms (sheet: four); bank and hotel doors are the single SwingDoor (sheet: glazed double doors); houses are exterior only.

## Owner playtest 1 (2026-12-13)

- Fixed: every town counter was dead (`GameUI` never joined the `"game_ui"` group). Tests called `Services.open` directly and missed it; they now press the counters.
- Fixed: cutscenes opened on an opaque black veil (sheriff day 1 at closing, delegation, Vandermolen).
- Fixed: customers lingered after last call; progress lost when quitting mid-day; floor lips needed a jump; the wash tub stood on the customer side; the balcony bench was inside.
- Known: the shared `%TEMP%/htd_tests_*.txt` log of `tools/run_tests.ps1` is overwritten when two sessions run tests at once.
- Known: the horse never moves by itself in code; the owner's "it goes away" needs a repro (docs/PLAYTEST_1.md C1).
- To reproduce: "red bunting removes the texture" (B2), "boarded windows" in the saloon (B4).

## Alpha finalisation (2026-12-13)

- Fixed: the pre-playtest driver wrote the 8 endings into the real user profile (user://profile.cfg); the file did not exist before and was removed; the driver now backs up and restores it.
- Fixed: debug console text unreadable over the HUD cards (now on a dark plate).
- Known: ending pictures (assets/ui/endings/*.jpg) show a grey placeholder plaque in the street.
- Known: the rider is not drawn (first person only); a parked horse blocks the player but residents walk through it (layer 6 by design, avoids NPCs getting stuck).
- Known: exported templates refuse a scene path on the command line, so the exe smoke uses the menu and `-- --autoplay`.

## Saloon upstairs

- Known: upstairs windows show the facade's dark panes from inside (no view out).
- Known (test harness): "Lambda capture ... was freed" errors after test worlds are freed (GameUI / SaloonWorld lambdas connected to Game signals); a runtime SCRIPT ERROR does not fail run_tests.ps1 (only parse errors do).

## LOT 5

- Fixed: Fair stalls / poles / podium and ending marks were not navmesh obstacles.
- Known (pre-existing, harmless): "1 resources still in use at exit" after the test run = a `door_creak.wav` playback still alive at quit.

## LOT 4

- Fixed: failed-event retries (train, bank, market, election) could still roll in free play after the ending.

## Fair staging

- Fixed 2026-12-13: HUD notifications showed after/over cutscenes (ordinary ones now dropped, important ones held).
- Fixed 2026-12-13: the daily HUD goal "Serve 3 + 2 x day" is now capped by the saloon capacity (`Game.serve_goal`).

## Slice 8

- Fixed: Ambrose's, Hattie's and the council's signatures could be lost for good (Bessie days 3-5 only, tonic "accept", no election retry).
- Known: the Fair finale is staged with notes and FX only (no train animation into the trough, no Governor NPC yet).

## North row redesigns

- Minor: the undertaker skeleton's eye sockets read a bit like sunglasses; small steps show under the general store's side eaves.

## Boot splash

- Fixed: the loading splash showed the logo cropped (Godot 4.4+ reads the legacy `fullsize=false` as "no stretch").

## Chapel

- Fixed during the rebuild: a frontispiece sill beam crossed the doorway at 1 m and cut the navmesh (found with a navmesh grid probe).
- Known: the organ gallery and the bell tower are decorative (no stairs); window openings in the room lining are rectangular, so the plaster corners above the pointed arches show inside.

## Election tally

- Fixed: the election tally (`Game.votes`) was runtime only; only won/lost survived a save. `election_end` now stores it in `story.votes_saloon` / `votes_baron` (sanitized on load).

## Town spacing

- Fixed: `test_town_sim` read the bubble of a resident that had none yet (intermittent script error at the end of the suite).
- Watch: event walk-offs that use fixed distances (e.g. leaving 14 m east) may now end in view; tornado funnel crosses a longer street in the same time.

## Saloon exterior

- The upper storey and balcony are decorative (no stairs inside yet). Fixed 2026-12-12: the HOW TO DRINK board was too small to read from across the street.

## World visibility by distance

- Fixed: fixed-size labels displayed street conversations at long range, and hiding the entire furnished room at 16 m caused visible pop-in through openings.

## Windmill rotor

- Fixed: the rotor extraction's height cutoff left lower blade faces in the static tower. The extraction now filters by depth and radius around the axle.

## Sheriff and ranch stables

- Sheriff: a ceiling lamp hangs inside the jail cage (shared ceiling lamps); no brick chimney stacks behind the false front; the star sits over the door, not on it.
- Ranch stables: no resident works there yet (work spot only); the front-left horse only shows within 16 m (far interiors hidden).
- Pre-existing: a street bench at (12, 0, 12) stands at the foot of the sheriff porch steps; the bank, Gazette and one more rug sit at floor height 0 under the interior floor (invisible).

## Dusty Spur station

- The clock only has hands on the street face; the back face (platform side) is blank.

## Build-mode exit

- Fixed: pressing the layout shortcut exited build mode and then reopened it in the same input callback.

## The stable

- The horse looking out of the front left box is only visible when the player is close: far interiors are hidden (existing culling).
- The interior has the shared flat ceiling with beams, not the concept's open roof trusses.

## The Dusty Creek Gazette

- The editor (resident Lucas Brandt) still wears the merchant archetype's hat, not the concept's flat cap and suspenders.
- The windows show plain glass, not the concept's warm lit panes in daytime.
- The printing press is decor only (no interaction).

## Slice 7 Nation, Vandermolen, sabotages

- The barricade, the golden train and the stalls have no collider (decor); the golden train stands on the sand next to the rails.
- Envoys, the baron, the band and the rats move by tween (no avoidance); the rats use the cat model, shrunk and painted tin grey.
- The election tally is runtime only: a reload restarts the day (as every mid-day save).

## Town buildings style pass

- Fixed: the stable (town_shed) had no walls or roof; the store and barber had no roof.
- The stable interior is smaller than before (7 x 3.7 m instead of 7.8 x 4.6 m): the old volume included the roof overhang. The horses fit, but it is tight.
- The water tower, windmill and fence get their colours from the centre UV of each face of the old texture: a face that crossed two colours of the atlas takes one of them.
- The saloon facade and the furniture still use the painted wood textures (`Visuals.TEXTURES`), while the town buildings are now flat colour, as the style sheet asks. Owner decision pending.

## Saloon art pass

- Fixed opaque-looking interior panes. The saloon now uses a separate, low-opacity interior glass surface.
- The photographer's frame still displays the bundled saloon illustration.

## Slice 6 Robberies

- Passengers, the Gentleman and Amos move by tween (no avoidance); the trap-to-trough arc goes through nothing solid only because the spots are hand-placed.
- The Gentleman stays at the bar only while the saloon is closed; if the morning ends before he is served 3 times, the notebook is lost for that day (the duel at 17:00 is still possible).
- While the train robbery runs the whole town clock holds (prep and open day), so a robbery during opening hours lengthens that day by up to 90 s.
- The stolen locomotive is decor only: the next day's trains still run with a locomotive.
- Robberies have no own SFX (whoosh, thud, paper, door creak, whistle reused).

## Slice 5 Tornado

- Shutters, debris and the funnel have no collider (interact-only). Barrels brought inside are solid (fixed).
- Roof debris uses a downward ray from a hand-picked x; the piano/cow interaction is a column from the street to the roof, reachable from the porch below.
- Fixed: the walking Ezra stays home while he is in his tub. Fixed: the funnel waits for an audience (seated customer, 25 s of open doors, 120 s max).
- Standing in the funnel's path, a dust puff or the funnel wall can fill the screen for about half a second.
- Flying props pass through roofs and walls (no collision on their path); the wind sheet only switches off inside the saloon, not in other interiors.
- Slow-motion beat changes `Engine.time_scale` for 1.1 s real time; another system setting it in that window would be overridden at the end.
- The tornado does not hurt the player in the street; flying props vanish into the funnel instead of landing (the debris is a fixed list).
- No hat tilt / horizontal hair on seated customers (not cheap with the current character rig).

## Slice 4 Tonic quest

- The guide, Quackenbush and Amos move by tween (no avoidance); the chase loop around the stable is hand-placed and not checked by eye for clipping.
- Cured customers rebuild their character mesh (apply_look) once: a one-frame hitch is possible with many green customers.
- The day-6 calendar entry `tonic_start` is not in `Story.ACTIVE`: day 6 can still roll a random event on top of the quest.
- The 3rd-day closure only closes the doors when the player opens them; the morning (shops, bank) still works.

## Slice 3 Monday Raiders

- Raiders and bandits move by tween along navmesh points (like Cornelius): no avoidance, they can pass through people.
- A served raider sits on the ground (SIT_DRINK lowered 0.45 m): may clip into the boardwalk.
- The day-26 "big raid" and the pie cannon are not built; Act III horses are skipped ("they forgot the horses").
- "Flour" does not exist in the game: wheat beer crates stand in for it in ambushes.
- The post office courier (stable) delivers ambushed crates whole, bandits or not.

## Slice 1 Act I

- Fixed in slice 2: saves past day 6 without Ezra's plan now get it on load; Cornelius and the inspector follow the navmesh.
- Cornelius and the inspector still move by tween along navmesh points: no avoidance, they can pass through a customer.
- Bessie's encore spots reuse the bank porch offset on other buildings: not checked by eye, she may float or sink a little.
- Fixed in slice 3: the love letter button now leaves the talk window once the letter is delivered.

## Duels and intro

- Toast notifications stay visible during cutscenes.
- The duel moves the player to the street; customers in the saloon keep waiting meanwhile.

## Warm environment look

- Forge boulders and cacti keep their vertex colours (not tinted to the new terracotta palette).
- 3D cloud props (town_cloud) stay grey-cream puffs next to the painted streak clouds.

## RAW WESTERN UI skin

- Button focus is still a straight cream rectangle (StyleBoxFlat), not hand-cut like the planks.
- Rye remains in 3D signs (interiors, saloon_world, town_sim); UI no longer uses Rye or Source Sans.

## D-style townsfolk

- Under the saloon's blue fill light the big white eyes read bluish up close (06_customer.png).
- UI portraits still show the old faces.

## Asset Integration V3

- The normal quit flow stops WAV playbacks before freeing the scene. The direct headless suite still reports a resource at exit.
- TownSim now frees never-spawned residents on teardown. The Windows QA cycle reported no leaked object or remaining resource.

## Asset Forge integration

- The pilot enables vertex colors explicitly on imported Forge materials. Check the visual match with the textured counter return before extending the swap.

- #16 FIXED: exported build crashed at exit (heap corruption, 0xC0000374) after the audio/FX commit; cause: orphan CPUParticles3D created only to read its mesh. Verified with tools/smoke_exe.ps1.
- #17 open: wall furniture can overlap windows/doors (no collider to test against); the navmesh check covers table seats only.
- #18 open: LookAt-style head gaze needs a human eye on all body types (checked on a cowboy only).
# BUGS / KNOWN ISSUES

- Prototypes (phase 1): raised arms pass through the poncho of variant C; total height 2.1 m with hat (doors not checked). See docs/characters_proto/REPORT.md.

- Characters restyle: UI portraits were not regenerated and still show the old faces.

V0.7 entries:
- #17 FIXED (V0.7): wall pieces are refused over windows and the door (`BuildMode.hits_opening`); pieces placed in older saves are not moved.
- #22 open (info, seen again in V0.8 as "2 resources"): "1-2 resources still in use at exit" in the test run (ui click / shop bell stream playbacks); exe exit code stays 0.
- #23 open (tone): V12 key art (loading screen) shows a card table with poker chips; the POKER wall plaque uses tally marks only. Owner to confirm.
- #24 FIXED (V0.7.5): `tools/run_tests.ps1` polls the log and stops at the first parse/load error (exit 2) or after 15 min (exit 124).
- #25 FIXED (V0.7.5): `tools/demo_mp4.ps1` converts it to a 33 MB mp4 with the portable FFmpeg (both files gitignored).
- #26 FIXED (V0.8): saloon stutter at 36 NPC = customer spawn hitch (`CharacterVisual.apply_look` read 93 surfaces back from the GPU). Part arrays cached, model pruned out of the tree: 17.2 -> 7.0 ms per spawn, worst frame 26 -> 7-17 ms (docs/PERFORMANCE.md).
- #27 open (info): "1 RID allocations of type GodotBody3D leaked at exit" after a play-through (engine and exe); exit code 0, no heap corruption. Same family as #22.

| # | Severity | Issue | Status |
|---|---|---|---|
| 1 | Low | Customers don't avoid each other and can overlap while walking. | Open (TASKS #2) |
| 2 | Low | A stuck customer teleports to its target after about 4.5 s (by-design fallback, visible if it happens on screen). | Accepted for now |
| 3 | Low | Saving mid-day stores only persistent progress; loading restarts that day in PREP. | By design, documented |
| 4 | Info | The headless test run prints "ObjectDB instances leaked at exit" from static UI and material caches. Harmless. | Accepted |
| 5 | Low | Rebinding changes only the primary key; arrow keys stay as alternates. | Open |
| 6 | Info | Host/Join buttons are disabled until co-op (phase 6). | Planned |
| 7 | Info | No custom exe icon yet. | Backlog |
| 8 | Low | Building colliders are full bounding boxes, so porches cannot be walked on. | Fixed in 0.3.0 (trimesh colliders) |
| 9 | Info | "Parse JSON failed" in test logs: came from `JSON.parse_string` on the deliberately corrupt save of `test_corrupt_save`. | Fixed (JSON.parse by code) |
| 10 | Low | Ref-model booleans are imperfect on non-watertight meshes: Godot lines every interior with its own walls and ceiling to hide gaps. Some window openings show thin frame edges. | Accepted |
| 11 | Low | The hotel stairs are 42 deg steep (run shortened to fit the 5.5 m deep lobby). | Accepted |
| 12 | Info | Offices map now opens the town map. | Fixed |
| 13 | Low | `draw_texture_rect` showed the V11 sprites as white boxes; the map uses TextureRect nodes instead. Cause not investigated. | Worked around |
| 14 | Low | Train wheels do not rotate; barber, undertaker and stable have no counter UI; customers do not reserve stock. | Open |
| 15 | Low | Some imported props and trim pieces contain coincident triangles with differing orientation, materials or UVs. | Recorded in the asset review |
| 19 | Visual | The stable horse had a blocky muzzle, tube legs and disconnected-looking joints. | Rebuilt for the horse pilot |
| 20 | UI | Settings opened behind the main-menu controls after a preference change and could extend below the window. | Fixed |
| 21 | Audio | Wind, train and bell bypassed category sliders and several cues were too loud. | Corrected routing and source gains |

Fixed in 0.1.0: the factory-startup cube leaked into table.glb (tables rendered as solid boxes); the tap labels overlapped; the nav test was flaky (async region sync).
- #15 open: gamepad unsupported; white-box cause of draw_texture_rect on the map not investigated.

- The V4 suite now uses the normal audio shutdown path. The convergence run completed without the previous remaining-resource warning.

- Ceiling furniture used to reload at the generic 3 m clamp. It now restores the shared ceiling anchor and passes the furnished round-trip test.
- The headless suite can retain a WAV playback at exit. The Windows QA lifecycle returned 0 without a resource report.
