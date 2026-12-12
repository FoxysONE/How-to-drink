# PLAYTEST CHECKLIST - HOW TO DRINK alpha

Nothing on this list has been played by a human yet (2026-12-13). Tick what you actually played; write what felt wrong, not only bugs.

## Before you start

- Debug build (editor run or `tools/export.ps1` debug preset): **F10** opens the debug console (`help` lists commands).
- Settings > Game > **Playtest statistics** ON (or start with `-- --telemetry`). Stays on this computer.
- At the end: Settings > Game > **Export playtest report**, or `report` in the console. Files in `%APPDATA%\Godot\app_userdata\How To Drink\telemetry\` (session JSON + report .md). Send the .md with your notes.

## Quick path (45-60 min)

1. New game: intro cinematic, tutorial to the first served customer, first day summary.
2. Play days 1-3 for real: serve, clean, mix, buy stock, open/close, day summary goals.
3. `act 3` then play one day: tornado or robbery event, cutscene, notes after the cutscene (no toast during it).
4. `act 5`, `fair`: play the Fair evening, last call, run to the switch, confrontation, ending screen, free play note.
5. One free-play day: Monday perk note (`day N` to a Monday: day 7, 14, 21...), a resident's request (4th goal row), stock the drink, serve it.
6. Save, quit to menu, load: same day, money, ending, goals.

## Full campaign (6-10 h target)

Play from a new game without console commands. Note the real time at: end of Act I, first Ezra payment (day 10), Act III, Vandermolen's visit, the election, the Fair, the ending. Telemetry records the act times too.

Watch for: days that feel identical, waiting with nothing to do (telemetry "idle"), goals that feel unfair, money piling up with nothing to buy, events that repeat too often.

## Features to check

| Area | Check |
|---|---|
| Daily goals | Customer goal reachable on a normal evening at every stage (day 1 = 5, late game capped by capacity) |
| Notes | No routine toast during cutscenes; story notes appear after the cutscene and after the ending screen |
| Economy | Prices, crate costs, licenses (spirits ~day 8-10, legendary ~13-15), Ezra's payments (150/450/900 $) |
| Events | Raids on Mondays, tornado day 14, train robbery 16, delegation 18, bank 23, election 25, Fair after day 28 |
| Endings | All 8 reachable: `ending sold`, `treasure`, `legend`, `unmasked`, `mayor`, `nation`, `tycoon`, `holds` |
| Free play | Weekly perk per ending, requests, town growth notes every 10 days, new achievements, no campaign event coming back |
| Town | Walk saloon -> ranch, stable, station, church; the Fair stalls do not trap NPCs |
| Build mode | Move tables, buy furniture, every seat still reachable |
| Saves | Save/load mid-day, after the ending, in free play |
| Settings | Rebind keys, gamepad, volume, language FR/EN, UI scale, telemetry toggle |
| Performance | FPS in the street at noon and at night with the Fair (telemetry FPS samples) |

## Debug console commands

`money N`, `rep X`, `xp N`, `day N`, `act 1-5`, `event ID`, `evidence`, `signatures`, `vander_refused`, `fair` (Fair tonight), `finale` (runaway train now), `ending ID` (train, confrontation, ending screen with that ending), `freeplay ID` (skip to free play after an ending), `endtime` (last call now), `report` (write the telemetry report). Jumps do not replay skipped story mornings: use them to test one feature, not the story's continuity.

## Known limits

- No rideable horse. Saloon upstairs not built yet (owner choice pending). Bank, barber, hotel use the old models.
- Debug console exists only in debug builds.
