# Free play and endgame (LOT 4, 2026-12-13)

## Audit: what free play had before LOT 4

| System | State after the Fair | Verdict |
|---|---|---|
| Random events | EVENT_TABLE column V: ordinary 30 %, comic 20 %, help/festival 15 %, famous/big order 10 %, tornado, robberies, market, Monday raids 50 % | varied, but identical whatever the ending |
| Retries | train / bank / market / election retries could still fire after the ending (votes for a finished campaign) | **bug, fixed** |
| Unique events | Fair, Vandermolen's visit, delegation, election, calendar days: fixed day or flag-guarded | OK, now tested over 200 days x 8 endings |
| Goals | 3 daily goals; the customer goal grew without limit | fixed in P0 (capacity) |
| Achievements | 6, the last at 100 customers / $1500 earned (reached mid-campaign) | **too thin, extended** |
| Levels / skills | level 30, skills 5 | OK, long enough |
| Collection book | all drinks, licenses, legendary drinks | OK (long-term) |
| Upgrades, build mode, furniture | unlimited layout, upgrades capped | OK |
| Relationships | friendship 0..1 per resident, gifts, talks | no long-term goal -> achievement added |
| Ending consequences | marks in town, town talk (LOT 3) | static: nothing happened after |

## What LOT 4 added

- **The ending keeps living** (`Story.ENDING_PERKS`, `Game._free_play_morning`): every Monday the ending pays out in its own words (Express wage, gold from the mine, mayor's salary, partner dividend...), some add a little reputation.
- **The town the ending made** (`Story.ENDING_BIAS`): free-play event weights lean towards the ending (treasure -> gold rushes, legend -> famous guests, mayor -> festivals, nation -> markets, tycoon -> miners and big orders...).
- **Residents' requests** (`Game.special_order`, `Story.request_roll`): on ~60 % of free-play days a resident asks for N servings of a drink the saloon can sell (unlocked, glass owned). It is the 4th goal row with its bonus; customers ask for that drink more often (x3 in `Catalog.pick`), so stocking it is the challenge. Exceptional event orders use the same path.
- **Dusty Spur grows** (`Story.town_growth`): one step every 10 days after the Fair, 5 steps, each announced once; arrivals 5 % faster per step (`Game.arrival_mult`), the capacity-based goal follows.
- **Long-run achievements**: 500 / 1000 / 2500 customers, $10k / $40k earned, 50 peaceful incidents, 25 drinks, 60 / 150 days, level 30, 6 close friends.

Still open (needs art or design time): visible town growth (new houses, more residents), rare collectibles and secrets beyond the legendary drinks, building acquisition (no system yet), recurring ending-specific scenes (Vandermolen's trial, the mine).

## New Game+ (study, not implemented)

Base already in place: `user://profile.cfg` records every ending seen (`Game.record_ending_seen`, never written by tests or captures); the ending screen shows "endings discovered N/8".

Proposed light architecture:

1. `Game.reset_new_game(plus := false)`. With `plus`, keep from the profile only what does not break the story: endings seen, collection book (as "known recipes": price shown, no stock), achievements. Money, level, upgrades, story state reset.
2. One perk per ending seen, chosen at the start (max 2): e.g. treasure -> start with $150, legend -> +1 skill point, nation -> market from day 10, tycoon -> 10 % cheaper crates. Data table `Story.NG_PLUS_PERKS`, applied in one function.
3. Main menu: "New Game+" button once >= 1 ending is seen; the confrontation screen marks endings already seen.
4. Save: `ng_plus: [perk ids]` in the save dictionary (sanitized like `story`).

Cost estimate: half a day with tests. Deferred until after the first human playthrough: perks need the reference balance first.
