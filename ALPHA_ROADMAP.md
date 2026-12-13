# ALPHA 1.0 ROADMAP

Branch `story/act1`. Updated 2026-12-12. Status: [x] done and tested, [~] partial, [ ] to do, (H) needs a human playtest.

No "GDD final" file exists in the repo or around it. The reference used is `docs/GAME_SCRIPT.md` plus the owner's
stated rules (no hard deadline, flexible appointments, recoverable essentials, 7 endings, free play after the campaign).
Owner validated (2026-12-12): the postponable Fair and the endings, with an 8th (Business Baron) and no forced sale.

## Audit (2026-12-12, from code)

- Done: Acts I-IV, slices 1-7 (tornado, train/bank robberies, delegation, Vandermolen, sabotages, election), 5 signatures and 3 evidence, Ezra's 3 payments (late payable), town spacing, canyon scenery, saloon facade, chapel, general store, post office, undertaker.
- Was missing (slice 8): `fair_prep` / `fair_eve` / `fair` were calendar entries with no behaviour; no ending, no free play.
- Permanently losable before: Ambrose's signature (Bessie only days 3-5), Hattie's (tonic "accept"), the council's (election lost, no retry). Fixed in P0.1.
- Fixed day: the Fair on day 30. Now an appointment (P0.1).

## P0 - campaign playable start to end

| Lot | Status | Validation |
|---|---|---|
| P0.1 Slice 8: the Fair, endings, free play | [x] code + tests, (H) | `test_fair`; `CAPTURE_ONLY=fair` -> docs/look/fair/ |
| P0.2 Circulation check in real conditions (porches, NPC crowds, group events, rail) | [ ] | autoplay run + capture pass, owner walk |
| P0.3 Balancing: income/costs/levels over a 6-10 h campaign, Act V reachable | [ ] | simulation script + owner run |
| P0.4 Save/load at key moments (each act, Fair eve, after ending) | [~] sanitize tests | load tests per stage |
| P0.5 Owner playtest checklist | [ ] | `docs/PLAYTEST_CHECKLIST.md` |

### P0.1 design (implemented)

- Act V opens (day 28 or later) -> the Governor's Fair is announced for `max(30, today + 2)` (`story.fair_day`). Day -2 prep notice, day -1 eve (raiders + packed train), day 0 the Fair (`fair` event: packed saloon, better tips, goal 30 customers).
- Post office: "Telegraph the Governor" pushes the Fair 3 days, as often as wanted. Payment 3 stays on day 30 and stays payable late.
- Fair last call: Vandermolen's runaway train. A switch at the west end of the station platform, 45 s. Switched: train in the trough, reputation +0.3. Missed: the porch becomes a hat. Both continue (no game over).
- Ending screen, then free play (`story.ending` saved; no second Fair; objective "free play").
- Second chances: lost election -> council recount 5 days later (`election_retry`); Bessie waits on the bank porch until roped; tonic "accept" -> confess at the chapel ($60) brings Hattie's signature back. Evidence already had retries.

### The 8 endings (validated 2026-12-12; precedence order = default, the player picks among the open ones)

1. **Sold!** - only after the explicit sale to Vandermolen (being broke is never a sale: benefit collection + help days).
2. **The Mysterious Stranger's Treasure** (secret) - Legend + the 4 legendary drinks sold at least once (from GAME_SCRIPT).
3. **Legend of the West** - 3 evidence, 5 signatures, Ezra paid off, rep >= 4, level >= 14, Fair goal met (from GAME_SCRIPT).
4. **The Broke Hero** - 3 evidence but not everything else: Vandermolen arrested anyway (new).
5. **Mayor Despite Yourself** - election won + 4 signatures, no full proof (new).
6. **The Tseheyo Pact** - allied with the Nation, no full proof (new).
7. **The Business Baron** - Ezra paid off, $1500 on hand, not allied with the Nation: Vandermolen becomes a partner (owner request).
8. **The Saloon Holds** - always open (from GAME_SCRIPT).

## Slice 8 follow-up (owner brief 2026-12-12) - status

- [x] LOT 1 narrative adjustments (8 endings, player choice, no forced sale, benefit rebound, save round trip) - a50eb86
- [x] LOT 2 Fair staging (dressing, Governor, finale cutscene, switch time and goal measured) - 2425de0
- [x] LOT 3 endings identity (marks in town, pictures, recap, town talk, discovered count)
- [x] LOT 4 free play: ending perks + flavour, residents' requests, town growth, long-run achievements, no retries after the ending; NG+ studied, deferred (docs/FREE_PLAY.md)
- [x] LOT 5 circulation: all routes reachable and wide, Fair/marks baked as obstacles, captures docs/look/circulation/ (no rideable horse exists)
- [~] LOT 6 art: inventory and plan in docs/LOT6_ART_PLAN.md; blocked on the owner: concept sheets for bank/barber/hotel/houses (not in the repo) and the saloon upstairs option (A interior stair, recommended / B exterior)
- [x] LOT 7 playtest tools: local opt-in telemetry + report, F10 debug console (8 endings on demand), PLAYTEST_CHECKLIST.md, difficulty study (docs/ECONOMY.md)
- [x] P0 2026-12-13: daily goals follow the saloon capacity (reachable on day 200); ordinary notes dropped and important notes held during cutscenes and the ending screen.

## Alpha 1.0 finalisation (owner brief 2026-12-13) - status

- [x] 1 Saloon upstairs, option A (stair, gallery, trusses, chandelier, rooms, owner's room, balcony, layout fitting)
- [ ] 2 Bank, barber, hotel, houses: waiting for the concept sheets in assets/concepts/ville/
- [x] 3 Visible town growth (cabins, fences, outbuildings, settlers, business signs) on the 5 steps
- [x] 4 Rideable horse (v1: mount, 3 gaits, doorway blocks, rails at saloon and stable, saved)
- [x] 5 Money sinks with visible benefits, sim before/after (docs/ECONOMY.md)
- [x] 6 HUD/GUI mockups: map, journal, ending, confrontation (docs/ui_figma/13..16; refit itself still to do)
- [x] 7 Game feel and audio pass (serve streak, riding bob, dust, resident shouts, hoof and snort sounds)
- [x] 8 Final playtest prep: real-window driver 69/69 (F10, commands, report button, telemetry toggle, saves, 8 endings, free play); builds/playtest/HowToDrink_Playtest.exe via tools/export_playtest.ps1

## P1 - quality

| Lot | Status | Notes |
|---|---|---|
| Building art: bank, barber, hotel, offices, sheriff, station, stables, ranch, houses | [~] | done: saloon facade, chapel, general store, post office, undertaker, sheriff2, gazette, station |
| Saloon interior: stairs, gallery, upstairs rooms, owner's room, balcony, cellar, room-rental data | [x] | option A done 2026-12-13 (docs/look/upstairs/); cellar and rental management later |
| Fair dressing: bunting, stalls, Governor NPC, the train in the trough | [x] (H) | `Fair`, docs/look/fair/ |
| Environment: sky, clouds, weather variety, vegetation | [~] | canyons done |
| HUD/GUI design system + mockups, then menus, journal, map, ending screen | [ ] | |
| Characters and living town (idles, reactions, onlookers at events) | [ ] | |
| Audio pass (footsteps by surface, horses, night ambience) | [ ] | generated sounds only (rights safe) |
| Performance measurement on the target machine | [ ] | street 3.1-5.6 ms on the dev PC |

## Alpha exit criteria

Campaign start to end and free play, reliable saves, pleasant town, coherent buildings, finished saloon, custom UI,
living town, stable FPS on target hardware, no known blocker, GDD gaps documented, **one full human playthrough** with
its major issues fixed. Test counts are not a quality measure.
