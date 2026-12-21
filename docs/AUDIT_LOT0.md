# Lot 0 - Audit: current game vs docs/GAME_SCRIPT.md (2026-12-11)

docs/GAME_SCRIPT.md is the official creative direction (owner decision 2026-12-11). It replaces GAME_DESIGN.md where they conflict.

## Reusable as is
| GDD need | Existing system |
|---|---|
| Days, PREP/OPEN (open 16:00), reputation, levels, ranks (Notable 14, Legend 27) | `Game`, `Progression.RANKS` |
| Daily event roll, deterministic per day, no repeat | `Game.roll_event` (seed `event<day>`) |
| Troublemaker + calm/escort/sheriff/duel | `Customer.resolve_incident`, `Duel` |
| Cutscenes (camera, captions, bars, skip) | `Cutscene` (`say`, `shout`, `shot`, `fade`) |
| Named cast: Amos, Ezra, Silas, Hattie, Wendell, Cornelius, Jasper, Tobias, Ambrose, Rosalie, Gus, Nora | `Residents.LIST` |
| Mysterious stranger | archetype `stranger`, customer type `mysterious` |
| Lasso, dog, cat, cow | `Animal.lasso` (cow/donkey only), `Animal` kinds |
| Piano | upgrade `piano`, piano music |
| Train and timetable, bank, post, sheriff, store, hotel | `Train`, `Services` |
| Free staff (Quackenbush as dishwasher) | `Staff`, `Game.hire` |
| Darts and memory mini-games (spitting contest, piano duel) | `minigames.gd` |
| Dirty mugs to wash (hygiene inspection) | existing mug loop |
| Sky palettes (green tornado sky) | `DayNight` keys + `warm_sky.gdshader` |
| Decor placement (Fair decorations) | `BuildMode` + `Furniture` |

## Incomplete or in conflict
1. **Loan**: today you borrow/repay freely (`LOAN_STEP` 100, `LOAN_MAX` 300, interest). The GDD wants 3 forced payments (80/200/350 $ on days 10/20/30) and SEIZED labels when you miss one. Free borrowing must be kept or removed (owner decision).
2. **Event roll**: a flat 60 % chance, no acts and no weights. It needs per-act weights (GDD 5.3), mandatory days (5.2) and a catch-up rule.
3. **Weekdays**: nothing exists. Monday = day 7, then every 7 days.
4. **Lasso**: works on any cow or donkey. It needs a named Bessie placed in absurd spots (porch, platform, roof), and later lasso on NPCs (raiders).
5. **Save** v2 has no story state: it needs v3 (act, quests, signatures, evidence, flags) with v2 migration.
6. **Drinks**: some catalog ids/categories are real drinks (beer, whiskey, spirits licence), while GDD rule 5 says every drink is fictional. Check the displayed names.
7. Cellar clues, which GDD section 2 lists as existing: not found in the code. To build.

## Missing
Story/quest data and journal UI, signatures, evidence, endings (3 + secret), new characters (Vandermolen, Mortimer and gang, Quackenbush, the Gentleman, Aiyana and delegation, Governor, inspector), raiders NPC, tornado (flying props, aftermath props), robberies, ambushes, sabotages, elections, Fair day, switch-track sequence, running-gag props (WANTED poster, Silas's barrel, Bessie spots).

## Dependencies
Story core (acts + calendar + save v3) -> everything. Weighted roll -> all random events. NPC "visitor" spawn (scripted character walking to a spot, serveable) -> raiders, inspector, Gentleman, delegation, Vandermolen, bear. New D-style characters -> acts II to V.

## Risks
- Branch `characters-ugly-proto` is 16 commits ahead of master; worktrees `asset-integration/v4` and `asset-forge/overhaul` are unmerged and prunable. Merge before the big work, or conflicts will grow in `game.gd`/`saloon_world.gd`.
- `game.gd` (1067 lines) and `saloon_world.gd` (1053 lines) would grow further: put story logic in a new `scripts/data/story.gd` and a `StoryDirector` node, not in them.
- Every new named character is a generator + review cycle: reuse archetypes with new seeds/props first.
- Payment amounts vs real income: playtest needed.
- Fun cannot be tested headless: each slice needs an owner playtest.

## Recommended order
Slice 1 (Act I playable, see below) -> weighted roll + 3 cheap comic events -> raiders (+ visitor NPC) -> Tonic quest -> tornado -> robberies -> delegation + Vandermolen -> Fair + endings. This is the GDD section 7 order, with the story core cut down to Act I so the owner can play it early.

## Slice 1 - "Act I playable" (days 1-5, existing assets only)
1. `story.gd`: acts I-V with day/level thresholds, mandatory calendar, signatures/evidence/flags; save v3 + migration; tests.
2. `StoryDirector`: runs the mandatory event of the day before `roll_event`.
3. Day 1: sheriff visit at closing ("the record is four days").
4. Day 2: guaranteed troublemaker.
5. Day 3: Bessie quest (named cow, absurd spot, lasso, signature 1 of the Reverend).
6. Day 5: hygiene inspection (60 s, all mugs clean, else he faints).
7. Running gag: Cornelius measures every fainted character (duel lost, inspector).
8. End of Act I: Ezra's loan -> 3 payments; the first one, on day 10, is shown in the ledger.
9. Minimal quest journal (one HUD panel: act, current goal, signatures 0/5).
