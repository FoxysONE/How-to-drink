# V0.8 — Gameplay & Immersion update: report

Date: 2026-12-10. Base: V0.7.5 (`09dbfdf`). 16 independent commits on master (`0e143e9` .. `5a3b72c`).
Tests: `tools/run_tests.ps1` **416 passed, 0 failed** (341 at the start of V0.8). Exe re-exported, `smoke_exe` exit 0, `autoplay_exe` 0 failures.
**Nothing in this report is validated by a human player.** Game feel, balance, fun and the mix need a human test (checklist at the end).

## Lots
| Lot | Status | What was done |
|---|---|---|
| A — stutters (P0) | done | BUGS #26 traced frame by frame (`tools/perf_trace.ps1`): spikes were customer spawns (`apply_look` read 93 surfaces back from the GPU). Cached part arrays + model pruned off-tree: 17.2 -> 7.0 ms per spawn (median of 30), worst frame 26.2 -> 5.7 ms, saloon 36 NPC 1 % low 41 -> 81.6 fps. A spawn still costs ~7 ms. docs/PERFORMANCE.md |
| B — Codex convergence (P0) | done | `asset-integration/v4` reviewed then merged (catalogue 54 -> 74, ceiling placement + chandelier, Forge scenery, clean quit). Save IDs kept. Coordination note: docs/forge-integration/COORDINATION.md |
| C — game feel (P0) | done, needs human tuning | Accel/decel, coyote time, jump buffer, strafe lean, landing dip (all scaled by the "motion" setting, 0 = off); smaller held item that slips away; customer reactions (heart / question emotes), "+$N" floating reward, throbbing order when impatient; placement pop; tap/sink feedback; closed shop doors explain their hours; level-up banner. Before/after board: docs/compare/v08/board_feel.jpg (clips docs/demo/feel_*.mp4, not committed) |
| D — day loop (P0) | done | Rush periods after the 18:00 and 21:30 trains (announced, faster arrivals) followed by a breather; the day summary explains up to 3 causes with a concrete tip (unhappy waits, wrong drinks, trouble, rush, comfort, event) |
| E — staff (P1) | done (3 of 5 roles) | Cleaner (lvl 1, $10/day), waiter (lvl 2, $18, 70 % tips), musician (lvl 3, $14, +15 % patience), hired from the ledger, saved, paid at day close (summary line "Wages"). They walk the real navmesh and use the real tap/tables/sink. Not done: stock manager, host |
| F — construction (P1) | checked | Undo/redo, ceiling placement (v4), every wall piece tested against windows and bare wall. No stairs in the saloon to test. Progressive expansion: not started (would touch navmesh and saves; needs a design decision) |
| G — living town (P1) | done | 8 relations (6 friendships, 2 rivalries) with hand-written exchanges; friends and rivals walk over to each other from 9 m; residents talk about the day's event; rooster crows at dawn |
| H — events (P1) | done | 6 daily events (festival, sandstorm, visiting musician, famous guest at 19:00, mine's exceptional order with its own goal and bonus, miners' payday): 60 % chance, none on day 1, never twice in a row, announced, shown on the goals card, saved |
| I — progression (P1) | partial | Level-up banner listing unlocks; staff gated by level; event goal bonus. No new achievements/collections |
| J — audio (P2) | minimal | Drop sound, rush bell, knock thud, splash. Not done: furniture-specific sounds, indoor/outdoor transition, subtitles, mix settings. Mix not validated |
| K — graphics profiles (P2) | done | Low keeps a cheap sun shadow (orthogonal, 30 m): the saloon is no longer lit through its roof. Cost +0.15 ms GPU, draws x2 on low. Board docs/compare/v08/board_lighting.jpg |
| L — fun validation | done (automated part) | Demo tour now ends with a festival day, staff at work and the explained summary: docs/demo/demo.mp4 (37 MB, 1:23, not committed, `tools/demo.ps1` + `tools/demo_mp4.ps1`) |

## Loop audit (what was found, what changed)
- **Constant rhythm** — customers arrived at a fixed interval all evening, with no peak and no breather. Now there are two announced rushes after the evening trains, then a calm 0.6 h to clean up.
- **Numbers without causes** — the summary listed figures without saying why. Now up to 3 lines name the causes and give a tip.
- **Every day looked the same.** Now an event on about 60 % of days changes arrivals, tips or patience, or adds a goal.
- **Repetitive chores** (serving and clearing every table yourself all evening). Now staff can take them over, with a trade-off: wages, and lower tips when the waiter serves.
- **Still open:**
  - The morning (PREP, 150 s) has few decisions.
  - Customers have no persistent favourites beyond the residents' preferences.
  - Equipment cannot run out or break.
  These need creative decisions, not code alone.

## Human checklist (about 20 min)
1. **Walk, run, jump** in the street and the saloon. Is movement too floaty or too stiff? Is the lean noticeable? Set "Motion" to 0 in the settings: do the effects really disappear?
2. **Serve a drink.**
   - Is the heart or the "?" readable?
   - Is the "+$" text too big or too small?
   - Does the held glass block the view?
3. **Open after 18:00.** Do you notice the rush, and its announcement? Is it stressful in a fun way or just frustrating?
4. **Day summary.** Are the cause lines useful? Is a tip wrong or obvious?
5. **Hire the cleaner and then the waiter** (ledger).
   - Do they get in the way?
   - Is the waiter too efficient or too slow?
   - Do the wages feel fair?
6. **Play days 2 to 5.**
   - Do the events feel too frequent?
   - Is the sandstorm frustrating?
   - Is the famous guest noticeable?
7. **Street.** Are the friends' and rivals' exchanges readable? Do they repeat?
8. **Low profile** on a modest PC: is the saloon better? What is the FPS?
9. **Listen:** are the drop, bell and knock sounds too loud?

## Limits and risks
- The waiter fetches drinks from the tap without using player stock rules beyond `Game.take_serving`. The tips share (0.7) and wages are guesses.
- Staff unstick by teleporting after about 4.5 s without progress (same shortcut as customers).
- The rushes and events change difficulty. Balance has not been played.
- A customer spawn still costs about 7 ms. A pool or warm cache would remove the rest.
- `2 resources still in use at exit` in the test run (BUGS #22/#27 family; exit code 0).
- Lot F expansion, lot E stock manager and host, and lot J transitions and subtitles were not done.
