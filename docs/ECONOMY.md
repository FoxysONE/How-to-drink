# Economy balance notes
Simulator: `tests/econ_sim.tscn` (run headless: `tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/econ_sim.tscn`). It replays 30 virtual days (20 before slice 2) for a poor player, a beginner (house taps only), an average player (mixes the 2 best drinks, buys licenses and glasses) and an expert (4 best drinks). It reuses `Catalog`, so it follows the data. Assumptions it makes (reputation gain per customer, player throughput of 7 s per customer, customer mix) are guesses: **only human playtests can confirm the real curve.**

## Findings (first run, before changes)
- House taps cost nothing, so a player who never mixes earned ~150 $/day for free and reached 4000 $ by day 20: no tension, nothing to spend on.
- Legendary drinks gave 35 $ profit per serving against 6 $ for a tap (x6), 3x the next tier: a single dominant strategy once the license is bought.
- Beer tier (profit 3-6 $) is barely better than the free taps: mixing was not worth the effort before spirits unlock.

## Changes made
- Taps now cost a keg refill per serving (cactus 2, sarsaparilla 1, golden dust 4; never blocks the player if broke).
- Legendary base buy price 12 -> 8 (sell 39 -> 29).

## After
Beginner 2928 $ at day 20 (was 3983); average 3575; expert 2632 (the expert reinvests more). Spirits license arrives around day 8-10, legendary around day 13-15.

## Still open
- Money has few sinks (4 upgrades, glasses, licenses): furniture/layout mode and progression unlocks must absorb 2000+ $.
- Real reputation growth per customer must be measured in play (the simulator assumes +0.012).
- Late-game revenue is flat after reputation 5: add scaling goals (levels, collections).

## Ezra's plan (slice 2, 2026-12-11)
The simulator now runs 30 days, replays Ezra's plan (grant on day 6, payment at the end of its due day if the cash is there) and has a fourth profile, **poor**: 14 s per customer (half the throughput), satisfaction 0.6, buys like the average player and never puts money aside. The other profiles stop buying upgrades 4 days before a due date.

Cash after each payment (sim, 150/450/900 $):

| Profile | Day 10 | Day 20 | Day 30 |
|---|---|---|---|
| poor | 225 | 560 | 1689 |
| beginner | 1294 | 2478 | 3430 |
| average | 412 | 3125 | 6330 |
| expert | 234 | 1807 | 4010 |

**Chosen: grant 150 $, payments 150 $ (day 10), 450 $ (day 20), 900 $ (day 30).** The GDD's 80/200/350 $ were 10-25 % of what even the poor profile holds, so they were no goal at all. With 200/500/900 $ the poor profile still paid, but with only 175 $ left on day 10 after spending everything on licenses; 150 $ keeps day 10 a gentle first test. The simulator is optimistic (no wages, no furniture, no lost customers, 7 s per customer), so real poor play will be tighter than the table: it should miss a payment unless it saves, which is the intent. A missed payment is recoverable (SEIZED tables until paid late). The 150 $ grant on day 6 lets a player buy the spirits license at the start of Act II.
Human playtest must confirm: real cash on day 10 and 20 for a first-time player.

## Balance reference and difficulty study (2026-12-13)

Sim rerun (econ_sim, 30 days): served per evening 18 (day 1) -> 29-32 (day 20+); cash on day 30 after Ezra's plan: beginner 3430 $, average 6330 $, expert 4010 $. With the P0 goals (`Game.serve_goal`, 60 % of capacity) a day-10 saloon (rep ~3, 3 tables) asks ~12 customers, a day-20 one (rep 5, 5 tables) ~19: the sim profiles meet them with margin, a slow human should still reach them.

Still the main imbalance: **money piles up after day 20** (few sinks). Free play now adds income (perks) but no sink: the next balance lot should add sinks (saloon upstairs rooms to furnish, building purchases, staff upgrades) before any difficulty mode.

Difficulty modes (study only, not implemented until a human playthrough gives the reference):

| Lever | Relax | Normal | Hardcore |
|---|---|---|---|
| `GOAL_SHARE` | 0.45 | 0.6 | 0.75 |
| Customer patience (`EVENTS`-style multiplier) | x1.4 | x1 | x0.75 |
| Ezra's payments | x0.6 | x1 | x1.4, no late payment |
| Raids / ambush chance | x0.5 | x1 | x1.5 |
| Help events (broke / low rep) | earlier, longer | as now | none |

Implementation when decided: one `Game.difficulty` saved with the game, a `Story.DIFFICULTY` table read by the five places above; no new system.

## Money sinks lot (2026-12-13): before / after

Audit before: 4 one-off upgrades (840 $ in all), licenses (550 $), glassware, furniture (comfort), staff wages, upkeep 10 + 5 per upgrade, a few services (barber, courier, buffs). Nothing big to buy after day ~12 for an average player.

Added (each with a visible or functional return): rooms to let (3 levels, nightly rent, guests visible upstairs), brass taps (faster mixing), icebox (satisfaction), booked evenings (EVENTS on demand), homestead fund (free play: next growth step at once, a new family and +5 % arrivals). Upkeep grows with every saloon upgrade (+5 $ a day each) and linen per let room.

econ_sim, same customers (`SIM_BASELINE=1` = old sinks):

| Profile | Day 20 before | Day 20 after | Day 30 before | Day 30 after | Ezra |
|---|---|---|---|---|---|
| poor (impulsive) | 560 | 280 | 1689 | 726 | after: misses the day-20 installment (spent on rooms); the shop now shows the due installment |
| beginner (taps only) | 2478 | 2478 | 3430 | 3430 | unchanged (buys nothing) |
| average | 3125 | 836 | 6330 | 4889 | paid |
| expert | 1807 | 415 | 4010 | 3061 | paid |

Reading: the new sinks absorb about 2 700 $ between days 10 and 20 for an average player, when money used to pile up. After day 20 the rooms pay back (about 70 $ a night with three rooms), so cash grows again (about 400 $ a day): the free-play homestead fund (4 250 $ over five families), booked evenings and furniture are the later sinks. Not modelled in the sim: furniture, staff, barber/courier, horse. Still to check by a human: whether 260-520 $ rooms feel worth it, and whether the poor profile's missed installment is a fair lesson or a trap.

## The garden in the simulator, 60 days (2026-12-16)

`SIM_DAYS=60` and `SIM_GARDEN=0` (off) are new in econ_sim. Until now the sim bought the garden and earned nothing from it.

| Profile | Day 30 without garden | Day 30 with, 20/32/44 % | Day 30 with, 18/26/34 % | Day 60 without | Day 60 with, 20/32/44 % | Day 60 with, 18/26/34 % |
|---|---|---|---|---|---|---|
| beginner (buys nothing) | 3430 | 3372 | 3372 | 9044 | 9012 | 9012 |
| average | 1464 | 5106 | 4791 | 12371 | 22817 | 20742 |
| expert | 1559 | 2261 | 2051 | 12198 | 18538 | 16173 |

Chosen: 18 / 26 / 34 % of customers ask for a joint. Lower (16/22/28 %) made garden levels 2 and 3 pointless (58 and 69 $ a day against 49 $ for level 1); now 57 / 74 / 92 $ with corn.
Beginner, average and expert pay Ezra every time. The impulsive "poor" profile now misses all three payments if it buys the garden early: it spends its cash before day 10. To watch in a human playthrough.
**Still open:** money piles up after the Fair whatever the garden does (9 000 $ for someone who buys nothing). The homestead fund (4 250 $, not in the sim) does not cover it. Needs a creative decision.
