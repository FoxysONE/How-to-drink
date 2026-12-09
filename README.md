# HOW TO SALOON

First-person western saloon management sandbox for 1–4 players (Godot 4, Windows / Steam target).
You start with a run-down saloon: open the doors, serve fictional drinks, calm troublemakers,
keep tables clean, buy upgrades and grow your reputation.

![Interior](docs/screenshots/01_interior.png)

## Play
- Built game: `builds/windows/HowToSaloon.exe` (run `tools/export.ps1` to rebuild).
- From source: `tools/godot/Godot_v4.7.2-stable_win64.exe --path .`

### Controls (by key *position*: ZQSD on AZERTY, WASD on QWERTY; rebindable in Settings)
| Action | Key |
|---|---|
| Move | WASD / ZQSD / arrows |
| Run / Crouch / Jump | Shift / Ctrl or C / Space |
| Interact | E or left click |
| Drop held item | G |
| Pause | Esc |

### A day in the saloon
1. Flip the **sign by the door** to open.
2. Customers walk in and sit. Their bubble shows the drink they want, and the bar shows their patience.
3. Take that drink from the matching **keg on the counter** and bring it to them.
4. When they leave, **collect the dirty mugs** and wash them in the **tub** at the end of the bar.
5. A **troublemaker** shows up every day: talk to them. Peaceful solutions earn more reputation.
6. Use the **ledger** in the back office to buy upgrades.
7. At midnight comes last call, then the end-of-day report and an autosave.

## Setup (developers)
1. Godot 4.7.2 portable in `tools/godot/` (not versioned; download it from the official godotengine/godot GitHub release).
2. Windows export templates 4.7.2 in `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
3. Blender 5.0 at the default install path (asset regeneration only).

See CLAUDE.md for the command list, and HANDOFF.md for the current state.
