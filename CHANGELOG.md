## 2026-12-16 (4) - Save slots, credits, demo, curiosities, stories, music, co-op V2

- Three saloons can be kept: "My saloons" in the menu (play, delete), a new saloon takes a free place or asks which one to replace. Continue takes the last one played. The existing save stays in place 1.
- Credits screen. Demo build (days 1 to 3, `tools/export_demo.ps1`); its save carries on in the full game.
- "Good to know" tips: 18 short texts shown once each, when the thing they explain starts to matter, after the first-day guide.
- Twelve curiosities hidden around town, with clues in a new inventory tab; 8 $ each, 250 $ for the set, an achievement.
- Six regulars (Gus, Clem, Billy, Nora, Pip, Cornelius) tell their own story in three chapters as they warm to you, and ask for a decision at the end. An achievement.
- Music: the street by day and in the evening (one piece, then silence), raids and robberies, the Fair, and a second tune for the saloon piano from 18:00. All original (tools/audio/generate_music.py).
- Co-op: guests now see the hired staff and the story's people, read the host's notes, settle troublemakers (dialogue, broom, lasso; no duel) and arrange the furniture. Curiosities and stories are shared.
- Garden: 18 / 26 / 34 % of the customers ask for a joint (was 20 / 32 / 44 %).
- Store texts FR / EN, content survey and AI disclosure drafts in STEAM_RELEASE.md (the old "no gambling" was wrong); five 1920x1080 shots in docs/steam/.

## 2026-12-16 (3) - Weed garden: back door, Doc in reach, numbers retuned

- A back door in the hall, between the keg rack and the stage, opens straight onto the yard (the longhorn skull now hangs over it). No horse goes through. Build mode keeps the way clear; in an old save, furniture in the doorway is moved or put back in storage.
- Doc Hempley stands in the open path along the back wall: reachable from the yard, the corner and the back door, palisade or not. The yard's names no longer show through the wall.
- Balance, measured over 60 simulated days (tests/garden_balance.tscn): garden levels 2 and 3 used to LOSE money because demand stayed at 20 % of the customers. Now 20 / 32 / 44 % ask for a joint at level 1 / 2 / 3.
- Smell per night: sprout 0.5, young 1.5, ripe 3 (was 1 / 3 / 5); a joint sold 1 (was 2). Mayor's cut 20 % (was 30 %); refusing him doubles Amos's odds (was x1.5).

## 2026-12-16 (2) - Skyline, real Ultra, loading screen, inventory, co-op intro

- Horizon: the nine flat far walls are gone. Separate eroded ranges (mesas, towers, stepped buttes) stand in two hazy rings with sky between them; the nearer mesas and buttes are rebuilt with buttresses, scree and calmer strata. The ground now runs past them.
- Ultra is really more detailed: wood grain and relief on the town, relief on floors, street and cliffs, wheel ruts, pebbles, dry grass and scrub, sun shadows over the whole street (150 m, 8192 map), bounced light, five shadowed lanterns, a crisper picture with far less film grain. High gets a third of the ground detail.
- The white squares floating in the street were dust without a texture: now soft specks.
- New loading screen: full-screen painting and a bar of beer that follows the real build, from the first second of the game to the menu, and into the saloon. Joining a friend shows it too.
- New inventory: tabs (drinks, pantry, glassware, gear, papers), slots with counts, and a card for the selected piece (price, recipe with what you have, uses).
- Co-op: a friend who joins on the first morning now gets the arrival cinematic (only the host had it).
- Hotbar: icon for the darts.

## 2026-12-16 - Co-op on the internet without opening a port by hand

- Hosting asks the router (UPnP) to forward UDP 24565 by itself, and removes the mapping when the session ends.
- The host gets a notice with the address friends type in; the pause menu keeps it, with a "Copy the address" button.
- If the router refuses, or the provider shares the address (CGNAT), the game says so and what to do instead.
- Co-op panel texts updated (they still asked to open the port by hand).

## 2026-12-15 (8) - The weed garden, lot C: the town notices

- Doc Hempley, a travelling remedy man, parks his wagon behind the saloon on day 3: the garden upgrade opens then, and his first seed packet is free. Talk to him again for growing tips.
- Smell gauge (HUD chip "ODEUR %", also on the drying rack): growing plants add to it every night (sprout 1, young 3, ripe 5), each joint sold adds 2; 60 % of it is still there the next morning.
- Sheriff Amos: from 35 % smell he may search the yard in the morning (30 % chance, more with a stronger smell): 25 $ fine and the ripest plants "taken for analysis". He stays in the yard that day to explain himself.
- New upgrade "Hide the garden" (120 / 200 $): level 1 a tall stake palisade (smell x0.6, Amos takes a third), level 2 rows of corn (smell x0.3, Amos finds nothing to take). New models palisade and corn_stalk.
- After 6 joints sold, Mayor Vandermolen waits in the yard: pay him 30 % of every joint and Amos never comes; refuse and Amos comes half again as often.
- Saved (weed_town) and synced in co-op; weed_answer and take_doc_gift go through the host.

## 2026-12-15 (7) - The weed garden (lot A + B)

- New upgrade "Weed garden" (150 / 230 / 340 $): a fenced yard behind the saloon, open at both front corners, with 4 raised beds per level (12 max), three seed sacks, the trough and its bucket, a drying rack and a rolling table.
- Three strains of beuh: Desert Dust (2 days, 2 joints, 6 $ a seed), Old Cactus (3 days, 4 joints, 10 $), Sheriff Kush (4 days, 7 joints, 18 $, grows tallest).
- Loop: buy a seed packet, plant it, water it once a day with the bucket. Overnight a watered plant grows; two dry nights kill it. Harvest onto the rack, dry by morning, roll joints at the table.
- Joints: smoke them like a cigarette. Every puff gets you high: colours swell, you walk a little slower, and past about 4 puffs your eyes go red (the edges of the view go bloodshot, co-op partners see your red eyes).
- Customers ask for joints (1 in 5 once the garden is open, 16 $ + tip). A stoned customer gets red eyes, makes no trouble that night, stays longer and gets the munchies: one more order instead of leaving.
- Fixed: the French text of the gun perk (duel draw time) was cut off at an unquoted comma in strings.csv.

## 2026-12-15 (6) - Art direction pass: poster western

- The sun rises and sets right down the axis of Main Street: from the east end you watch it sink between the mesas at the end of the street.
- Contre-jour: with a low sun the shaded sides sink to a dusky violet and the sun hits harder, so buildings and people read as silhouettes; the haze glows a little towards the sun.
- Clouds: long flat streaks low over the horizon, drawn across the sun, gold underneath at sunset. The 3D clouds are flattened into bands with a flat poster tone.
- Poster grade over the 3D view: light posterize, warm vignette and film grain (the HUD is not affected).
- Heat haze: the horizon shimmers in the hot hours (about 10:30-17:30), outdoors, High and Ultra only. Dust motes glow in the low sun.
- First launch: Ultra on a dedicated graphics card, Medium on an integrated chip, Low on a software renderer. Existing settings files are kept.

## 2026-12-15 (5) - A real sunset

- The sun now sets for real: a huge yellow poster sun hangs low over the west end of Main Street from about 16:45, sinks behind the mesas and the horizon (it is cut, it no longer fades), and leaves a band of fire on the horizon into dusk.
- The sun stays low longer (elevation curve to the power 1.6): the big sun lasts most of the first hours of the evening instead of 15 real seconds.
- Golden hour and sunset sky keys are a deeper orange so the yellow disc stands out.

## 2026-12-15 (4) - Slap on left click, the new train

- Slap: with the empty hand, a left click on a person slaps them (E still talks and serves). The slap key (F) now works with a tool out: it puts the tool away first. A glass in hand still blocks it.
- Train remodelled: green 1870s locomotive with a balloon stack, box headlamp, bell, brass domes, slatted red cowcatcher and a red cab; yellow coaches with open windows, benches inside, a clerestory roof and end platforms with railings and side steps; a red boxcar with a sliding door and a ladder; red-spoked wheels with counterweights.
- The train is solid: jump on a coach platform (side steps) and ride it out of the station. Near the town's east limit you jump off beside the track.
- Thirsty passengers: while the train stands in the station, 2 passengers (3 with a good reputation) lean out of the coach windows on the station side and call for a drink. Hand it up for double the menu price. In co-op a served passenger is served for everyone.

## 2026-12-15 (3) - Finishing the open list (owner: "finish ALL of that")

- Journal: the Iduna quest has its own section. Later rewritten as two paper pages from the mockup (act and objective on the left, evidence, plans and payments with stamps on the right).
- Confrontation with Vandermolen: letterbox bars, his portrait on paper (rendered from his 3D look), the endings as planks. Every portrait is now a live 3D bust, and the old painted portraits are no longer used.
- Guns: each revolver has its own draw time in duels (best owned revolver used), and a long gun adds 15 s to the raid clock. The gunsmith shows the perk.
- Hygiene inspection: unswept glass shards count against you.
- Thrown items can be picked up again (E with an empty hand), and in co-op they fly and land on every machine.
- Co-op: slaps on townsfolk and staff are seen by everyone.
- Act II: Rosalie arrives on day 4 and plays the piano in the evening (customers wait longer); Sunday train party on day 6 (more customers, bigger tips); moustache contest (moustached customers pay double).
- Tutorial: a bouncing arrow over the keg, the sign, then the first ordering customer.
- Real poker in the card room (talk to a regular, "Poker for money"): five-card draw against the dealer, mark cards to swap, one draw, best hand wins even money.
- Mine: the coal cart rolls along the rails to the sorting shelter and back. The vein count is saved, so a reload no longer refills it.
- The Windows exe has the game icon. Removed the dead 2D DartsGame.

## 2026-12-15 (2) - Iduna's recruitment, a troll quest (owner request)

- Sister Adaeze's bun is now a dark pinkish bordeaux (`5a1a2e`).
- New quest from her ("Does Iduna need anything?"): Iduna needs men... to refuse them. Go and tell 3 men in town that Iduna has chosen them (new talk option "Iduna has chosen you." on every man of the roster). Each one falls for it with his own line (the Reverend too). Come back: she refuses all three, best day of her year, +$30, a bit of reputation and her friendship.
- Logic in `Game.iduna_start / iduna_recruit / iduna_finish` (story flags, saved, forwarded in co-op); `Residents.WOMEN` lists who cannot be chosen.

## 2026-12-15 - A woman of Iduna beside the church (owner request)

- New resident Sister Adaeze (`Residents.ROSTER`, id "adaeze"), a woman of Iduna, a made-up religion for women only. From 08:00 to 18:00 she stands in the street beside the church door, facing passers-by; she has no building of her own (new optional `post` key, handled in `TownSim._go_work`).
- Her look: new archetype `iduna_sister` (black dress and top, black bun, dark skin). New townsfolk parts generated in tools/forge/families/townsfolk.py: `Hat_Headband` (flat band with gold stud earrings) and `Acc_Collar` (high white collar). Archetypes can now set their own `skin` list.
- Lines in English and French (JOB_IDUNA, HINT_IDUNA, DLG_ADAEZE_1-3 and _F).

## 2026-12-14 (8) - Dropping things off the tray, one glass at a time (owner request)

- The drop key with the tray in hand used to throw every glass at once, so the tray went to 0. Now it throws only the top glass (`Tray.throw_top`), as a fragile glass that breaks on the floor. The tray and the rest stay in hand, and the hotbar count goes down one by one.
- Dropping the empty tray puts it away: a drink waiting in slot 1 comes back to the hand.

## 2026-12-14 (7) - Upstairs fixed, co-op holes closed, blood (owner request)

- Upper floors: walking up a stair no longer hops every frame. `Player._step_up` treated the stair ramps (saloon, hotel, cellar) as a step, lifted the body, so the player was airborne all the way up (camera dips, no footsteps). Walkable slopes are now left to `move_and_slide`.
- Hotel upstairs: the windows were walled up, with only a 5 cm slit open. The interior lining (`Interiors._wall`) cut one hole per column, so a ground-floor window under an upstairs one closed the upper one. Every building with stacked windows is fixed. The hotel lobby ceiling now shows planks instead of the parquet of the floor above.
- Co-op: a slap on a customer is replayed on every machine (`Net.slap`), so the knock-out is seen by everyone. A gold nugget picked by a client in the mine is paid on the host (`Game.mine_gold` is forwarded; the vein count is shared).
- Blood: a red spurt of particles (`FX.blood`, kinds "blood" and "blood_drops") on a slap (it flies off with the hand), on a dart hit (out towards the thrower), and in the duel (out of the loser's back, or onto your lens when you lose). In co-op, each machine plays it from its own copy of the hit.

## 2026-12-14 (6) - The cellar casino: bet it all on dice, roulette and blackjack (owner request)

- The card room is now a real gambling den. Every game is played for the owner's own cash, with chips (+5, +25, +100), Clear, and ALL IN at any time. The last stake is kept for the next round. Rules and payouts are in `Gamble` (scripts/data/gamble.gd); money goes through `Game.gamble` (not takings, not expenses).
- The game is played in the world (`GambleTable`, scripts/ui/gamble_table.gd): the camera sits at the table, and a small panel at the bottom holds the stake and the buttons. Short rounds of a few seconds.
- Dice: Snake-Eyes Sam sits on a stool by his barrel. Two modelled dice each are thrown onto the barrel; the higher total takes the pot, and a tie gives the stakes back.
- Roulette: a new table by the back wall, with a croupier. A European wheel (37 coloured, numbered pockets) and a ball that spins and drops into its pocket. Bet on red, black, green (0), even, odd, 1-18, 19-36 or a single number (35 to 1). Chips are stacked on the felt pad of the bet.
- Blackjack: the free chair at the felt (or "Blackjack for money" when talking to a regular). A dealer sits in the fifth chair, and the cards are dealt as 3D cards on the felt to you, Jack, Penny, Abe and the dealer. Hit or stand; the regulars play to their nerve; the dealer draws to 17. A natural pays 3 to 2. Each hand's total and result float above it.
- The Memory game is gone from the cellar. The no-stakes Twenty-One duel and its challenges stay in the regulars' talk menu, and Mr. Brimstone's pact game is unchanged. The house rules slate now reads "Bet it all. Win it all."

## 2026-12-14 (5) - Free darts in people's mouths (owner request)

- New hotbar tool "Darts" (slot 4, always there): a fistful of darts in the hand, E / left click throws one where the crosshair is, anywhere (`DartThrow`, scripts/interaction/dart_throw.gd). Sober, it lands where you aim (the gravity drop is compensated); drunk, it scatters. Darts stick in walls, beams and tables (25 s, at most 20 around).
- On a customer, a townsman, the staff or a co-op partner: in the mouth ("In the mouth!", they yelp "My tooth!", "Mmmpf!"...), in the head, or in the body. The dart stays planted and follows them for 6 s. Three darts in the mouth in a row and they go down like after three slaps (stars, back up after 5 s). With darts out, clicking a person throws instead of serving / talking.
- Co-op: every dart is flown on the other machines too; a partner's dart in your face sticks in your view for a moment ("Pete planted a dart in your mouth!"). Partners get a dart-only hurtbox (physics layer 7).

## 2026-12-14 (4) - Mr. Brimstone, the devil's pact (owner request)

- From day 13, at 21:00 on an open evening: thunder, the lamps turn red, Mr. Brimstone (coral velvet dinner jacket, black satin lapels, black shirt and bow tie, short crop, small horns, red aura: InfernalAura) walks in and waits at the bar with a burning drink. E: his offer (sign: +$250 and reputation now, half the till taken 7 days later; refuse: a little reputation; or play him at Twenty-One for it). Unanswered, he comes back the next night. New parts Hair_Crop, Acc_Lapels, Acc_Horns in townsfolk.glb; sounds thunder, hellfire, devil_sting, pact_seal.

## 2026-12-14 (3) - Co-op V1, the arrival on horseback (owner request)

- Co-op (`Net` autoload, scripts/autoload/net.gd): ENet, host authoritative, up to 4 players. Main menu "Play together" (`CoopPanel`): your name, host your saved saloon or a new one (your LAN address is shown), or join by address (port 24565; over the internet the host opens it on the router). The host's saloon is played: clients get its save and live state (`Game.net_state` / `apply_net_state`, every 0.5 s), never move the clock nor save; every Game mutator they call is forwarded to the host (`Net.forward` at the top of each, `Net.FORWARDED`). Customers are the host's: clients see puppets (`Customer.puppet`, snapshots every 0.1 s) and serve them or sell them tobacco through the host (`Net.customer_action`); table dirt is shared. Every player sees the others (`RemotePlayer`: name, held item, walking, on horseback, lying dead drunk); E on a partner lying dead drunk gives mouth-to-mouth (`Net.revive` -> `Blackout.revive`, `Blackout.coop_partners`). The day summary opens on every screen; whoever starts the next day starts it for all. Pause does not stop the game in co-op.
- V1 limits: story events, cutscenes, staff, troublemakers, build mode and minigames are the host's only; town residents are not shared (each machine has its own); each player has their own horse.
- New game: the stranger rides into town on his horse in the arrival cinematic, and the game starts in the saddle in front of the saloon (`Cutscene.ride_in`, `Horse.drive_speed`). First tutorial hint: get off the horse (E) and walk into the saloon.

## 2026-12-14 (2) - Tobacco sold to customers, passing out, the ledger redone (owner decisions)

- Tobacco is now an upgrade, "Tobacco counter" (180 $, `Game.UPGRADES.tobacco`): the cigar box and cigarette tin appear on the bar once bought. 40 % of served customers then ask for a cigar or a cigarette over their drink (`Customer.roll_smoke`): take one from the box, E on them sells it (cigar 8 $, cigarette 4 $, small tip, `Customer.sell_smoke`). They smoke it at the table with the cigar in the corner of the mouth, the ember brightening on each draw and the smoke blown out (`NpcSmoke`), and stay 10 s longer.
- Dead drunk (drunk 3.0): the owner passes out (`Blackout`, scripts/player/blackout.gd). The view drops to the floor on its side with stars ahead of the eyes, the screen goes black ("Dead drunk..."); alone they come round after 9 s, still tipsy (1.5). Co-op ready: with `Blackout.coop_partners` > 0 they lie there up to 45 s until a partner gives mouth-to-mouth (E on the body: `Player.get_prompt` / `interact`, `Blackout.revive`). Sounds cpr_breath, wake_gasp.
- The saloon ledger on the office desk redone as a catalogue (`LedgerPanel`, scripts/ui/ledger_panel.gd): Upgrades / Staff tabs, cards with a picture of each upgrade rendered from its model (assets/ui/items/upg_*.png) or the staff portrait, levels as gold pips, price or "Owned"; the selected one turns in 3D on green baize with its description and the buy / hire button. New gold_sign model. The 3D stage is shared with the gunsmith (`Showcase`).
- Slapping a customer stays free of consequences (owner decision).
- `SmokeWisp` (scripts/fx/smoke_wisp.gd): the thin smoke thread, shared by the owner's and the customers' smokes.

## 2026-12-14 - Cigars and cigarettes, a drunk you can see (owner request)

- Cigar box and cigarette tin on the bar between the last tap and the till (`SaloonWorld._tobacco`): E takes one into the free hand (`Player.take_smoke`). The drink key (H / right click) takes a puff (`Smoking`, scripts/player/smoking.gd): the hand goes to the mouth, a match lights it on the first puff, the ember glows, the smoke is blown out ahead, it burns shorter; 10 puffs for a cigar (a greenhorn coughs now and then), 6 for a cigarette, then the hand is free. A thin thread of smoke rises from the ember. Kept half-smoked when put away in the hotbar (`Player.puffs_left`); thrown, it lands softly (counts as litter).
- New models cigar, cigarette, cigar_box, cigarette_tin (tools/forge/families/tobacco.py); hotbar icons; sounds match_strike, smoke_inhale, smoke_exhale, smoke_cough, hiccup.
- Drunk: `DrunkView` (scripts/fx/drunk_view.gd) makes the view swim, double and darken at the edges from about two glasses on, growing to very drunk around 8 glasses or 5 shots, with hiccups past 1.2. `Player.DRUNK_DECAY` halved (0.012 -> 0.006/s): a glass wears off in about 50 s.
- The HUD's "Holding" line now names the key: "[H] Drink" / "[H] Puff".

## 2026-12-14 - The slap (owner request)

- With the hand empty, the slap key (F, rebindable; pad d-pad right) swings a cartoon open hand across the view (`Slap`, scripts/interaction/slap.gd, on the Player's camera). A customer, resident or staff member in reach takes it: slap sound, a jolt, an annoyed face, a line ("Aie !"...).
- `Slap.HITS_TO_KO` (3) slaps in a row, each within `CHAIN` (4 s) of the last, knock them flat on their back with yellow stars turning round the head (`KoStars`, scripts/fx/ko_stars.gd) and a dizzy chirp; they stop (no walking, no patience), their overhead icons and captions are hidden, and they get up after `KO_TIME` (5 s) with a groggy line and carry on.
- New sounds slap_1..3, body_fall, ko_tweet (tools/audio/generate_feel_sfx.py, which now takes sound names to write only those). Strings ACT_SLAP, SLAP_OUCH_1..5, SLAP_GETUP_1..3.
- No reputation or story effect for now.

## 2026-12-14 - Item icons in the hotbar, the gunsmith's catalogue (owner request)

- Item icons rendered from the real models (`tests/item_icon_bench.gd`, `tools/render_item_icons.ps1` -> assets/ui/items/<id>.png), with a dark sticker rim so they read on parchment: tray, broom, lasso, dirty mugs, and every gunsmith piece. The hotbar shows the icon alone when there is one (`Hotbar.item_icon`); drinks keep their own icons.
- Gunsmith panel redone as a catalogue (`GunsmithShop`): tabs per kind, a grid of cards with each piece's icon on a parchment plate and its price, and the selected piece turning in 3D on red velvet with its description and the buy button. Panel 1100 px wide.
- New models for the goods that had none (tools/forge/families/gunsmith.py): gun_lever_rifle, gun_carbine, gun_coach_gun, ammo_pistol, ammo_rifle, ammo_shells; `GunStock.ITEMS[id].model` is now set for all, `GunStock.icon(id)`.

## 2026-12-14 - Doorway stool, parchment hotbar, cellar barrel (owner playtest)

- The stool in the saloon doorway was the piano stool: added as the piano's child with a hall position, it landed at (0, 0.6, -0.85) once the piano was bought. It now sits at the keys (`SaloonWorld`, piano block).
- Hotbar slots use the owner's parchment medallion (`assets/ui/skin/hotbar_slot.png`, `hotbar_slot_on.png` with a gold halo for the slot in hand), made from art_src/ui/hotbar_slot_source.png by tools/textures/make_hotbar_slot.py. Square 84 px slots, dark ink text, keys and counts outlined on the rim.
- Cellar: the barrel table, its bottles and stool move further toward the shelf corner, away from the stair foot.

## 2026-12-14 - Broken glass to sweep, no more beer mugs from the broom (owner request)

- Glasses falling off the tray (a swaying stack or the tray thrown) are fragile (`ThrownItem.fragile`, FRAGILE_SPEED): they always break on the floor and leave a stain.
- In the saloon the shards of a broken glass stay on the planks (group `Stains.SHARDS_GROUP`, frozen once settled) until the stain under them is swept; `Stains._sync` clears them.
- The broom's puff used the "foam" FX, whose texture is a beer-mug icon: it now kicks up dust (`FX.KINDS.sweep`).

## 2026-12-14 - Blocked walks fixed (owner playtest)

- Hall: the two table columns move to x -1.55 / 1.75 so the 1.1 m aisle is centred on the door; the front table's chair stood in the doorway line (`SaloonWorld.TABLE_SLOTS`).
- Cellar: every solid prop gets its own StaticBody (`SaloonCellar._prop`), so a pushed barrel or crate takes its collider along instead of leaving an invisible wall. The barrel table and its stool leave the stair-foot -> arch walk, the cask and wine rack stand back from the stair foot, and the stair handrail collider no longer pokes past the last step.

## 2026-12-14 - Lot 8: art finishing, eight ending illustrations, ending screen

- Concept sheets audited in game (bank, barber, hotel, gunsmith, cellar + card room, mine, houses): facades and interiors match, the real player walks every door; no building redone. test_lot8.
- Card-room table without poker chips; the lot1 lasso capture reframed; stone-brick plinth for the ending statue.
- Eight final ending illustrations staged in town with the game's characters (tests/capture_endings.gd -> assets/ui/endings/*.jpg).
- Ending screen to the 15_ending mockup (`EndingScreen`): framed photo, epilogue, stat tags, 8 ending slots, keep open / main menu.
- Not done: final confrontation (16) and journal ledger (14) mockups.

## 2026-12-14 - The veiny forearm on the reins (owner request)

- At a gallop (sprint on horseback) a huge veiny right forearm swings up into view, fist clenched on the reins, the "veiny forearm while driving" meme; it drops away at a trot or when dismounting (`RideArm`, scripts/player/ride_arm.gd, on the camera via `Player._ride_arm`).
- New model `ride_arm` (tools/blender/generate_assets.py, 908 tris): swollen forearm, muscle ridges, raised veins, curled fist, rolled sleeve, reins. New palette keys `skin_vein`, `skin_shade`; the arm is tinted to a rider's tan in game (default skin vanished against the sunset sand).
- Capture: `CAPTURE_ONLY=ride_arm` -> docs/screenshots/ride_arm_trot.png / ride_arm_gallop.png.

## 2026-12-14 - Game feel lots 1-7 (owner brief "Game Feel, immersion et interactions emergentes")

- Lot 1: the bank robber caught with the lasso (or the broom) is its own outcome, not a won duel (`Story.bank_outcome(..., caught_by)`, method flag, $40/+0.05), Amos jokes about it, achievement "Rope justice". Led creatures slide along walls and never enter buildings (`Lasso.slide_move`); the rope slips when a wall cuts it, on height changes, cutscenes, day end, mounting. Hygiene inspection scores the real saloon (`Story.inspection_report`, scripts/world/inspection.gd): tables, mugs, broken tables, stains (capped), litter; the inspector's checklist in TalkView, stains glint with the broom, stains fade overnight.
- Lot 2: contact sounds by material (`Contact`), put a drink down on any table/counter (`Placing`), per-tool select sounds and a short non-blocking switch animation, wooden items splinter on the 3rd hit, metal never breaks.
- Lot 3: darts trail, quivering flights, clatter on a miss, bigger slate, running HUD score, Lefty walks to the line, 14 banter pools, crowd reactions; card room: three named regulars with their own talk and Twenty-One without betting (`CardDuel`), challenges on chalk slates.
- Lot 4: `SaloonLife` + `SituationGate` (weights, cooldowns, daily caps): table chats, two running rivalries, memory lines, clumsy customers, seat changes, onlookers, reactions to new furniture, breaking glass and snakes.
- Lot 5: TalkView camera sweeps for a free spot (never in a wall), eased in/out, wider subtitles, clean interruptions (speaker leaves, shove, fight, cutscene, closing), per-archetype babble voices, faces react to the answer.
- Lot 6: `PropReact` on 119 props: pushable barrels/crates/carts, chairs that tip, swaying signs, switchable lanterns, a playable piano, church bell rope and shop door bells.
- Lot 7: footsteps by surface (`Surface`), ambience zones per building and hour (`AmbienceZones`), crows by day, coyote at night, mine/cellar drips.
- Built by four parallel subagents in one working tree; committed together because their hunks share files.

## 2026-12-13 - Owner playtest 1, round 2: hotbar, broom and stains, sipping, real darts, lasso, in-world talk, new map, art fixes, snakes

- Hotbar (`Hotbar`, `HotbarUI`): 6 slots, keys 1-6 / wheel: the hand, the tray, the broom, registered tools (lasso).
- Stains (`Stains`, `Game.add_stain/scrub_stain/cleanliness`, saved): broken glasses, sloshing guests, tracked mud; dirt cuts satisfaction. Broom (`Broom`): 3 strokes clean a stain; whacking a rowdy customer sends him off (escort), the Gentleman goes down.
- Customers hold the real glass for every drink (`CustomerGlass`): stands on the table, lifted, tipped to the lips by container type, put back between sips.
- Darts (`Darts`, `Dart`): a regulation board, an oche, hold-to-charge physical darts that stick, drunk sway, scoring from the hit point, Lefty throws back; pays through Game.finish_minigame.
- Lasso (`Lasso`, bought at the stable, `Game.gear`): spin, throw, verlet rope; catches the horse (led), animals, raiders, the fleeing bank robber, rowdy customers.
- Talking happens in the world (`TalkView`): the camera frames the speaker, subtitles and small numbered choices at the bottom; panels kept only for result/reading screens.
- Town map redrawn to the mockup (parchment, north up, every lot incl. gunsmith and mine, legend, heading arrow).
- Art: the bunting "eating" the wallpaper was an `Interiors._wall` clamp bug (a 1.45 m dark band above openings); draped garland swags; upper saloon windows are real windows inside and out; roof underlay, chimney, firewood fixes; new rock arch behind the church; cast-iron pot-belly stoves with flues to the ceiling; airy rolling tumbleweed (`TumbleRoll`); 4 snake colours that slither, coil and rattle (`Snake`).
- Tray topple test made deterministic (it relied on time-based drunk noise).
- Built by four parallel subagents; captures in docs/look/props, throwing, dialogue, art.

## 2026-12-13 - Gunsmith, saloon cellar with a secret card room, the Dusty Spur mine (owner concept sheets)

- Gunsmith (assets/concepts/ville/armurerie.png): `town_gunsmith` on a new east lot (forge family gunsmith.py, 11 gunsmith_* props), a 75 m2 room full of rifle/shotgun racks, revolver boards, ammo shelves, glass counter and display case with the 6 revolvers on sale; the owner behind the counter. `GunStock` (12 items) + `GunsmithShop` panel; `Game.buy_gun` / `Game.arsenal` (saved). Guns have no gameplay use yet.
- Cellar (cave.png): `SaloonCellar` - a two-leaf trapdoor behind the bar (E, refuses to close on someone), a walkable stair to a stone cellar with casks, wine rack and stock shelves whose bottles follow the bar stock (E opens the bar panel), and through a curtained arch a clandestine card room with three regulars (free chair = the card minigame). The cellar splits the ground/floor colliders around itself; customers never path into it. Forge family cellar.py.
- Mine (mine.png): `Mine` - cliff with a timber portal and arched sign, headframe with hoist house, shack, sorting shelter, rails and carts, a walkable timbered gallery to a chamber with a gold vein (E: $4, 3 a day, `Game.mine_gold`), Old Jeb at the portal; a path and signpost from the east end of the main street. Forge family mine.py.
- Tray sway reads the body frame from the yaw (the hand's pop-in scale made the old basis inverse degenerate: a flaky topple test).
- Built by three parallel subagents; captures in docs/look/gunsmith, docs/look/cellar, docs/look/mine.

## 2026-12-13 - Owner playtest 1: drinking, the endless tray, dominoes at a table, the hitch rope

- Drinking: H or right click drinks the glass in hand (or the tray's top glass): it rises to the mouth and is gone. Drunkenness (`Player.drunk`, 0..3, shots hit harder, wears off): the view rolls, the legs drift, the FOV widens.
- Tray (`Tray`): take one from the counter by the taps, the taps and the bar menu then fill it without limit. Glasses fill a layer of 7, then stack; the stack sways like a spring as you start, stop and turn (more when drunk), and a stack of 3+ layers that swings too far drops its top glass, which breaks. Customers are served from it; G throws the whole tray; putting it back returns bought drinks to the shelf.
- Dominoes: a real table in the front-right corner with an old-timer seated behind his tiles and the line of play; E on the near chair (the old nightstand by the stair is gone).
- Horse: a hitched horse shows its lead rope from the bridle to the rail.
- Price board narrowed and recentred clear of the open/closed sign; captures in docs/look/playtest1/ (`CAPTURE_ONLY=playtest1`).
- Owner concept sheets added: assets/concepts/ville/armurerie.png, cave.png, mine.png.

## 2026-12-13 - Bank, barber, hotel and houses from the owner's concept sheets

- New models from assets/concepts/ville/: town_bank2, town_barber, town_hotel2 (with their hall props) and the six-house pack (house_pioneer, house_family, house_baywindow, house_duplex, house_rancher, house_stilts) + yard accessories (outhouse, woodshed, laundry, gate, log pile, pergola).
- Town growth now raises the concept houses (one per step, the stilt house as a step-5 extra) instead of the code-built cabins.
- Interiors refurnished after the sheets; the bank, hotel and barber keep their services.
- Fixes found while wiring: bank threshold lip, a street lamp on the hotel steps (moved to the lot edge), hotel stair foot and banker's route.

## 2026-12-13 - Owner playtest 1: fixes (lot A) and first saloon items

Triage of all 35 notes in docs/PLAYTEST_1.md.
- Town counters work again: `GameUI` joins the `"game_ui"` group that `Interiors.service` looks up. Before this, the store, bank, post office, station timetable, undertaker, barber, hotel, sheriff, chapel and the Gazette map opened nothing.
- No more black screen at closing: `Cutscene` starts with a clear veil (the sheriff's day-1 visit, the delegation and Vandermolen played on black). At last call, waiting customers go home, orders wait 25 s at most and drinks are finished within 12 s (`Customer.closing_time`).
- Autosave when the doors open, on "main menu" and on quit (`Game.autosave`, only while a game is live).
- Step-up in the player controller (`Player._step_up`): ledges up to 32 cm need no jump.
- Graphics default to Ultra (existing settings files move to Ultra once, `Settings.DEFAULTS_REV`).
- Doors: a new wooden knock with a soft hinge (generator), 14 m range (`Game.SFX_RANGE`), only doors near the player make a sound. Door models redone: planks with dark joints, a frame on both faces, iron strap hinges, a ring pull, louvred bat-wings.
- The wash tub moved behind the bar end; the balcony gets two benches outside (the landing bench is gone).
- Throwing: the drop key throws the held item as a physics body that bounces, and glass breaks with shards (`ThrownItem`).
- A chalk price board on the front wall lists what can be served now, at the customer's price (`PriceBoard`). It replaces the standing tap menu.
- Wallpaper above the wainscot (`tools/textures/generate_wallpaper.py`).
- Name your saloon: asked at New game, "Rename the saloon" in the pause menu, shown on the facade board, saved (`Game.saloon_name`, `SaloonNamePanel`).
- Tables: 8 slots in two columns plus the back, 5 tables from the start (was 3; `SaloonWorld.BASE_TABLES`).
- Street dust: drifting motes on turbulent paths instead of sliding "wind" sprites (`FX.motes`).

## 2026-12-13 - Playtest build and real-window checks

- `tests/playtest_check.tscn`: drives the real game in a window (debug build) - F10 console open/close and commands, telemetry switch and report button in Settings, save/load round trip, the 8 endings through the real finale (train, confrontation, ending screen), the move to free play and town growth. Own save slot; the endings profile and the telemetry setting are put back.
- `tools/export_playtest.ps1`: debug export `builds/playtest/HowToDrink_Playtest.exe` (one file, F10 console works) + PLAYTEST_CHECKLIST.md + LISEZMOI_PLAYTEST.txt, then smoke-runs the menu and the scripted play-through (`-- --autoplay`) in a throwaway user folder.
- Version 1.0.0-alpha (menu footer, exe metadata). Debug console on a dark plate (readable over the HUD).
- PLAYTEST_CHECKLIST.md: new rows (upstairs, horse, money sinks, town growth, serve streak), known limits updated.

## 2026-12-13 - Game feel pass (core loop and riding)

- Serve streak: drinks served by the owner within 10 s of each other ring the coin higher (+7 % a step, capped), show "x3" on the floating takings, and a small jingle at 5 and 10. Feedback only, no money.
- Riding: the camera rocks with the gait (bigger at a gallop), dust puffs behind the hooves on sand, residents in the way shout and hop aside (one shout each per 6 s; 4 lines).
- `Game.sfx` takes an optional pitch.

## 2026-12-13 - UI mockups and consistency pass

- In-engine mockups (real RAW WESTERN skin, fonts and strings, FR + EN) for the four screens the kit lacked: town map, journal, ending, final confrontation (`tests/ui_mockups.tscn` -> docs/ui_figma/13..16).
- Focus style: a gold rule under the plank instead of the generic white outline box.
- docs/UI_DESIGN_SYSTEM.md: direction updated to RAW WESTERN, refit table per screen, consistency review (titles, key caps, modal widths, toasts, ending pictures).

## 2026-12-13 - Money sinks with a use

- Saloon upgrades: **Let a room upstairs** (3 levels, 260/380/520 $: each let room pays 16 $ + 2 $ per star a night minus 3 $ linen, shown in the day report; the room shows its traveller: hat, suitcase, lamp on), **Brass taps** (300/560 $: mixing x0.8 then x0.65), **Icebox** (340 $: +0.08 satisfaction), **Fund a homestead** (free play, 450..1250 $: a family settles at once = next TownGrowth step, +5 % arrivals, no saloon upkeep).
- Book tomorrow's evening: poker night (festival, 170 $), travelling fiddler (90 $), word to the mine (130 $); replaces the random event, never a story day; one booking at a time.
- The upgrade shop reminds Ezra's next installment when it is due within 5 days; multi-level upgrades show their level.
- econ_sim models the new sinks (`SIM_BASELINE=1` replays the old set) - before/after in docs/ECONOMY.md.

## 2026-12-13 - Rideable horse (v1)

- New jointed `riding_horse` model (forge, nature.py: Body/Head/Tail/Leg*, saddle, bridle, googly eyes; 960 tris).
- `Horse` (scripts/npc/horse.gd): E to mount; ride at walk (crouch), trot (default) or gallop (sprint); procedural gaits (diagonal pairs, gallop sequence, body rock, head nod, tail lift); hoof clops (wood vs sand) and a snort, generated in tools/audio/generate_sfx.py.
- Player riding mode: taller capsule plus a body-length box, eye 2.5 m, heavier acceleration, FOV kick at a gallop; E with nothing targeted gets off beside the horse (checks room on both sides).
- Doorways: every SwingDoor carries a wall on physics layer 5 that only a mounted player hits, so no riding into buildings. Cutscenes and duels put the owner on foot first.
- Hitching rails at the saloon and the stable: hitch there, or whistle the horse back from the other rail. Position and rail saved in `Game.horse`.
- Captures: docs/look/horse/.

## 2026-12-13 - Dusty Spur grows where you can see it

- `TownGrowth` (`scripts/world/town_growth.gd`, built by `SaloonWorld.sync_growth` each morning of free play): the 5 growth steps now settle a family each on an expansion site at the edge of town: a cabin (code-built placeholder until the owner's house concepts), a fenced yard with a gate, sheds, a laundry line, a wagon and goods by the station, a smithy corner (trough, anvil), a LOTS FOR SALE sign; six newcomers (`TownSim.add_settler`) live in the cabins, with their own lines (DLG_SETTLER_*).
- Sites never touch a lot, the main street or each other (tested); the navmesh is rebaked once per step.
- Captures: docs/look/growth/.

## 2026-12-13 - Saloon step 2: the upper floor (owner option A)

- `SaloonUpstairs` (`scripts/world/saloon_upstairs.gd`): 18-step wooden stair on the right wall (1.4 m, ramp collider, balusters, newels, handrail), U-shaped upper floor around a void over the hall (back corridor, gallery over the bar, front landing) with turned balustrades, edge beams and knee braces, exposed trusses (tie beams, king posts, rafters, ridge beam), grand chandelier, the owner's room (bed: sleep until opening, desk, safe, wardrobe), three rooms ready for renting (plates, door signs), panel doors, wall lamps, lined upper walls with the facade's windows, the balcony reachable through its door (deck and railings collide).
- `saloon_exterior`: the balcony doorway is open (Godot hangs the door).
- Tables 2 and 4 moved off the stair (`TABLE_SLOTS`); hall ceiling beams/joists only under the floors; the lanterns upgrade hangs under the floors; navmesh baked up to 7.2 m.
- Old layouts: `Game.fit_layout_to_upstairs` on load moves floor pieces off the stair to the nearest free spot, sends wall pieces behind the stair and ceiling pieces over the void to storage (nothing lost, one note). Build mode refuses the stair and the void.
- Captures: docs/look/upstairs/.

## 2026-12-13 - LOT 7: playtest tools

- `Telemetry` autoload (opt-in: Settings > Game, or `-- --telemetry`; local only, user://telemetry/): play time, time per act, idle time (no input > 8 s), per-day economy / customers / satisfaction / goals met and failed / event / open time, level and ending milestones, FPS samples, script errors and warnings (Godot Logger). Exportable Markdown report (`Telemetry.export_report`, settings button).
- `DebugCommands` + F10 `DebugConsole` (debug builds only): money, rep, xp, day, act, event, evidence, signatures, fair, finale, ending ID (any of the 8 through the real finale), freeplay ID, endtime, report.
- `PLAYTEST_CHECKLIST.md`; balance reference and difficulty study in docs/ECONOMY.md.

## 2026-12-13 - LOT 5: circulation audit

- Navmesh audit (`tests/nav_probe.tscn`, `NAV_PNG=<file>` writes a walkable raster): every door (11 buildings + ranch stables) reachable from the saloon, path / straight-line ratio <= 1.13, interiors reachable; streets 6-12 m wide on every route; no layout change needed.
- Fixed: the Fair's stalls, bunting poles and podium and the ending marks were colliders the navmesh never knew (NPCs walked into them). They now live under the navigation region and `StoryDirector.sync_fair` rebakes once when they appear or go.
- `CAPTURE_ONLY=circulation`: docs/look/circulation/ (aerial, eye-height routes to the ranch, stable, station, the Fair street, navmesh.png).

## 2026-12-13 - LOT 4: free play with a reason to stay

- Weekly ending perks (`Story.ENDING_PERKS`), ending-flavoured event weights (`Story.ENDING_BIAS`), residents' requests as the 4th goal (`Game.special_order`, customers ask for the drink more), Dusty Spur growth in 5 steps (`Story.town_growth`, `Game.arrival_mult`), 11 long-run achievements (new stats days / level / friends).
- Fixed: train / bank / market / election retries could fire after the campaign ended.
- `docs/FREE_PLAY.md`: audit, what was added, what remains, New Game+ architecture (deferred).

## 2026-12-13 - P0: reachable daily goals, quiet cutscenes

- Daily customer goal: `Game.serve_goal` keeps the gentle start (3 + 2 x day) but caps it at 60 % of `serve_capacity` (arrivals from reputation, gold sign, skill, event, train rushes vs seat turnover, `Game.seats` kept by SaloonWorld). Day 30/100/200 goals stay reachable; a bigger, famous saloon gets a bigger goal; a sandstorm lowers it.
- Money goal: `Game.earn_goal` = serve goal x what a served customer really brought so far (x0.85), capped by the old ramp.
- Notes: `Game.notify_minor` for ordinary feedback (served, poured, saved, bought, cleaned...) is dropped during cutscenes; `Game.notify` is held during cutscenes and the ending screen, then shown (deduplicated, last 4).

## 2026-12-12 - Endings with an identity

- `scripts/world/ending_marks.gd` (`EndingMarks`, kept by `StoryDirector.sync_fair` once `story.ending` is set): a commemorative plinth on the street for every ending; bronze barkeep statue (legend, treasure), gold crates (treasure), Vandermolen in a cartoon cage by the sheriff's (legend, treasure, unmasked), MAYOR'S OFFICE board (mayor), Tseheyo trading post tent (nation), partner board + golden train (tycoon), VANDERMOLEN EXPRESS board + golden train (sold).
- Ending screen: an illustration per ending (`assets/ui/endings/<id>.jpg`, shot in town with the game's own models: `CAPTURE_ONLY=endings`), recap (day, customers served, earned, till), endings discovered on this computer (`user://profile.cfg`, base for a New Game+; tests and captures never write it). Free-play note on closing.
- Town talk remembers the ending (`CONVO_ENDING_<ID>_A/B`, 25 % of conversations).

## 2026-12-12 - The Great Fair staged in the world

- `scripts/world/fair.gd` (`Fair`, kept by `StoryDirector.sync_fair`): prep = bunting strings across the street on poles + posters; eve = + market stalls (pies, ring toss, lemonade); Fair = + paper lanterns, Governor Plumtree on a tricolour podium by the saloon door (talk: 4 lines), two musicians with music, 8 visitors from the valley, the Centennial cake by the rails. Stays on the ending evening.
- Governor Plumtree: banker build blown up, white top hat, blue coat, red sash, white muttonchops (`Fair.governor_look`).
- Finale: the Governor's Special runs in from the east (its arrival matches the countdown on the switch tag); thrown switch = the train swerves nose-first into a giant trough (splash, steam); missed = it leaves the rails and eats the cake (dust, crash). Cutscene: the Governor climbs out, Vandermolen fuming, the town gathers and cheers; then the confrontation.
- Switch time follows the walk from where the player stands (`Fair.switch_time`, 1.6x walking time + 8 s, 30-90 s). Fair goal follows the seats (`Story.fair_target`, 14-30; ~3 customers a seat in a 240 s evening).
- New models `fair_stall`, `fair_podium`, `fair_cake`, `fair_poster_board` (`tools/forge/families/fair.py`); sounds `splash`, `crash`, `cheer` (`tools/audio/generate_fair_sfx.py`, separate from generate_sfx.py).

## 2026-12-12 - Slice 8 narrative adjustments (owner feedback)

- Eight endings: new **The Business Baron** (`tycoon`: Ezra paid off and $1500 on hand, not allied with the Nation; Vandermolen becomes a partner, flag `vander_partner`).
- Being broke no longer sells the saloon: `sold` only follows the explicit sale. Broke mornings bring the town's benefit collection ($120, once per slump) and the existing help days.
- `Story.endings_open`: every compatible ending; at the confrontation (`GameUI.open_confrontation`) the player picks one when several are open. `Game.fair_train` / `fair_end(switched, choice)`; `story.ending_day` saved.

## 2026-12-12 - Slice 8: the Great Fair, seven endings, free play (branch story/act1)

- The Fair is an appointment, not a deadline: announced when Act V opens (`story.fair_day` = max(30, today + 2)), prep notice two days before, the eve brings the raiders, the evening is the `fair` event (packed saloon, better tips, 30 customers to serve). Post office: telegraph the Governor to push it back 3 days, as often as needed.
- Fair last call: Vandermolen's runaway train; throw the switch at the west end of the station platform within 45 s (`StoryDirector.start_fair_finale` / `fair_done`). The day waits for the finale and the ending screen.
- `Story.ending` picks one of seven endings (sold, treasure, legend, unmasked, mayor, nation, holds); `Game.fair_end` saves it in `story.ending` and emits `campaign_ended`; `GameUI.open_ending` shows it, then free play (objective `OBJ_FREE`, no second Fair).
- Second chances: a lost election gets a council recount 5 days later (`election_retry`); Bessie waits until roped (Ambrose's signature no longer lost after day 5); confessing the tonic at the chapel ($60) brings Hattie's signature back.
- Calendar: `fair_prep` / `fair_eve` / `fair` removed from the fixed days (payment 3 stays on day 30). Debug: `--force-event=fair` makes tonight the Fair. Capture: `CAPTURE_ONLY=fair`.
- `ALPHA_ROADMAP.md`: audit, P0/P1 lots, validation criteria.

## 2026-12-12 - General store, post office and undertaker rebuilt from the owner's concepts (branch story/act1)

- `town_general_store` (`tools/forge/families/general_store.py`, 8192 tris + `gstore_*` props): red planks, arched GENERAL STORE board with a flour sack, striped awning, jar shelves, counter with scale and register, back-room swinging doors, pickaxe banner. The barber keeps `town_store`.
- `town_post_office2` (`post_office.py`, 6366 tris + `post_telegraph`, `post_mail_sack`): arched false front with envelope and wax seal, POST OFFICE board, 12-pane window, double door, red MAIL box, TELEGRAPH board; inside counters, pigeon-hole cabinets, telegraph corner.
- `town_undertaker2` (`undertaker.py`, 5868 tris + `undertaker_*` props): dark planks, UNDERTAKER board with bull skull and crow, hexagonal cross sign, purple swags, coffins at the door; inside casket on its stand, candle wheel, skeleton, standing coffins, open rafters (`vault`).
- Interiors restyled in `Interiors._general_store` / `_post_office` / `_undertaker`; every interactable, owner spot and visitor spot kept. New sign keys `SIGN_GENERAL_STORE`, `SIGN_POST_OFFICE`, `POST_SIGN_TELEGRAPH`, `POST_SIGN_MAIL`, `SIGN_UNDERTAKER`. `Town.LOTS` rects grown to the new footprints.

## 2026-12-12 - Boot splash fits the window

- `project.godot`: `boot_splash/stretch_mode=1` (keep aspect) replaces the old `fullsize=false`, which showed the 1254 px logo unscaled and cropped in the 900 px window while the game loads. Windows build re-exported.

## 2026-12-12 - The chapel rebuilt from the owner's concept sheet (branch story/act1)

- New `town_church2` (`tools/forge/families/church.py`) replaces `town_church`: whitewashed stone nave on a grey rubble plinth, timber posts between four pointed stained-glass windows a side, slate shingle roof, a taller frontispiece with the pointed double door in a stone arch, a rose window and two lanterns, the bell tower (open belfry, bronze bell, pyramid roof, cross), small lancets on the front wings, a chancel gable with a tall stained window and a cross at the back, stone steps, corner buttresses. Stained glass keeps its own glowing colours.
- Inside: open timber roof in the shell (arched trusses, purlins, plank-clad gables; new JSON flag `vault` skips the generic flat ceiling and lamps), plank walls, red aisle runner, 8 pews, altar on a dais with candles and a big cross before the stained window, two candelabras, pulpit, confessional, hooded saint, timber pillars with red banners, two iron ring chandeliers with candle lights, organ gallery over the door. New props `church_*` (12).

## 2026-12-12 - Saloon sign

- HOW TO DRINK board: a wider dark board over the model's small one, larger cream letters with a dark outline; readable from across the widened street.

## 2026-12-12 - Election tally saved

- The final election tally is kept in the story state (`votes_saloon`, `votes_baron`) for saves, recap and endings.

## 2026-12-12 - Canyon country (branch story/act1)

- New scenery family `tools/forge/families/canyon.py`: stratified red rock built from jittered strata rings (terracotta, ochre, brick, wine bands, sandy caprock, talus skirt), flat-shaded: `canyon_mesa`, `canyon_mesa_long`, `canyon_butte`, `canyon_spire` (hoodoo), `canyon_arch`, `canyon_cliff_far` (169-440 tris each).
- `SaloonWorld._build_canyons`: three depth layers with no collision: a few hoodoos just past the town, mesas / buttes / the arch at 100-130 m framing both street ends and the views over the rows, a ring of far canyon walls at 330-400 m tinted dusty rose-violet without shadows. Replaces the old blob mountains (kept with `HTD_LEGACY_SCENERY=1` and in the compact before/after mode). The plain in between stays empty on purpose.

## 2026-12-12 - Dusty Spur decompressed (branch story/act1)

- New `Town` (`scripts/world/town.gd`): every hard-coded exterior coordinate is a design position on the old compact town; `Town.at()` maps it to the world. Lots (building + porch, yard or pen) move rigidly, so models, doors, interiors and props against a building keep their offsets; open ground stretches (x 1.6, street 9 m -> 15 m, facade to facade ~10 m -> ~16 m, alleys 1-2 m -> 6-8 m, more room behind the rows and before the station). Same order, orientation and zones; the saloon lot never moves.
- Adapted: spawns, gates, stroll area, benches, lamps, animals and their pens, street props, fences, landscape scatter, railway (`Train.TRACK_Z`, `STOP_X`, longer run), intro cutscene, raid, duel, tornado (funnel path, clutter, barrels, Bessie), delegation (barricade spans the wider street with 2 more crates), sabotage, robberies, Vandermolen's siding, tonic crate and chase, debris spots, ambushes, town map (scale fits the larger town, correct street band). Saves hold no world positions: no migration.
- `HTD_COMPACT_TOWN=1` restores the old layout. `CAPTURE_ONLY=town` writes docs/look/town/<before|after>/ (same viewpoints through Town.at, fixed aerial cameras); side-by-side boards docs/look/town/compare_*.jpg.

## 2026-12-11 - Saloon redesign, step 1: exterior and warm interior (owner's concept, branch story/act1)

- New `saloon_exterior` (`tools/forge/families/saloon_exterior.py`) replaces `saloon_facade`: two storeys (upper windows with red curtains, balcony door), gable roof, brick chimney, arched false front with a bull skull, the SALOON board (Label3D, gold with the gold sign upgrade) and a HOW TO DRINK board (key SIGN_SALOON_SMALL), balcony over the porch on braced posts with a turned railing, red and cream bunting, lanterns, barrels, bench, crates, firewood stack. The ground-floor walls stay code-built (collision, windows, door); the model clads them. Porch props get colliders.
- Inside: warm plank walls instead of the green striped wallpaper, bunting swags over the back bar and the windows (new prop `bunting_swag`). Floor plan, bar, tables, mini-games, build mode untouched.

## World visibility by distance

- Street conversations and floating gameplay text shrink with distance and disappear outside a short range. Distant rooms retain their structure while furnishings and lighting fade.

## Windmill rotor

- The windmill now turns its complete set of blades and the hub cover as one rotor.

## 2026-12-11 - Hank Rourke, the ranch stable hand (branch story/act1)

- New resident Hank Rourke (cowboy look, job `ranch_stable`, 06:00-20:00, west gate, sarsaparilla drinker), friend of Tobias the town stable keeper: three chat lines, a friendship line and two friend exchanges (en + fr), job title Ranch stable hand / Palefrenier du ranch.
- TownSim fix: a worker hidden at home whose planned activity was already "work" was never brought back (the planner saw no change); now only a visible worker stays put.

## 2026-12-11 - Sheriff's office and ranch stables rebuilt from the owner's concepts (branch story/act1)

- Sheriff: new `town_sheriff2` (`tools/forge/families/sheriff.py`): barn-red plank office, stepped false front with a gold star and the BUREAU DU SHERIF / SHERIFF'S OFFICE sign (key SIGN_SHERIFF), raised porch on braced posts, barred window, star over the door, stovepipe, lanterns, bench, barrels, crates, wanted poster. Interior: jail cage with bunk and straw (solid bars), desk with lantern, gun rack under a longhorn skull, the three wanted posters (PROMPT_WANTED kept), town map, bookcase, stove, keys, red rug, coat pegs. New props `jail_cage`, `gun_rack`, `longhorn_skull`, `key_ring`, `coat_pegs`.
- Ranch stables: the old CITY box becomes `town_ranch_stables` (`tools/forge/families/ranch_stable.py`), now an enterable building (kind `ranch_stable`, facing the street and pens at (-30, 0, -16)): tall barn with lower wings, RANCH / ECURIES sign under a bull skull, wide aisle doorway, box half doors with a horse looking out, X-braced back door, chimney, lanterns, hay, barrel, fences with a saddle. Interior: four boxes with horses (PROMPT_HORSE), tack corner and workshop (workbench, tool rack, shelves). New props `bull_skull`, `tool_rack`, `wall_shelf`. Map marker and BLD_RANCH_STABLE label.
- Both were built by subagents working in parallel; their two `bull_skull` builders collided and the sheriff one overrode the saloon `coat_hooks`: renamed to `longhorn_skull` and `coat_pegs`, the saloon coat hooks regenerated unchanged.

## 2026-12-11 - Dusty Spur station rebuilt from the owner's concept (branch story/act1)

- New building `town_depot` (`tools/forge/families/station.py`) replaces the CITY station: barn-red plank depot, front cross gable with the GARE DUSTY SPUR / STATION DUSTY SPUR sign (Label3D, key SIGN_STATION) and a little locomotive, clock tower with a rooster weather vane, two stovepipes, covered front porch on braced posts (benches, barrel, trunks, notice board, lanterns), platform canopy on the rails side.
- The clock hands are separate nodes (ClockHour/ClockMinute) that `Building` sets from the game clock. Signs accept `text_y`.
- Interior after the concept: ticket counter with the TICKETS/BILLETS board on the left wall (ticket service kept), the interactive town map and a HORAIRES/TIMETABLE board on the back wall listing the real trains (Game.TRAINS, arrival and departure), stove, back-to-back benches, trunks and suitcases. New prop `timetable_board`. The signpost moved off the new porch.

## Build-mode exit

- The layout shortcut now exits build mode with one press.

## 2026-12-11 - The stable rebuilt from the owner's concept (branch story/act1)

- New building `town_stable` (`tools/forge/families/stable.py`) replaces the CITY shed on the stable lot: gabled plank barn with a central aisle and a gated opening at the back, front gable with the ECURIE / STABLE sign (Label3D, key SIGN_STABLE) under a horseshoe, lean-to porch on braced posts, half-door box openings, roof vent, lanterns, a standing wagon wheel, a barrel, a crate, hay bales and a fence.
- Interior after the concept plan: plank aisle, three boxes on each side (new `stall_front` with a Dutch half door, plus dividers), four horses looking into the aisle and one over the street half door, saddle stand, buckets, pitchfork, lasso, horseshoes, trough and hay. New props: `stall_front`, `bucket`, `pitchfork`, `lasso`, `horseshoe`.
- Layout JSON windows accept `"glass": false` (open holes: box fronts, the back gate); `Building._window` adds no pane for them.

## 2026-12-11 - The Dusty Creek Gazette replaces the offices (branch story/act1)

- New building `town_gazette` from the owner's concept sheet, generated by `tools/forge/families/gazette.py` (forge family "town"): barn-red plank walls, weathered trims and corner boards, stepped false front with cornices and brackets, cream sign board with fanned newspaper sheets, covered porch on five posts with knee braces, shed roof falling to the back, stovepipe with a rain cap, four-pane windows, decorative back door, lanterns by the door, barrels, crates, a bench and pinned posters. Finished with the town style pass (`convert_refs.stylize`, which now keeps lantern glow as its own surface) and written with its layout JSON (interior, door, porch, windows, sign).
- The sign text is a Label3D in Rye placed from the JSON (`Building._sign`): "The / Dusty Creek Gazette", "La / Gazette de Dusty Creek" (keys SIGN_GAZETTE, SIGN_GAZETTE_SMALL).
- Interior laid out like the concept plan: printing press against the back wall, the interactive town map beside it, pot-belly stove in the corner, two desks with chairs and newspapers facing the door, rug, bookcase and clippings board on the left, three filing cabinets on the right. New props in `tools/blender/generate_assets.py`: `printing_press`, `newspaper`, `news_board`.
- The offices kind keeps its id (`offices`): names now Gazette / Editor (BLD_OFFICES, JOB_OFFICES, HINT_OFFICES).

## 2026-12-11 - Slice 7: the Tseheyo delegation, Vandermolen, his sabotages and the election (branch story/act1)

- Delegation (`scripts/world/delegation.gd`, `Delegation`): mandatory on day 18, then Tseheyo market visits (weights 5 after day 18 / 5 / 8). Morning: Vandermolen's telegram (notify + cutscene), two saloon tables lend their chairs to a street barricade (`SaloonTable.set_lent`), Silas hides in his barrel. At 9:00 Chief Aiyana and two envoys walk up the street with a treaty. Negotiation window `GameUI.open_negotiation`: talk or "do what Vandermolen's telegram says", then 4 exchanges (`Story.NEGOTIATION`, polite answers +1, the right drink +1, letting Silas out -1), 3 points = alliance: honey and sage in the store (`Catalog.ingredient_unlocked`), the Treaty Tea, new regulars (spawn x0.9), signature 3 (`aiyana`), evidence 2 (the fake deed) and the "50 $ ... two moons" line. Otherwise the town chases them: ingredients lost for good, -0.5 reputation, a plain "wrong choice" screen, and they come back on a market day 3 days later (`nation_retry`) to give the signature and the deed. Allied market days: Aiyana's basket.
- Vandermolen (`scripts/world/vandermolen.gd`): first Act IV morning without a mandatory event (day 21 or level 15, `story.vander_day`); golden private train on a siding, black-and-gold banker with a top hat; at opening he takes the bar ("Water. Without water."), offers 50 $ (`GameUI.open_vandermolen`). Refuse = `vander_refused` (sabotages start); sell asks for a confirmation and stores `vander_sold` (the "Sold!" ending for slice 8, not built). Ignored all day = a refusal.
- Sabotages (`scripts/world/sabotage.gd`, GDD 4.8, weight 40 in Act IV once refused): wind-up rats (customers on their chairs, the town cat), fake inspector (his card, or the 30 $ fine), off-key brass band (Rosalie's piano duel = the memory game, 15 $), leaking keg (hold E 2.5 s, shelf stock drains), price war (hotel beer 1 $: fewer customers; special evening: drink + music, 10 $, more customers and tips).
- Election (day 25): polling-station sign; perfect service (satisfaction >= 0.7) votes saloon, an unhappy customer votes Vandermolen, live tally in the HUD event line, strictly more votes at last call = signature 5 (`council`), no retry.
- Debug: `--force-event=delegation|nation_market|vandermolen|sabotage|sabotage=<kind>|election`. Screenshots 54-59 (`CAPTURE_ONLY=act4`).

## 2026-12-11 - Town buildings style pass, shed and store shells, spinning windmill (branch story/act1)

- Style pass in `tools/refs/convert_refs.py` (`stylize`, tables `CITY_BASE` / `STYLE`), after the owner's style sheet (docs/characters_proto/refs/owner_style_sheet.png): every town building and big prop (the 10 CITY buildings, water tower, windmill, broken fence, stables, tent, campfire, wagon) is remapped to flat muted earthy colours (no more pastel pink walls, mint roof, default grey or candy orange; saturation capped at 0.58, no pure white), textured packs get the texture colour under each face, then per-face ambient occlusion (14 short rays) and a slight tone jitter are baked into a vertex colour. One material per model (`ForgePalette_town`): fewer draw calls.
- Trade identities inside the palette: ochre hotel with rust roof, sage store/barber, ochre station under a slate tin roof, whitewashed sheriff (brass star) and church (slate roof, brass bell), sand bank with brick trim, adobe offices.
- Fixed the stable (`town_shed`): the interior cut was measured from the roof overhang and removed the walls and roof, leaving a floor and a roof frame. New `band` option measures the walls under the eaves; the stray cactus and rocks of the CITY cluster are dropped.
- Fixed the general store and the barber (`town_store`): the interior cut was taller than the flat roof and removed it. New `under_roof` option.
- Windmill: the rotor is split from the tower at conversion (`split_rotor`, node `Rotor`) and `Building` spins every `Rotor*` part around its axis, faster with `DayNight.wind` and much faster in the tornado storm.
- `CAPTURE_ONLY=buildings` capture mode: docs/look/buildings/ (one 3/4 shot per building, plus the stable and store interiors).

## Saloon art pass

- Focused amber lighting on the counter, cooled the view through the windows and added polished wood, mug rings and register nicks.
- Gave the three house drinks distinct silhouettes and motion, with a timed first sip and side-eye after serving.
- Crooked photo frame, Ezra's notice while a payment is overdue and new floorboards after the tornado.

## 2026-12-11 - Slice 6: the train robbery and the bank robbery (branch story/act1)

- Triggers (GDD 5.2 / 5.3): train robbery mandatory on day 16, bank robbery on day 23 (`Story.MANDATORY`, also in `ACTIVE`), weighted rows train 0/0/5/5/5 and bank 0/0/0/5/5, never while catching up. A lost robbery whose evidence is still missing comes back 2 days later (`train_retry` / `bank_retry`).
- Train (`scripts/world/train_robbery.gd`, `TrainRobbery`): when the robbery train stops (the 15:30, any train when forced) 4-6 ladies wait on the platform, 2-3 of them Mortimer's men (bigger, bonnet and dress). One tell each: a moustache under the veil or spurs (caption over the head), a deep voice or "WHAT?" (answer). Talk window `GameUI.open_passenger` ("Good day, madam." / "You're no lady!"); a real lady accused is outraged (-0.1 rep). 90 s, the town clock holds (`Game.clock_hold`), countdown in the HUD event line. Won: bounty 60 $, +0.2 rep, evidence 1 (railway map). Lost: they keep the locomotive, parked in the churchyard the next day with the Reverend's sermon.
- Bank (`scripts/world/bank_robbery.gd`, `BankRobbery`): the Gentleman (banker archetype, black suit, top hat, waxed moustache) drinks at the bar in the morning over a ROBBERY PLAN notebook; 3 drinks and he sleeps, E reads the plan (`GameUI.open_notebook`). Then: two marked trap spots in front of the bank (banana peel, molasses barrel), the GOLD bag at the bank counter to swap for FLOUR, "Warn Amos" at the sheriff's counter (refused without the notebook). At 17:00 he walks out, waits 8 s on the porch (duel window), then runs: traps = slip, bounce, trough; flour = he opens the sack and turns white ("A GHOST!"); nothing = gone with the gold. Amos arrives late if warned.
- Outcomes (`Game.bank_robbery_end`): flour 100 $ + ghost rep +0.05 every morning for a week, traps 80 $ + 0.2 rep, duel 50 $, nothing = tips x0.75 for 3 days. First success: evidence 3 (Ezra's secret contract), Ezra's signature (4th), next payment of his plan -30 % (`Story.payment_due`).
- Journal: evidence listed by name, the Gentleman's plan as a checklist, objectives OBJ_TRAIN / OBJ_BANK / OBJ_BANK_PREP. Save: new `Game.story` keys, sanitised.
- Debug: `--force-event=train_robbery` / `--force-event=bank_robbery`.
- Tests 844 -> 932. Screenshots 50-53.

## 2026-12-11 - Tornado visual overhaul (branch story/act1)

- New `scripts/fx/tornado_fx.gd` (`TornadoFX`) replaces the two translucent shader cones (`assets/shaders/tornado.gdshader` deleted): 8 stacked faceted rings (11 sides, flat shaded, vertex-coloured diagonal bands in palette browns, darker core + ragged lighter rim shell), each spinning at its own speed with wobble, the column swaying and trailing like a snake (`axis_at`); a dark rotating faceted cloud ceiling with 22 hanging lumps; a skirt of 28 faceted dust puffs (MultiMesh) orbiting, rising and shrinking; 16 pooled real props (planks, crates, chairs, barrels, tumbleweeds, wagon wheels, hay, sacks) orbiting the whole time.
- Mesh particles (CPUParticles3D, no billboards): rising helix of planks / dust chunks / shingles and straw (70 + 90 + 60), a kicked-up debris ring (40), a wind sheet of dust streaks around the camera blowing toward the funnel (160, off indoors), debris rain in the aftermath (90). Amounts scale with the graphics profile; none headless.
- Dynamics: build-up (intensity ramps with the countdown, rumble = wind loop pitched down, lightning from mid-prep), peak (distance shake with roll via `Player.tilt`, gust bursts that bang every swing door, street lamps sway, nailed planks shiver, 1.1 s slow-motion beat when the funnel crosses the saloon near the player), decay (funnel thins and lifts, rain of debris). Lightning: jagged bolt + light + `DayNight.flash` (sun, ambient, haze and sky flare) + thunder thud.
- Flying props: 15 street things now (crates, chairs, hay bales, the menu board, the post box, a wagon wheel, tumbleweeds, two chickens that cluck, a small barrel) + barrels + Bessie; they rattle and lean as the funnel nears, spiral up around the moving column, tumble, then are flung out on an arc.
- Fixes: prep toasts cleared at the passage (`GameUI.clear_notes`) and the goals/guide cards hidden during it; Silas's line is a toast (was a world label cut by the screen edge); no tutorial hint on a tornado day; barrels brought inside are solid; the walking Ezra stays home while he is in his tub (`TownSim.keep_home`); after the countdown the funnel waits for a seated customer, 25 s of open doors, or 120 s at most (`Tornado.passage_ready`, HUD "It waits for an audience").
- Tests 836 -> 844. Screenshots 47, 47b, 48, 48a, 48b, 48c, 49; clip docs/look/tornado.mp4.

## 2026-12-11 - Slice 5: The Tornado (branch story/act1)

- Trigger (GDD 4.2): mandatory on day 14 (it wins over the Monday raid that day, catch-up or not), then a weighted row in `Story.EVENT_TABLE` (Acts III / IV / free play 15 / 10 / 8), never twice in a row, never while catching up. Tobias warns the evening before ("My hens are laying upside down. Tornado tomorrow.") at last call and at the top of the day summary (`Game.tornado_tomorrow`).
- `scripts/world/tornado.gd` (`Tornado`, started by `StoryDirector` at 14:00 or when the doors open): green sky (`DayNight.STORM` palette blended by `storm`, back to normal afterwards), full wind, dust at max, tumbleweeds, looped gusts, an opening shot "TORNADO!".
- Prep, 120 s countdown + checklist in the HUD event line: nail 4 shutters (E x3 each, planks appear), bring 3 street barrels inside (E), tie up Bessie by the west trough (lasso).
- Passage, 30 s: a funnel (two open cones with `assets/shaders/tornado.gdshader` + one capped dust skirt, 3D wind roar) crosses the main street, camera shake by distance, residents hide; loose barrels, Bessie (if not tied), a plank stack, a hay bale and the post box spiral up and away. A seated customer: "It's not mine." Silas: "(from the barrel) Nobody in here."
- Aftermath: half a table per open window + 1 for barrels left out + 1 for a loose Bessie (max 3) tables knocked over ("BROKEN", customers avoid them, E repairs for 15 $). Debris lands from the sky for 3 days: the piano on the store roof (sell 30 $), Ezra in his bathtub (hand back 15 $; Cornelius measures him), Bessie on the sheriff's roof if loose (5 $), and a longhorn mount (to the build inventory) or a purse (20 $). Amos arrives late with his food excuse.
- Save: `tornado_day`, `debris`, `broken` in `Game.story` (sanitised). Debug: `--force-event=tornado` (prep starts right after the New game intro).
- Fix: the HUD event line now has text for raiders, gold rush, photographer and love letter days (EVTS_* keys were missing).
- Tests 778 -> 836. Screenshots 47-49.

## 2026-12-11 - Slice 4: Dr Quackenbush's Miracle Tonic (branch story/act1)

- Act II quest (GDD 4.5), opens on day 6 or at level 5 (`Story.tonic_due`), state in `Game.story` (`tonic` step, `tonic_path`, `tonic_day`, `quack_days`; saved, sanitised).
- Step 1, symptoms: 30 % of customers come in green (green face, rotating "~" captions: rhymes, "La la LAAA! (Verdi)", giant rabbits, moustache) and lose patience twice as fast. Nora: "It's the doctor, I tell you!"
- Step 2, investigation: a green customer waits by the saloon doors; E to follow him (navmesh walk) to the crate of flasks behind the stable; more than 10 m behind and he forgets, the walk starts over. The crate also works without the guide.
- Step 3, the dilemma (letter + "50 % for you, my friend"): denounce (Amos follows the doctor hopping on one foot around the stable for ~20 s, arrest; green fades over 2 days; Hattie's signature), sabotage (needs a sarsaparilla in hand: everyone cured at once, "Huh, I stopped singing"; Quackenbush washes mugs for free for 5 days as the new `dishwasher` staff role; Hattie's signature; +0.3 rep), accept (+200 $, 70 % green customers, -0.5 rep each of the next 3 mornings, the sheriff closes the saloon on the 3rd day: the doors close as soon as they open; no signature, labelled the worst choice in the menu, the notes, the journal and the day summary).
- Honest Tonic (non-alcoholic, mint/lime/sugar, pint, pale green, liked by 7 archetypes) unlocked by denounce or sabotage (`Catalog` unlock `{"story": flag}`, LOCK_STORY).
- Journal: quest block with [x] / [ ] steps and the outcome. Debug: `--force-event=tonic` starts the quest on day 1.
- Tests 723 -> 778.

## 2026-12-11 - Slice 3: Monday Raiders and ambushes (branch story/act1)

- Monday Raiders (GDD 4.1, `scripts/world/raid.gd`): every Monday from Act II (day 7 = 2-man introduction; Act III 4, Act IV+ 6, on foot: "they forgot the horses"), 50 % of Mondays in Act V / free play, never during catch-up. At 15:00 in PREP (or as soon as the doors open): gunshot, "IT'S MONDAY!" shot, residents run home (RUN pose) and stay there, the gang heads for the saloon doors with a 75 s clock above Mortimer.
- Counters, any mix: release a town dog (Mortimer jumps on the barrel screaming, the gang freezes 20 s, clock stopped), serve any drink (union coffee break: he sits down), lasso a henchman, duel Mortimer (the existing Duel; a win makes the whole gang faint, Cornelius measures), or send for the sheriff from Mortimer's menu (Amos arrives 20 s later with his food excuse; half bounty). The clock pauses during cutscenes.
- Won: bounty 30 / 55 / 80 $ by act, +0.2 reputation, +5 $ per raider when all were served ("for the service"). Lost: they take 25 % of the cash (max 100 $), -0.1 reputation.
- Mortimer's WANTED poster on the saloon's east wall: bounty 500 -> 300 -> 150 -> 60 -> 20 -> "2 $ - or a pie", one more bandage per raid repelled (`story.raids_won`, saved).
- Ambushes (GDD 4.6): from Act III each post office crate has a 20 % (Act IV 30 %, free 15 %) chance to be ambushed, deterministic per day and order. Warning line, the crate runs one train late, 2-3 bandits stand behind tiny cactuses on the west road; spotting all (interact) saves the delivery, else 40 % of each crate is lost except wheat beer (the flour stand-in: "too messy").
- Debug builds: `-- --force-event=<event id>` forces every day's event (`raiders`, `gold_rush`...), `--force-event=ambush` ambushes every order.
- Fix: the love letter button leaves the talk window once the letter is delivered.
- Duel accepts any opponent with `visual` + `resolve_incident()` (Customer or Mortimer).

## 2026-12-11 - Slice 2: Act I finished, weighted events, comic events (branch story/act1)

- Ezra's plan calibrated with tests/econ_sim.gd over 30 days: +150 $ on day 6, payments 150 $ (day 10), 450 $ (day 20), 900 $ (day 30). See docs/ECONOMY.md.
- Missed payment: the bailiff puts a SEIZED / SAISI label on 2 saloon tables; customers refuse them (claim_seat) until the late payment is paid at the bank (a missed payment can now be paid late). Journal objective "seized".
- Saves loaded past day 6 without Ezra's plan get it on load (payments already past due are waived).
- Journal: evidence x/3, the love letter's clue.
- Bessie's encores: the day after each calendar (big) event she stands on the station, chapel or hotel porch; lasso = 5 $ tip.
- Cornelius and the leaving inspector follow the navmesh (StoryDirector.walk_tween) instead of straight tweens.
- Weekdays (`Story.weekday`, day 7 = first Monday) shown in the HUD day sign.
- Random event roll per act (`Story.EVENT_TABLE`, GDD 5.3 weights incl. "nothing"); EVENT_CHANCE removed. Catch-up: money < 0 or reputation < 1.5 gives 2 days of festival / thirsty miners. Never yesterday's event, deterministic per day.
- Comic events (GDD 4.9): Old Gus's fake gold rush (empty saloon until 18:00, then a wave of disappointed diggers), the photographer (stand still 30 s at 19:00, a sharp photo hangs on the east wall for good), the misaddressed love letter (find the recipient from a clue, "Is this love letter for you?" in the talk window; success = wedding festival tomorrow).
- Running gag: Amos arrives with a food excuse when the sheriff is called (sandwich, pie, stew, "a second sandwich").

## 2026-12-11 - Slice 1: Act I playable (branch story/act1)

- Story core `scripts/data/story.gd` (`Story`): acts I-V opening by day OR level, the GDD 5.2 mandatory calendar as data (only Act I entries active), objectives, Ezra's payments, inspection rule, save sanitising. State in `Game.story` (signatures, evidence, flags, payments); save v3, v2 saves load with a fresh story.
- `StoryDirector` (`scripts/world/story_director.gd`, child of SaloonWorld): day 1 sheriff visit cutscene at last call ("The last owner lasted three days. The record is four."); day 2 guaranteed early troublemaker (none on day 1 any more); days 3-5 Bessie on the bank porch, lasso = Reverend's signature (1/5); day 5 hygiene inspection (60 s, he dirties 2 tables, spotless = +0.3 rep, else he faints and -0.3 rep). Random event skipped on implemented story days.
- Running gag: Cornelius walks to the fainted inspector or the duel loser, "measures" and leaves disappointed; a lost duel gets a caption.
- End of Act I: on the morning of day 6 Ezra grants +150 $ and 3 payments (80 $ day 10, 200 $ day 20, 350 $ day 30), paid at the bank; a late payment is recorded as MISSED (flag `missed_payment_N`, no consequence yet). The free borrow/repay stays as the emergency option.
- Quest journal (key J, rebindable): act, objective, signatures x/5, payments. Screenshot docs/screenshots/42_journal.png.

## 2026-12-11 - Fix: Escape froze the game after the intro; calmer sky clouds

- Cutscene (intro, duels) gave GameUI back PROCESS_MODE_INHERIT instead of ALWAYS, so after any cutscene the pause menu could open but never close (game frozen). It now restores the modes it found. Test: test_cutscene_gives_back_pause.
- Painted clouds: low-frequency 3-octave noise, flat two-tone (lit core, shade rim), no more shredded fragments; look-up `_sky` shot added to tools/capture_look.ps1. 3D clouds at 120-165 m drift with the wind and take the sky's cloud colours.

## 2026-12-11 - Warm environment look (sky, light, palette, horizon)

- Painted sky shader `assets/shaders/warm_sky.gdshader` (3-stop gradient, sun halo, flat two-tone streaky clouds), driven by the new `DayNight.WARM_KEYS` (dawn, morning, noon, afternoon, golden hour 17:36, sunset, dusk, night): sky, sun colour/energy, warm ambient, orange haze, cloud colours.
- Grade: filmic white 2.6 (noon no longer clips to white), exposure 1.08, saturation 1.06, aerial perspective 0.35, softer sun shadows (blur 1.6).
- Mountains tinted terracotta/coral; six monumental rock formations added at 75-100 m. Sand `dcb48e`, street `c99c74`.
- Reversible: `HTD_LEGACY_LOOK=1` restores the old sky, keys, grade, colours and backdrop.
- `tools/capture_look.ps1 <label>` renders fixed cameras (wide town, street, saloon, railway) x 5 hours on Ultra + golden hour on Low into docs/look/<label>/; `tools/refs/look_board.py` builds docs/look/board.jpg and board_profiles.jpg.

## 2026-12-11 - RAW WESTERN UI skin

- UI theme rebuilt on hand-cut wood planks and paper scraps (assets/ui/skin, generated by `tools/ui/generate_ui_skin.py` from the game's wood/sand textures; hooked into `tools/generate_assets.ps1`). Palette from the Figma mockups (docs/ui_figma/), Bitter for all text, hard shadows, no rounded corners. Panels, HUD cards, toasts, buttons (wood / red primary / danger), paper open tab, key caps, sliders, progress bars and tooltips.
- Note: `ui_theme.gd` and the generator landed inside commit 6f510ae by mistake; this commit adds the missing textures.

## Asset Integration V3

- Synced Claude's V0.7.5 catalog work and compiled 19 additional Forge construction entries. Matched the fixed counter return to the optimized counter.
- Added staged manifest import, Godot verification, runtime reconciliation and a Windows QA cycle. Closed the normal audio shutdown path and freed unattached residents at scene exit.

## Asset Forge integration pilot

- Swapped the saloon counter, round table and chair for the reviewed vertex-colored Forge exports. The legacy models remain available through `HTD_LEGACY_FURNITURE=1`.

# CHANGELOG

## 2026-12-11 - Game script
- docs/GAME_SCRIPT.md: 30-day story in 5 acts (end goals, 3 endings + secret), event catalogue (raiders, tornado, bank and train heists, snake-oil tonic, ambushes, the neighbouring Nation, baron's sabotage), schedule and weights per act, running gags, build plan. Awaiting owner validation.

## 2026-12-11 - Owner's sounds, duels, intro, weapons, clouds (assets/sound/SOUND.md)
- `tools/audio/import_owner_sounds.py` converts the owner's recordings (WAV/AIFF, stdlib) into assets/audio: music_lonely_cowboy (main menu loop), music_intro, music_duel, voice_best_shot, gun_unholster, lasso, boot_1..6 (cut from the boot-steps recording). assets/sound/ is now ignored by Godot (.gdignore). Synthesized `gunshot`.
- Street duels (`scripts/world/duel.gd`): new incident option. The challenger's taunt ("come on, get your best shot", player only), standoff on music_duel, DRAW!, interact draws (unholster) and fires; drawing early is a foul; music stops at the first shot. Win: +reputation and a $20 bounty; loss: $25 doctor's bill and -reputation.
- New-game intro (`scripts/world/cutscene.gd`): the stranger walks into town at sunrise on music_intro and is shown his saloon; Escape skips.
- Weapons and clouds converted from assets/models/weapons/*.zip by tools/refs/convert_refs.py: 6 revolvers (weapon_*.glb, the challenger draws one at random, the player uses the Schofield), 4 sky clouds replacing the old cloud.
- Townsfolk: duel and aim animations; `CharacterVisual.hold()`.
- Lasso on cows and donkeys (interact): rope sound, the animal stops and turns to protest.
- Player footsteps use the owner's cowboy boots (plus a sand scuff outdoors).

## 2026-12-11 - Townsfolk in the prototype D style
- `tools/forge/families/townsfolk.py` replaces the legacy townsfolk generator (`characters.townsfolk_legacy`, no longer exported): D-style modular parts (3 morphs, vest/jacket/apron/overalls/skirt/poncho, 4 hair, 3 beards, 3 mustaches, 8 hats, 7 accessories incl. holster), per-part AO bake, 7198 tris.
- New animations: contrapposto idle in three variants (hand on hip, mirrored, slouch), walk with pelvis twist/knee flex/foot roll/counter-rotating chest, gestures (drink, cheer, angry) that clear the poncho; the poncho is skinned to the upper arms (`drape_weights`).
- `Archetypes.roll` uses the new part names, adds the poncho (cowboy, outlaw, drifter, farmer) and holsters.
- `CharacterVisual` adds a FaceRig on models with face bones: expression per pose, random blinks, asleep beyond 14 m; each person gets a fixed idle variant and loops start out of phase.
- `tools/forge/render_anims.py`: animation contact sheet (docs/characters_proto/anim_sheet.png).

## 2026-12-10 - Prototype D (sheet match)
- `tools/forge/families/cowboy_ref.py`: chunky blocky cowboy matching the owner's sheet (draped zigzag poncho, sausage head-neck, contrapposto idle, AO baked per face). Boards `board_d.png`, `board_d_vs_sheet.png`, video `proto_cowboy_d_animations.mp4`.
- Fix: character vertex colours were treated as sRGB twice (too dark); FaceRig lid range widened.

## 2026-12-10 - Character overhaul phase 1 (branch characters-ugly-proto)
- Three ugly low-poly cowboy prototypes (A raw, B goofy, C western) after the owner's style sheet: hand-placed vertex rings and convex hulls, flat shading, game skeleton + face bones, the 14 game actions. `tools/forge/families/cowboy_proto.py`, sources in `art_src/characters_proto/`.
- `scripts/npc/face_rig.gd`: 8 expressions (pupils, lids, jaw, head tilt).
- Benches: `tools/forge/render_proto.py` (Blender), `tools/proto_bench.ps1` (Godot studio/world/anim), `tools/forge/proto_board.py` (boards). Report: docs/characters_proto/REPORT.md. Game characters unchanged.

## 2026-12-10 - Deadpan absurd characters (owner rejected the chibi pass)
- Townsfolk restyled after the owner's How to Fish reference (style only, original western cast): adult body kept, long 'thumb' head flowing into a thick neck, huge bulging eyes with pin pupils, clenched-teeth grimace, thin worried brows, small ears, hands with four fingers and a thumb, per-face mottled colour attribute (faceted dirty finish). Same skeleton, part names, material slots and animations. 6162 tris.
- Forge: animated exports carry the active colour attribute (`export_vertex_color='ACTIVE'`).
- `tests/cast_bench.gd` pose row (saloon chair, drink, cheer, angry, walk, talk, laugh): `docs/compare/models/cast_v10_*.png`. The rejected chibi pass stays in git (72b9b05, cast_v09_*).

## 0.8 — Gameplay & immersion update, report: docs/V08_REPORT.md
- Stutter fix: customer spawn hitch behind the 36-NPC saloon stutter (17.2 -> 7.0 ms per spawn); per-frame trace tool.
- Codex asset-integration/v4 merged after review: 74-piece catalogue, ceiling placement (chandelier), Forge scenery.
- Game feel: accel/decel, coyote time, jump buffer, lean, landing dip (Motion setting), customer reactions, floating rewards, placement pop, tap/sink feedback, closed-door hours, level-up banner.
- Day loop: announced train rushes then a breather; the day summary explains its causes.
- Staff: cleaner, waiter, musician (ledger, wages, real navigation).
- Daily events (6), shown on the goals card; residents talk about them.
- Resident friendships and rivalries with their own exchanges; rooster at dawn.
- Low profile keeps a cheap sun shadow. Demo tour extended.

## 0.7.5 — Convergence update (Claude V0.7 + Codex Asset Forge V2), report: docs/V075_REPORT.md
- Comparison benches in Godot (same light, camera and pose) and boards for characters, faces (proposals A/B/C/D, A stays in game), animals, buildings and lighting (docs/compare/v075/).
- Build catalogue 15 -> 54 pieces (39 Asset Forge V2 vertex-colour GLBs in assets/models/forge2): categories, search, level unlocks, icons rendered from the meshes, footprints tested (cactus and rug colliders fixed).
- Rooster, donkey and rabbit (V2) live in town, with procedural bray and crow.
- Street conversations: greeting by name, question/answer by topic (train, trouble, saloon reputation, time of day), reaction gesture; residents turn to the arriving train.
- Gamepad: active-device detection; prompts, guide and build hints show pad buttons when a pad is used.
- Wooden footsteps inside every building.
- Exe: scripted play-through inside the exported build (tools/autoplay_exe.ps1), real exit code.
- Portable FFmpeg (provenance in the report); demo.mp4, 33 MB, kept out of the repo.
- run_tests watchdog: stops on a parse error instead of hanging.
- Codex V2 buildings compared and not adopted (weaker western identity).

## 0.7.0 — in progress — Quality update
### Lot B: 3D models
- Townsfolk rebuilt in `tools/forge/families/characters.py` (same parts, bones, materials and animations): rounded faceted skull with a narrower jaw, eyes with highlights, brows, ears; hair as caps cut by a sloped plane; torso/vest/jacket/apron/overalls as shaped lathes with the belly part of the silhouette; lapels, mitten hands, round shoulders. Bench: `tools/capture_cast.ps1 <tag>`; boards docs/compare/models/characters_*.jpg.
- New organic primitive `Part.loft()` (forge core). Dog, cat, chicken and cow rebuilt as lofted bodies with legs bent at the hock, paws/hooves, snouts, horns (docs/compare/models/animals.jpg). Horse trough rebuilt (flared planks, iron bands, trestle feet).
### Lot H: GPT assets
- `docs/ASSET_INVENTORY.csv` is now per file: id, resolution, alpha, automatic cut-out check, one of 7 statuses (used 126 / ready 384 / needs_retouch 41 / 3d_reference 71 / future 56 / duplicate 76 / rejected 39), destination, code reference, justification. Flagged cut-outs reviewed on magenta (docs/compare/gpt_flags.png).
- The sheriff's WANTED board prints a daily GPT portrait in the blank template, with the name and reward under it.
### Lot K: build
- Windows exe rebuilt (131 MB), `tools/smoke_exe.ps1` exit code 0; demo tour re-recorded (72 s avi, not committed).
### Lot A: UI/UX redesign
- Design system in `scripts/ui/ui_theme.gd` (docs/UI_DESIGN_SYSTEM.md): colour/type/spacing/radius/motion tokens, Bitter + Source Sans 3 (OFL) next to Rye, button variants (primary/secondary/ghost/danger), tabs, chips, key caps, toasts, row cards, empty states, two-step confirm.
- New HUD (status card, goals card with check boxes and counts, guide card, key-cap prompt, held-item chip), toasts on their own layer above modals, HUD fades while a modal is open and hides goals/guide in build mode.
- Main menu (gradient, primary action, Continue only when a save exists, staggered entrance), loading card (V12 "saloon night" illustration, tips) and fade-in into the town.
- Shops/services/inventory/progress/bar/ledger/dialogue/incident/summary/pause/mini-game/map shells rebuilt on the components; refreshing a shop keeps scroll and skips the entrance; pause Quit/Main menu ask for confirmation.
- Settings in tabs (Game / Controls / Audio / Display) with value read-outs; build-mode actions rebindable; stick dead zone setting; punctuation keys shown as glyphs.
- Build mode card: item icon, validity chip with the reason (aim, wall, taken, window/door, floor, outside, blocked), key hints from the active bindings. Wall pieces can no longer cover a window or the door.
- Before/after boards: docs/compare/ui/ (tools/refs/compare_ui.py); 720p and ultrawide passes: tools/capture_res.ps1.
### Lot D: NPC draw calls
- Characters are one vertex-coloured surface (~49 -> ~6 draw calls each); 50 NPC street view 3957 -> 2068 draws, 7.2 -> 3.5 ms on the RTX 4060 Ti (docs/PERFORMANCE.md).

## 0.4.0 — in progress — Living town, Asset Forge, gameplay expansion
### Settings and audio mix
- Main-menu settings hide the home controls, keep their layer when preferences change and scroll independently of the Back button.
- Corrected wind, train and church bell routing, added exact mute at zero and reduced loud transients and background layers.
### Horse art pilot
- Rebuilt the stable horse with a faceted neck and muzzle, cream blaze, swept mane and shaped hocks. The GLB has 988 triangles and retains the stable's coat and mane variants.
### 3D asset review
- Reviewed all 165 GLBs and regenerated 27 models. Repaired animal silhouettes, cactus joins, glass cavities, overlapping prop faces and zero-area triangles.
- Recorded the complete model inventory, two views per model and selected in-game views in [the asset review](docs/asset-review/README.md).
- The scripted full day now clears dirty tables and escorts rowdy customers through the normal interaction.
### Game feel & content expansion (post-Lot F)
- Train wheels are separate `train_wheel` models spinning with the train speed. Central `Icons.tex` loader. Customers reserve stock (`Game.reserved`).
- Barber / undertaker / stable services (shave, tonic, insurance, courier buffs). Economy simulator (`tests/econ_sim.tscn`, docs/ECONOMY.md); tap costs, legendary price rebalanced.
- Progression (`Progression`): XP, 30 levels, 6 skills with effects, ranks, achievements, drink collection (key P).
- Game feel: hand kick/sway/pop, landing dip, sprint FOV, motion setting; surface footsteps. Mini-games: darts and memory (V8 art, no stakes).
- Saloon layout (key B inside the saloon): furniture bought in the store (Furniture tab) placed on fixed slots that stay clear of NPC paths; comfort raises patience and tips (cap +15 %). Saved.
- First-day guide (7 contextual steps in the HUD, +30 $ at the end; old saves skip it).
- Contextual resident greetings (level, money, night, comfort) and a friend line per resident (`Dialogue`).
- Menu board lists the house taps only; darts interactable moved to the 3D dartboard.
- Scripted full-day scenario test; Windows build rebuilt (128 MB), boots and exits 0.
### V0.6 - quality update
- Audit (docs/AUDIT_V06.md). Settings: ultra profile, music/SFX/ambience buses and volumes, UI scale, gamepad bindings (move, look, buttons), menu focus for pad/keyboard, modal pop-in and note fade, HUD wrapping fix, Host/Join stubs removed, version 0.6.0. Bloom now Ultra only (docs/GRAPHICS.md).
- Performance lab (tools/perf_lab.ps1, docs/PERFORMANCE.md): NPC density x profile, avg/1 % low/CPU/GPU/draws/VRAM/RAM.
- Free build mode replaces the 10 fixed slots (docs/BUILD_MODE.md): ghost preview, rotate, grid and wall magnet, grab/store, undo/redo, 4 finishes, 15 items, navmesh-safe placement, V0.5 saves migrate.
- Audio director (buses, muffled interior, night piano, jingle, sfx cap) and V7 FX library (docs/AUDIO_VFX.md). Calmer grading with before/after board. Head gaze toward the player. Dominoes. Centralised asset pipeline (docs/ASSET_PIPELINE.md, decisions column, contact sheets). Cactus and rock regenerated (docs/compare/forge_board_cactus_rock.png). Scripted demo tour and 72 s movie (tools/demo.ps1).
- CORRECTION: the earlier "exe exits 0" claims (Lot F and the first V0.5 rebuild) came from `$?` of the wrong command and were not reliable. A real check (tools/smoke_exe.ps1) found a heap-corruption crash at exit introduced in the audio/FX commit (orphan particle emitter used only to borrow its mesh); fixed, exe now exits 0.
### Lot A — audit, optimisation, Asset Forge
- `tools/forge/`: shared core (palette, `Part` with lathe/prism/chamfer, families, triangle budgets, `assets/models/MANIFEST.json`), 55 new parametric models, control-render sheets in `docs/forge/` (`tools/forge_previews.ps1`). See docs/FORGE.md (including the study of the external Blender repositories: nothing installed).
- Every box is chamfered automatically: the 75 first-generation models lose their raw-cube look.
- Interiors are hidden beyond 16 m and skip the sun shadow pass: street draw calls -51 %. Captures measure the mean frame time over 60 frames (docs/PERFORMANCE.md).
### Lot F (partial) + build
- Town map (key M, `TownMap`): real building footprints, open/closed dots, V11 markers, train, parcels, player arrow. Inventory panel (key I). Both rebindable.
- Sounds wired: wood/sand footsteps, animal voices, shop bell, pour, glass clink.
- `docs/ASSET_INVENTORY.csv` regenerated (793 files: 107 integrated, 506 to integrate, 124 reference).
- Windows build rebuilt (`builds/windows/HowToDrink.exe`, 126 MB); it starts and initialises Vulkan (smoke run, exit 0).
### Lot E — catalogue, shops, economy
- `Catalog` (scripts/data/catalog.gd): 43 drinks (3 house taps + 40 from the V13 pack) with family, glass, colour, icon, buy/sell price, recipe, prep time, rarity, unlock rule (day / reputation / license) and customer favourites; 14 ingredients (V5/V2 icons), 8 glasses with real 3D models.
- `Game` economy: shelf stock, pantry, owned glasses, licenses, bank deposit (+3 %/day) and loan (+10 %/day), mixing batches in real time, post-office crates that travel by train and wait at the station as parcels, hotel nap, chapel offering. Save version 2 (v1 saves still load, bad data is sanitised).
- `Services` UI (scripts/ui/services.gd): general store (ingredients / ready-made / glassware / saloon upgrades), bar menu (take, mix), bank, post office, station, hotel, sheriff (licenses) and chapel, reached from the building counters (shops closed outside their hours).
- Customers order from what is stocked and unlocked, weighting their archetype's favourites; the held drink uses the real glass model.
- Fix: "Parse JSON failed" no longer logged (save loading uses `JSON.parse`), duplicated `NOTE_TRAIN` key split into `NOTE_TRAIN_ARRIVES`.
### Lot C (part 2) + Lot D — living town, day/night
- Full-day clock: morning 06:00-16:00 (150 s) then the open saloon 16:00-24:00; `Game.hour()`, `Game.period_of()`, `Game.forced_hour` (debug/capture).
- `TownSim`: 17 persistent residents (Residents.ROSTER) with job, shift, home gate, personality; staggered round-robin thinking (one resident per frame), routines (commute, work at the counter, lunch on a bench, errands in open shops, chats, evening in the saloon where they become real customers with their own name and drink), unreachable-destination fallback, stuck handling, seats (8 bench seats), animations paused beyond 45 m. Closed shops show a sign and block their doorway.
- Travelers arrive with the animated low-poly steam train (timetable 8:30, 12:00, 15:30, 18:00, 21:30; whistle, chug, smoke) and leave with the next one.
- Animated animals (dogs, cats, chickens, cow) with procedural leg/head/tail animation.
- Dialogues with residents: V6 GPT portrait when the archetype has one, otherwise a live 3D bust; friendship grows with a daily chat and is saved.
- `DayNight`: sun, moon, sky/fog/ambient keyframes (sunrise, morning, noon, afternoon, sunset, dusk, night), stars, 8 street lanterns with lights, lit windows, saloon lamps, birds / crickets / night wind, church bells, blowing dust, tumbleweed.
- 20 new procedural sounds (tools/audio/generate_ambience.py).
### Lot C (part 1) — modular characters
- `townsfolk.glb` (forge family `characters`): one 18-bone skeleton, 59 skinned parts (3 morphologies, 3 noses, 4 hairs, 3 beards, 3 moustaches, 8 hats, vest/jacket/apron/overalls/skirt, 9 accessories) and 14 shared animations (idle, walk, run, sit, sit_drink, talk, serve, pickup, drink, laugh, angry, cheer, drunk, work). Loops are real leg/arm cycles; walk speed scales the cycle.
- `Archetypes` (scripts/data/archetypes.gd): 17 archetypes (sheriff, banker, barber, shopkeeper, merchant, postal clerk, farmer, traveler, cowboy, undertaker, hotelier, station clerk, musician, townsperson, miner, outlaw, stranger); a seed gives a repeatable look. V6 portraits copied to assets/ui/portraits for dialogues.
- `CharacterVisual` rebuilt: keeps the parts of one look and merges them into one skinned mesh (34 characters: 8015 -> 771 draw calls). Customers use archetypes; satisfied customers sometimes leave with the drunk walk; drinking customers play the drink animation.
- Tests: 165 passed (new `test_characters`).
### Lot B — saloon rebuilt
- New shell: thick plank walls, dark wainscot, muted green striped wallpaper (GPT V10), darker plank floor, beamed ceiling, sash windows with glass, door frame.
- New bar: two raised-panel counters with a brass foot rail, mirrored back bars with shelf towers and 70 tinted bottles (MultiMesh), cash register, beer tower, bar stools, spittoons, zinc sink (washing), glass rack, ice box, keg rack and crates.
- Wagon-wheel chandeliers and oil wall lamps (less orange light), round pedestal tables with spindle chairs, longhorn trophy, regulator clock, dartboard, chalk menu board listing the drinks, framed GPT paintings and wanted posters.
- New facade: balcony with railing, bracketed cornice, dark sign board with a gold rim, shuttered upper windows, hitching rails.
- `SaloonWorld.DECOR_SLOTS`: six free spots for furniture bought later.

## 0.3.0 — 2026-12-10 — Open town (P0/P1)
### Changed
- **Every town building can be entered**: bank, general store, barber (second store), sheriff, hotel, post office, undertaker, offices, stables, church and station. Each has a real opening, a springy door, a walkable floor, walls, ceiling, lanterns and furniture that fits its trade. There is no loading screen and no teleport.
- **Precise collisions.** Buildings use their own mesh as collider (trimesh) instead of a full box. Porches, steps and thresholds can be walked on, and NPCs can path inside (navmesh test for each building, and the hotel upstairs through the stairs).
- `convert_refs.py` now hollows the CITY buildings in Blender: boolean interior, door and windows; boolean cap faces outside an object's bounds are removed (they made invisible walls); a JSON sidecar gives Godot the interior, door, porch and window data.
### Added
- Building kit, 40 new procedural models: door leaf, porch steps, stairs, railing, partition, shop and teller counters, shelves with goods, vault, safe, filing cabinet, bookcase, bed, wardrobe, jail cell, mail cabinet, pew, altar, coffin, workbench, hay bale, stall, horse, barber chair, stove, anvil and more.
- `scripts/world/building.gd` (Building) and `scripts/world/interiors.gd` (Interiors, one furnishing function per trade, GPT parquet/brick/plank textures, GPT posters, signs and decor).
- Interactions inside: bank balance, wanted posters with fictional outlaws, post letters, shave at the barber (once a day, +reputation), coffins, hotel bed, horses, pews, station board.
- Railway line and the station on it; stables moved next to it.
- `tools/refs/inventory_gpt.py` → `docs/ASSET_INVENTORY.csv`: status of every file in the 13 GPT packs.
- Captures: one interior and one entrance view per building, and a PERF line (fps, draw calls, primitives, VRAM) per shot.

## 0.2.0 — 2026-12-10
### Changed
- **The town is rebuilt from the reference models.** It has a 68 m main street and two rows of buildings: undertaker, bank, post office, store, sheriff, hotel, offices and a second store. In the distance: church, station, water tower, windmill, stables, wagon, tent and campfire, chickens, a ring of mesas, real cacti and rocks, and clouds.
- **Painted textures from the GPT packs.** Every wood surface, the sand and the street get a painted grain. The grey detail maps are tinted with the palette, so the art direction keeps its colours.
- **Interface.** GPT icons are added to the HUD (money, reputation, clock, open/closed). Customers show the icon of the drink they ordered, or anger when they turn rowdy, and the day summary has an illustrated backdrop.
### Added
- `tools/refs/convert_refs.py`: reproducible Blender conversion of the reference packs. It clusters the CITY objects by building, then flattens materials, drops each model on the ground, centres it, makes it face forward, scales it and exports a GLB.
- `tools/refs/extract_gpt.py`: extracts and converts the GPT images actually used. Both scripts are wired into `tools/generate_assets.ps1`.
- `assets/gpt/GPT_ASSETS.md`: index of the 13 GPT packs and their intended use.
- Test: north-row buildings get a collider fitted to their mesh (60 checks).

## 0.1.1 — 2026-12-10
### Changed
- The game is renamed **How to Drink** (project, menu, docs, exe `HowToDrink.exe`).
- Owner logos integrated: the main menu shows the logo, a boot splash is added, and the window icon is detoured (`icon_transparent.png`, `icon.ico`).
### Added
- `docs/prompts_gpt_image/`: 181 GPT Image prompts (town, saloon, props, characters, decor, cellar/mini-games, UI, textures, Steam), with a shared style block.
- `assets/ref-models/REF_MODELS.md`: catalogue of the 12 reference packs (contents, triangle counts, probable CC-BY licences, recommended uses) with rendered previews.
- `assets/concepts/<category>/`: drop folders for the generated concept images.

## 0.1.0 — 2026-12-10 — Phases 0–2 (vertical slice)
### Added
- Infrastructure: Godot 4.7.2 portable, export templates, git, PowerShell automation (generate, import, test, capture, export).
- Procedural asset pipeline: 35 low-poly GLB models (furniture, walls, floor, facade, storefronts, props, desert, a modular character with 2 hats) and 12 synthesized sounds, including an original piano loop.
- FPS controller: walk, run, jump, crouch with a ceiling check, mouse look, head bob, footsteps, layout-independent keys.
- Generic raycast interaction with context prompts; carrying drinks and dirty mugs.
- Saloon interior, street, five storefronts, mesas, cacti and bounds; runtime-baked navmesh; springy swing doors.
- Customers: 8 archetypes, state machine, patience bars, orders, payment and tips, dirty tables, troublemaker incidents with 3 dialogue options.
- Day cycle with goals, last call, end-of-day report and autosave; 4 upgrades through the office ledger.
- UI: main menu (3D background), HUD, ledger, incident dialogue, summary, pause, settings (sensitivity, invert Y, volume, quality, fullscreen, language, key rebinding). FR and EN.
- Save system: versioned JSON, atomic write, .bak rotation, corruption fallback.
- 59 automated headless tests; screenshot capture; Windows release export.

- V4 candidate brings Claude's roster of seven animated species together with the Forge catalog, ceiling fixtures and ten scenery resources.

- The V4 release candidate synchronizes Claude through `a5abbd6`. Ceiling saves preserve their mount height. The shop and pantry use the cropped Forge mint sprite.
