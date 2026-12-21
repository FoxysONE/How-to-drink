# PLAYTEST CHECKLIST - HOW TO DRINK alpha (1.0.0-alpha.2, 2026-12-14)

Only the owner's first playtest (2026-12-13, docs/PLAYTEST_1.md) has been played by a human. Everything added since (the whole "Features to check" table below marked NEW) has only passed the automated suite: nothing about its feel is validated. Tick what you actually played; write what felt wrong, not only bugs.

## Before you start

- Build: `tools/export_playtest.ps1` makes `builds/playtest/HowToDrink_Playtest.exe` (debug export, one file, with this checklist and LISEZMOI_PLAYTEST.txt) and smoke-runs it. Double-click to play.
- In that build or an editor run, **F10** opens the debug console (`help` lists commands). The release build (`tools/export.ps1`) has no console.
- Settings > Game > **Playtest statistics** ON (or start with `-- --telemetry`). Stays on this computer.
- At the end: Settings > Game > **Export playtest report**, or `report` in the console. Files in `%APPDATA%\Godot\app_userdata\How to Drink\telemetry\` (session JSON + report .md). Send the .md with your notes.
- Saves from the previous build (1.0.0-alpha) load: no lasso, no guns, a clean floor and an unnamed saloon are the defaults.

## Quick route (about 30 min): the novelties without the campaign

1. **New game** (2 min): name the saloon in the panel (the facade board shows it), watch the arrival, skip nothing. Then F10: `quickstart` (day 12, level 6, $600, the lasso in the hotbar, whisky license, stock, three stains). F10 again to close.
2. **Behind the bar** (5 min): hotbar 1-6 / wheel. Take the tray from the counter by the taps, fill it at the taps (several layers), walk and turn: does the stack sway and topple believably? H / right click drinks the glass in hand (try 3 shots: view roll, drift). Put a glass down on a table (E on the table top), take it back.
3. **Clean** (3 min): broom slot, sweep the stains (3 strokes each, glint). Push a barrel, tip a chair, light/put out a lantern, play the piano.
4. **Open the saloon** (5 min): serve from the tray; watch customers hold and sip the real glass, chat at tables, rivalries, a clumsy customer. F10 `inspect`: the hygiene inspector arrives, talk to him (his checklist), fix what he lists before the timer.
5. **Darts and cards** (5 min): darts at the oche (hold to charge, release), Lefty throws back, banter, crowd. E on the trapdoor behind the bar, down the stair to the cellar (stock shelves follow the bar stock), through the curtain to the card room: E on the free chair, a hand of Twenty-One (no betting), talk to the three regulars.
6. **Town** (6 min): M for the map. `tp gunsmith` (buy a revolver; guns have no use yet), `tp stable` (the lasso hook; lasso your horse or an animal, lead it along a wall: it slides, never enters a building), `tp mine` (Old Jeb, into the gallery, E on the vein 3 times). Listen: footsteps change by surface, ambience by place and hour (crows by day, coyote at night, drips underground). Talk to a resident in the street (in-world talk: camera, subtitles, numbered choices).
7. **Bank robbery with the lasso** (4 min): `event bank_robbery`, open, serve the Gentleman 3 drinks, at 17:00 chase him and lasso him (or broom him): his own outcome, Amos's joke, achievement "Rope justice".
8. **An ending** (2 min): `ending legend` (or any of sold, treasure, legend, unmasked, mayor, nation, tycoon, holds): runaway train, confrontation, the new ending screen with its illustration.
9. Save, quit to menu, load: same day, money, saloon name, lasso, stains.

Other places: `tp saloon`, `cellar`, `bank`, `station`, `church`, `barber`, `hotel`, `sheriff`, `post_office`, `general_store`.

## Story route (45-60 min)

1. New game: intro cinematic, tutorial to the first served customer, first day summary.
2. Play days 1-3 for real: serve, clean, mix, buy stock, open/close, day summary goals. Day 3: lasso Bessie (the lasso costs money at the stable).
3. `day 5` then open: the real hygiene inspection (scores the actual room).
4. `act 3` then play one day: tornado or robbery event, cutscene, notes after the cutscene (no toast during it).
5. `act 5`, `fair`: play the Fair evening, last call, run to the switch, confrontation, ending screen, free play note.
6. One free-play day: Monday perk note (`day N` to a Monday: day 7, 14, 21...), a resident's request (4th goal row), stock the drink, serve it.
7. Save, quit to menu, load: same day, money, ending, goals.

## Full campaign (6-10 h target)

Play from a new game without console commands. Note the real time at: end of Act I, first Ezra payment (day 10), Act III, Vandermolen's visit, the election, the Fair, the ending. Telemetry records the act times too.

Watch for: days that feel identical, waiting with nothing to do (telemetry "idle"), goals that feel unfair, money piling up with nothing to buy (guns and the lasso are the new sinks), events that repeat too often, whether you ever go back to the mine, the darts or the card room after the first time.

## Features to check

| Area | Check |
|---|---|
| NEW Saloon name | Panel at New game and on save; the facade board and the sign show it; odd characters are dropped |
| NEW Tray | From the counter by the taps; fills without limit in layers of 7; sway and topple of a 3+ layer stack; G throws it; putting it back returns bought drinks |
| NEW Drinking | H / right click drinks the glass in hand or the tray's top glass; drunkenness 0-3 (roll, drift, FOV), wears off; darts sway when drunk |
| NEW Hotbar | 6 slots, keys 1-6 / wheel: hand, tray, broom, lasso once bought; select sounds, short switch animation |
| NEW Broom and stains | Broken glasses, spills and mud make stains; 3 strokes clean one; dirt lowers satisfaction; whacking a rowdy customer sends him off; stains fade overnight |
| NEW Hygiene inspection | Day 5 (or `inspect`): scores tables, mugs, broken tables, stains, litter; his checklist in the talk view; is 60 s fair? |
| NEW Customers' glasses | They hold, lift and sip the real glass, put it back between sips |
| NEW Placing | E on a table/counter top puts the drink down with a sound; E takes it back; a thrown glass or shoved barrel knocks it off |
| NEW Darts | Hold to charge, darts stick, score from the hit point, running HUD score, Lefty walks to the line, banter, crowd reactions, pays like a minigame |
| NEW Lasso | Bought at the stable; spin (hold left), throw (release), reel (right click); catches the horse, animals, raiders, rowdy customers, the bank robber; led creatures slide along walls and never enter buildings; the rope slips on walls, height changes, cutscenes, day end, mounting |
| NEW Bank robbery by lasso | Catching the Gentleman with the lasso or broom is its own outcome ($40, +0.05 rep), Amos's line, "Rope justice" |
| NEW Cellar and card room | Trapdoor behind the bar (refuses to close on you), stair, casks, stock shelves = bar stock (E opens the bar panel); card room with three named regulars, Twenty-One without betting, chalk slate challenges |
| NEW Gunsmith | East end of the south row; 12 items, 6 revolvers; buying works and is saved; guns have no gameplay use yet |
| NEW Mine | Path and signpost from the east end of the street; Old Jeb; walkable gallery; the vein pays $4, 3 times a day |
| NEW In-world talk | Camera frames the speaker (never inside a wall, also in small rooms), subtitles, numbered choices; interruptions (speaker leaves, shove, fight, cutscene, closing); babble voices per archetype; faces react |
| NEW Map | M: parchment, north up, every lot incl. gunsmith and mine, legend, heading arrow |
| NEW Saloon life | Table chats, two rivalries, memory lines, clumsy customers, seat changes, onlookers, reactions to new furniture, glass breaking, snakes; not too chatty? |
| NEW Reactive props | Barrels/crates/carts pushable, chairs tip, signs sway, lanterns switch, piano plays, church bell rope, shop door bells; wood splinters on the 3rd hit, metal never breaks |
| NEW Sound | Contact sounds by material, footsteps by surface, ambience zones per building and hour |
| NEW Ending screen | Framed illustration (8 endings), epilogue, stat tags, 8 ending slots, keep open / main menu |
| NEW Ride arm | Gallop (sprint on horseback): the veiny forearm on the reins appears; gone at a trot or off the horse |
| Daily goals | Customer goal reachable on a normal evening at every stage (day 1 = 5, late game capped by capacity) |
| Notes | No routine toast during cutscenes; story notes appear after the cutscene and after the ending screen |
| Economy | Prices, crate costs, licenses (spirits ~day 8-10, legendary ~13-15), Ezra's payments (150/450/900 $), lasso and gun prices |
| Events | Raids on Mondays, tornado day 14, train robbery 16, delegation 18, bank 23, election 25, Fair after day 28 |
| Endings | All 8 reachable: `ending sold`, `treasure`, `legend`, `unmasked`, `mayor`, `nation`, `tycoon`, `holds` |
| Free play | Weekly perk per ending, requests, town growth every 10 days, new achievements, no campaign event coming back |
| Town | Walk saloon -> ranch, stable, station, church, gunsmith, mine; the Fair stalls do not trap NPCs |
| Build mode | Move tables, buy furniture, every seat still reachable; the trapdoor area stays free |
| Saves | Save/load mid-day, after the ending, in free play; an alpha-1 save loads |
| Settings | Rebind keys (incl. drink H, drop G), gamepad, volume, language FR/EN, UI scale, telemetry toggle |
| Saloon upstairs | Stair, gallery, owner's room (bed skips the morning), balcony door, rooms 1-3 |
| Horse | E on the horse at the saloon rail; walk / trot / gallop; no riding through doors; hitch at the stable, whistle; lead rope to the rail when hitched |
| Money sinks | Rooms to let, brass taps, icebox, booked evenings, homestead fund in free play, lasso, guns |
| Performance | FPS in the street at noon and at night with the Fair, in the saloon on a full evening, in the mine (telemetry FPS samples) |

## Debug console commands

`money N`, `rep X`, `xp N`, `day N`, `act 1-5`, `event ID`, `evidence`, `signatures`, `vander_refused`, `fair` (Fair tonight), `finale` (runaway train now), `ending ID` (train, confrontation, ending screen with that ending), `freeplay ID` (skip to free play after an ending), `endtime` (last call now), `report` (write the telemetry report), **`quickstart`** (day 12, level 6, $600, lasso, whisky license, stock, stains), **`tp PLACE`** (saloon, cellar, bank, gunsmith, stable, station, church, barber, hotel, sheriff, post_office, general_store, mine; not on horseback), **`inspect`** (the hygiene inspector now, saloon open). Jumps do not replay skipped story mornings: use them to test one feature, not the story's continuity.

## Known limits

- Final confrontation (mockup 16) and journal ledger (mockup 14) screens still use the old layout.
- Guns are bought and saved but have no gameplay use yet.
- Horse v1: no feeding or care, no jumping, the rider is not drawn (first person, apart from the gallop arm).
- Twenty-One has no betting (by design); dominoes and memory are unchanged.
- Debug console exists only in debug builds.
- Saloon life and game-feel lots were tuned headless only: frequency of chatter, sounds and the TalkView camera need your ears and eyes.
