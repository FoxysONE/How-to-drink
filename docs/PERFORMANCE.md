# Performance

## Protocol (reproducible)
`tools/capture.ps1`: same scene (new game, piano + lanterns + one extra table, 5 customers, same
viewpoints), 1600x900 window, vsync off, RTX 4060 Ti. After each screenshot the capture waits 0.6 s,
then averages the frame time over 60 rendered frames (`PERF name ms fps draws prims objs vram static`).
Draw calls and primitives come from the renderer monitors (`RENDER_TOTAL_*_IN_FRAME`; they include
the shadow passes). Real-hardware FPS on a modest PC still needs a human test.

## History (key viewpoints: draw calls / primitives / mean frame)
| Viewpoint | v0.2.0 (before open town) | v0.3.0 | v0.4.0 lot A |
|---|---|---|---|
| 01_interior (saloon) | 891 / 157k | 973 / 159k | 950 / 251k / 1.54 ms |
| 05_street | 661 / 195k | 1689 / 247k | 832 / 267k / 1.34 ms |
| 07_street_east | 968 / 262k | 1962 / 322k | 1128 / 379k / 1.51 ms |
| 08_north_row | 350 / 159k | 1053 / 180k | 472 / 167k / 1.19 ms |
| in_offices (sees the town) | - | 1134 / 179k | 861 / 275k / 1.23 ms |
| VRAM | 259 MB | 267 MB | 268 MB |

v0.2.0 and v0.3.0 frame rates were single-frame readings (not comparable); from lot A the mean frame time is measured.

## Lot A changes
- **Interior culling**: `SaloonWorld._cull_interiors()` (every 0.25 s) hides a building's furnished interior when the player is more than 16 m from it (`Building.set_interior_active`). Colliders stay, so NPCs still walk inside.
- **No sun shadows for interior props** (the roof already shadows the room): the shadow pass no longer draws them.
- Street draw calls: -51 % (1689 -> 832), -43 % east (1962 -> 1128).
- Primitives rose (+60 to +90k) because every box is now chamfered (Asset Forge). It costs no draw calls, and the frame time stays at 1.2 to 1.6 ms.

## Refresh 2026-12-10 (after progression/layout/mini-games)
RTX 4060 Ti, 1600x900, mean of 60 frames: saloon interior 3.0 ms (1309 draws), street 4.9 ms (2909 draws, 551k prims), east street 5.5 ms (worst outdoors), church 3.6-4.2 ms (3100 draws, worst interior), small interiors 1.6-2.5 ms. VRAM 276 MB, static 150-160 MB. Exe 128 MB. Load time and NPC-density sweeps not done.

## Next levers (measured candidates)
- The saloon is ~50 separate meshes (floor tiles, wall modules): lot B merges them per material.
- Characters: one skinned mesh per outfit part; lot C adds a visibility range for small parts (beards, badges) and LOD by distance.
- Shadows: the sun shadow max distance is 70 m; a 45 m split would halve shadow draws in street views (to test against visual quality).
