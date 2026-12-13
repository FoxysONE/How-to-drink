# Owner playtest 1 (2026-12-13): triage

Every item from the owner's first playtest, with its status. Lots are ordered by priority: broken things first,
then saloon quality, then new content (which needs the owner's go on scope).

Status: **FIXED** (code done, tests pass), **TODO** (understood, not started), **ASK** (needs an owner answer),
**OTHER SESSION** (handled by the building-redesign session).

## Lot A: broken (fixed in this pass)

| # | Owner note | Cause | Status |
|---|---|---|---|
| A1 | Shop: can't see the goods, so can't buy anything | `GameUI` was never in the `"game_ui"` group that `Interiors.service` looks up: **every town counter** opened nothing (store, bank, post office, station, undertaker, barber, hotel, sheriff, chapel, Gazette map). Tests called `Services.open` directly, so they never saw it. | FIXED + test that presses each counter |
| A2 | Can't ask for mail | same as A1 | FIXED |
| A3 | Can't check the bank account | same as A1 | FIXED |
| A4 | Can't try the coffin | same as A1 | FIXED |
| A5 | Station: can't check the timetable | same as A1 | FIXED |
| A6 | Closed the saloon, people still there + black screen | `Cutscene` started with an opaque black veil; the sheriff's day-1 visit (at last call), the delegation and Vandermolen played their whole scene on black (~8 s). Customers also stayed until their patience ran out. | FIXED: veil starts clear; at last call waiting customers go home, orders wait 25 s at most, drinks are finished in 12 s |
| A7 | Game and progress not saved | Saving only happened after the day summary (and from the pause menu). The black screen (A6) made it look like a crash, so the day was never finished. | FIXED: autosave when the doors open, on "main menu" and on quit |
| A8 | Must jump as soon as the floor rises 1 cm | No step-up in the player controller | FIXED: `Player._step_up`, ledges up to 32 cm |
| A9 | Graphics should default to Ultra | default was Medium | FIXED (existing settings files are moved to Ultra once) |
| A10 | Door sounds awful, heard across the whole town | harsh saw-wave creak, no max distance, every NPC door played it | FIXED: new wooden knock + soft hinge, 14 m range, only doors near the player sound |
| A11 | The wash tub is IN FRONT of the counter | placed on the customer side | FIXED: behind the bar end, against the wall |
| A12 | Balcony: the bench is INSIDE the saloon | it was on the landing by design | FIXED: two benches on the balcony deck |
| A13 | Hotel 2: stairs upside down | | OTHER SESSION |

## Lot B: saloon quality (next)

| # | Owner note | Plan | Status |
|---|---|---|---|
| B1 | Wallpaper in the saloon | patterned wallpaper texture above the wainscot (generated texture, palette key) | TODO |
| B2 | Red bunting removes the wall texture | look at `bunting_swag` against the walls (z-fight or material override) | TODO (to reproduce) |
| B3 | Redo the door textures | `door_wing` / `door_leaf` generators: planks, frame, iron hinges | TODO |
| B4 | Saloon design bugs, boarded windows, etc. | review the hall from inside, list every defect with captures | TODO |
| B5 | Name your saloon | text field at New game + in the ledger, shown on the facade sign and the HUD | TODO |
| B6 | More tables and chairs, new arrangement | new default layout with more seats (check `Game.seats`, economy) | TODO |
| B7 | Price board inside the saloon | chalk board by the bar listing today's drinks and prices (live from Catalog) | TODO |
| B8 | Can't drink + no hotbar + a tray system | drink (H / right click) with drunkenness; endless swaying tray (`Tray`). Hotbar still to do | FIXED (hotbar TODO) |
| B9 | No physics when throwing an object | drop/throw spawns a rigid glass/bottle that bounces and breaks | TODO |
| B10 | Glasses and drinking animations not right | redo customer sip animation and glass attachment | TODO |
| B11 | Stains on the floor; clean them or hit thieves with the broom | broom item: wipe stains (cleanliness), swing at a thief/troublemaker | TODO |
| B12 | Dominoes design is not logical | owner: "I play against a box standing nowhere" -> a table with a seated opponent | FIXED |
| B13 | Darts: a real 3D game where you throw darts | 3D board on the saloon wall, aim with the mouse, physical darts | TODO |

## Lot C: world

| # | Owner note | Plan | Status |
|---|---|---|---|
| C1 | Tie my horse so it doesn't leave | owner: a rail but no rope -> lead rope drawn from bit to rail | FIXED |
| C2 | Redo the arch behind the church | `canyon_arch` generator | TODO |
| C3 | Redo the map, it is ugly | refit from mockup docs/ui_figma/13_map | TODO |
| C4 | Morning air particles are static textures, looks odd | rework the morning dust/haze particles (motion, fade, billboard) | TODO |
| C5 | Talking: no GUI in front of me, I want the real person | dialogue in the world: camera turns to the speaker, lines as subtitles/bubble, choices small at the bottom | TODO |
| C6 | Redo the stove model and the rolling tumbleweed | generators | TODO |

## Lot D: new content (needs the owner's go)

| # | Owner note | Status |
|---|---|---|
| D1 | A gunsmith (ABSOLUTELY) | sheet assets/concepts/ville/armurerie.png; lots of guns, needs room | DONE |
| D2 | A modelled lasso with physics, usable | TODO after B9 (shared physics work) |
| D3 | Snakes of several colours | TODO (animal, desert edges, harmless or bites?) |
| D4 | Liquor stock and a cellar next to the game room | sheet assets/concepts/ville/cave.png: trapdoor + stair under the saloon, cellar + secret game room | DONE |
| D5 | A mine | sheet assets/concepts/ville/mine.png ("La mine de Dusty Spur": headframe, shed, rails, carts, gallery) | DONE |
