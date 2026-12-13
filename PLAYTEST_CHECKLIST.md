# PLAYTEST CHECKLIST - HOW TO DRINK alpha

Nothing on this list has been played by a human yet (2026-12-13). Tick what you actually played; write what felt wrong, not only bugs.

## Before you start

- Build: `tools/export_playtest.ps1` makes `builds/playtest/HowToDrink_Playtest.exe` (debug export, one file, with this checklist and LISEZMOI_PLAYTEST.txt). Double-click to play.
- In that build or an editor run, **F10** opens the debug console (`help` lists commands). The release build (`tools/export.ps1`) has no console.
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
| Saloon upstairs | Stair, gallery, owner's room (bed skips the morning), balcony door, rooms 1-3; build mode near the stair |
| Horse | E on the horse at the saloon rail; walk (crouch) / trot / gallop (sprint); no riding through doors; E to get off; hitch at the stable, whistle from the other rail; dust, bob, residents shouting |
| Money sinks | Rooms to let (rent in the day report, guests visible upstairs), brass taps, icebox, booked evenings, homestead fund in free play |
| Town growth | Free play: a cabin, fence and settler every 10 days (or at once with the homestead fund) on the edge of town; nothing moves in the town itself |
| Serve streak | Serve several drinks quickly: the coin climbs, "x3" appears; does it feel good or noisy? |
| Performance | FPS in the street at noon and at night with the Fair (telemetry FPS samples) |

## Debug console commands

`money N`, `rep X`, `xp N`, `day N`, `act 1-5`, `event ID`, `evidence`, `signatures`, `vander_refused`, `fair` (Fair tonight), `finale` (runaway train now), `ending ID` (train, confrontation, ending screen with that ending), `freeplay ID` (skip to free play after an ending), `endtime` (last call now), `report` (write the telemetry report). Jumps do not replay skipped story mornings: use them to test one feature, not the story's continuity.

## Known limits

- Bank, barber, hotel and the growth cabins use placeholder or old models (waiting for the concept sheets).
- Map, journal, ending and confrontation screens still use the old layout (mockups in docs/ui_figma/13-16).
- Horse v1: no feeding or care, no jumping, the rider is not drawn (first person only).
- Debug console exists only in debug builds.
