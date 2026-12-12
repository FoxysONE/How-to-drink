# ALPHA 1.0 ROADMAP

Branch `story/act1`. Updated 2026-12-12. Status: [x] done and tested, [~] partial, [ ] to do, (H) needs a human playtest.

No "GDD final" file exists in the repo or around it. The reference used is `docs/GAME_SCRIPT.md` plus the owner's
stated rules (no hard deadline, flexible appointments, recoverable essentials, 7 endings, free play after the campaign).
**Owner validation needed:** the 7 endings below and the Fair as a postponable appointment.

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

### The 7 endings (precedence order, `Story.ending`)

1. **Sold!** - sold to Vandermolen, or bankrupt on the Fair evening (from GAME_SCRIPT).
2. **The Mysterious Stranger's Treasure** (secret) - Legend + the 4 legendary drinks sold at least once (from GAME_SCRIPT).
3. **Legend of the West** - 3 evidence, 5 signatures, Ezra paid off, rep >= 4, level >= 14, Fair goal met (from GAME_SCRIPT).
4. **The Broke Hero** - 3 evidence but not everything else: Vandermolen arrested anyway (new).
5. **Mayor Despite Yourself** - election won + 4 signatures, no full proof (new).
6. **The Tseheyo Pact** - allied with the Nation, no full proof (new).
7. **The Saloon Holds** - everything else (from GAME_SCRIPT).

## P1 - quality

| Lot | Status | Notes |
|---|---|---|
| Building art: bank, barber, hotel, offices, sheriff, station, stables, ranch, houses | [~] | done: saloon facade, chapel, general store, post office, undertaker, sheriff2, gazette, station |
| Saloon interior: stairs, gallery, upstairs rooms, owner's room, balcony, cellar, room-rental data | [ ] | owner decision pending on step 2 |
| Fair dressing: bunting, stalls, Governor NPC, the train in the trough | [ ] | P0.1 uses notes + FX only |
| Environment: sky, clouds, weather variety, vegetation | [~] | canyons done |
| HUD/GUI design system + mockups, then menus, journal, map, ending screen | [ ] | |
| Characters and living town (idles, reactions, onlookers at events) | [ ] | |
| Audio pass (footsteps by surface, horses, night ambience) | [ ] | generated sounds only (rights safe) |
| Performance measurement on the target machine | [ ] | street 3.1-5.6 ms on the dev PC |

## Alpha exit criteria

Campaign start to end and free play, reliable saves, pleasant town, coherent buildings, finished saloon, custom UI,
living town, stable FPS on target hardware, no known blocker, GDD gaps documented, **one full human playthrough** with
its major issues fixed. Test counts are not a quality measure.
