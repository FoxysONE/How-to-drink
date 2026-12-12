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
