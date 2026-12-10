# Economy balance notes
Simulator: `tests/econ_sim.tscn` (run headless: `tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/econ_sim.tscn`). It replays 20 virtual days for a beginner (house taps only), an average player (mixes the 2 best drinks, buys licenses and glasses) and an expert (4 best drinks). It reuses `Catalog`, so it follows the data. Assumptions it makes (reputation gain per customer, player throughput of 7 s per customer, customer mix) are guesses: **only human playtests can confirm the real curve.**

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
