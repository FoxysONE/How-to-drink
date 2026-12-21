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

## Performance lab (tools/perf_lab.ps1, raw data docs/perf_lab_raw.txt)
Method: 240 frames per cell after warm-up, 1600x900, vsync off, sunset (17.5 h), saloon open, same two viewpoints (street / saloon). "NPC" = visible characters (residents + visitors + customers); the town holds ~26 at minimum, so the 10 and 20 targets both measure 26-27. Machine: RTX 4060 Ti only; do not extrapolate. Scene load 0.93 s (headless-free window, SSD).

| NPC | profile | street avg ms (fps) | street 1 % low | saloon avg ms | street draws | street tris | VRAM |
|---|---|---|---|---|---|---|---|
| 26 | low | 1.81 (552) | 191 | 1.18 | 564 | 112 k | 206 MB |
| 26 | medium | 3.76 (266) | 133 | 1.58 | 2775 | 541 k | 267 MB |
| 26 | high | 3.96 (252) | 115 | 1.93 | 2811 | 546 k | 388 MB |
| 26 | ultra | 3.48 (287) | 158 | 1.80 | 2855 | 553 k | 411 MB |
| 35 | low | 2.36 (424) | 146 | 1.88 | 747 | 134 k | 251 MB |
| 35 | medium | 4.69 (213) | 111 | 1.96 | 3214 | 599 k | 313 MB |
| 35 | high | 4.04 (248) | 143 | 2.44 | 3200 | 597 k | 393 MB |
| 35 | ultra | 4.17 (240) | 146 | 3.07 | 3220 | 601 k | 414 MB |
| 50 | low | 3.27 (306) | 114 | 1.93 | 910 | 156 k | 254 MB |
| 50 | medium | 5.79 (173) | 91 | 1.94 | 3911 | 689 k | 315 MB |
| 50 | high | 5.43 (184) | 92 | 2.68 | 3897 | 687 k | 396 MB |
| 50 | ultra | 6.41 (156) | 87 | 2.62 | 3905 | 687 k | 417 MB |

Findings:
- NPCs are the main CPU lever: 26 -> 50 characters adds ~1100 draw calls (~45 per character, they are multi-mesh) and ~2 ms on the street at medium. A merged/LOD'd character mesh is the best next optimisation.
- "Low" is cheap because the sun shadow pass is off (shadows are ~80 % of the street draw calls). Medium->ultra adds ~100 MB VRAM (shadow maps, MSAA 4x, SSAO) but little frame time on this GPU; weaker GPUs will show it in `gpu ms`, which is the column to watch.
- Physics step is 2-8 ms with spikes to 17 ms while NPCs spawn (visitor arrival). Nav server cost is ~0.
- RAM 145-156 MB static. All cells stay above 85 fps 1 % low on this machine; a human test on a weaker PC is still needed.

## Next levers (measured candidates)
- The saloon is ~50 separate meshes (floor tiles, wall modules): lot B merges them per material.
- Characters: one skinned mesh per outfit part; lot C adds a visibility range for small parts (beards, badges) and LOD by distance.
- Shadows: the sun shadow max distance is 70 m; a 45 m split would halve shadow draws in street views (to test against visual quality).

## V0.7 lot D: one surface per character (2026-12-10)
Cause found: `CharacterVisual._merge()` already joined the parts, but kept one surface per material
(skin, shirt, sleeve, pants, boots, hat, hair, eyes...), ~15 surfaces x (colour pass + shadow cascades)
= ~49 draws per character measured (30 -> 50 NPC added 989 draws). The hypothesis "linear" holds.
Fix: plain matte colours are baked into vertex colours and share `assets/materials/character_body.tres`;
only emissive/transparent materials keep their own surface. Same look (docs/compare/v07_cast_merge.jpg),
variety and animations untouched. Test: `test_characters` checks <= 2 surfaces and >= 5 colour tones.

Same protocol as the lab (medium profile, sunset, 240 frames, RTX 4060 Ti, 1600x900):

| NPC visible | street draws before -> after | street avg ms | street 1 % low fps | render cpu ms | saloon draws |
|---|---|---|---|---|---|
| 30-34 | 2968 -> 1966 | 4.99 -> 3.96 | 99.6 -> 86.2 | 1.90 -> 1.18 | 604 -> 604 |
| 36 | 3275 -> 1990 | 6.21 -> 3.28 | 37.7 -> 77.7 | 2.31 -> 1.21 | 784 -> 656 |
| 50 | 3957 -> 2068 | 7.16 -> 3.49 | 75.1 -> 141.1 | 2.92 -> 1.28 | 935 -> 674 |

Per character: ~49 -> ~6 draws. 1 % lows are noisy (visitor spawns, physics spikes); the 34-NPC "before"
run had fewer characters than the "after" run (30 vs 34). Measured on one machine only.

### After lot B (rebuilt townsfolk + animals), same protocol, medium profile
| NPC visible | street draws | street avg ms | street 1 % low fps | render cpu ms | saloon draws | street tris |
|---|---|---|---|---|---|---|
| 34 | 2070 | 5.12 | 72.7 | 1.38 | 614 | 611 k |
| 35 | 2049 | 4.07 | 80.7 | 1.38 | 635 | 636 k |
| 50 | 2156 | 3.83 | 111.1 | 1.34 | 686 | 695 k |

The new heads/torsos add ~750 triangles to the full townsfolk file (5188 tris, a character shows
~1/3 of the parts) and the lofted animals ~+200 each: +4-8 % draws vs the lot D run, frame time in
the noise band of this lab (first cell includes warm-up). Low / high / ultra were not re-run in V0.7;
no measurement on weaker hardware (human test needed).

### V0.7.5 after the Asset Forge V2 integration (2026-12-10), same protocol, medium profile, two runs
Added since the lot B table: rooster/donkey/rabbit (V2 GLBs, vertex colours, ~7 surfaces each), 39 catalogue
pieces (not placed by default), contextual conversations.

| NPC visible | street draws | street avg ms (run 1 / run 2) | street 1 % low fps | saloon avg ms | saloon 1 % low fps | saloon draws | street tris |
|---|---|---|---|---|---|---|---|
| 34 | 2123 | 4.61 / 4.69 | 83.4 / 82.6 | 2.34 / 2.41 | 111 / 112 | 614 | 613 k |
| 36 | 2137 | 3.66 / 4.03 | 54.2 / 76.0 | 2.38 / 2.45 | 41 / 43 | 667 | 633 k |
| 50 | 2214 | 4.10 / 3.97 | 114.5 / 134.7 | 2.65 / 2.67 | 123 / 124 | 685 | 720 k |

vs the lot B table at 50 NPC: +58 street draws (+2.7 %, the three new animals), avg 3.83 -> 3.97-4.10 ms
(+4-7 %, inside the run-to-run band of this lab), VRAM 279 MB (unchanged range). V0.7 gains are kept.
Open: the saloon view at 36 NPC shows a reproducible 1 % low of ~42 fps with the physics monitor 3x higher
than the other cells (not measured before V0.7.5, so not proven to be a regression); cause not investigated
yet (candidate: customers spawning/sitting during that window). Low / high / ultra not re-run; one machine only.

### V0.8 lot A — BUGS #26 (saloon stutter at 36 NPC), 2026-12-10
Method: `tools/perf_trace.ps1 36 saloon 1200` (per-frame trace, CSV in asset_review/) and `tests/spawn_bench.tscn`
(timed steps of a customer spawn). Godot's TIME_* monitors only refresh once per second, so they cannot
attribute single frames; frame time, render CPU/GPU, physics steps and object-count deltas are recorded per frame.
- Finding: the >16.7 ms frames were exactly the frames that created ~22 objects = one customer spawning.
  Inside the spawn, `CharacterVisual.apply_look` cost a median 17.2 ms: `surface_get_arrays` read 93 part surfaces
  back from the RenderingServer (~20 ms in isolation), and the full model (~90 parts) entered the scene tree
  before the unused parts were removed.
- Fix: part arrays cached per model+part (plain arrays, no engine resource), pruning/merging done out of the tree,
  native colour fill. `apply_look` median 17.2 -> 7.0 ms (p90 20.0 -> 8.3), measured with and without the change.
- Trace 36 NPC saloon, 1200 frames: before p50 1.55 / p95 4.41 / p99 6.20 / max 26.2 ms (2 frames > 16.7 ms);
  after p50 1.52-1.62 / p95 4.5-4.8 / p99 5.8 / max 6.7-17.0 ms (0-1 frame; the 17 ms one spawned two customers at once).
- Lab (medium): saloon 36 NPC 1 % low 41-43 -> 81.6 fps; street 50 NPC 4.10 ms / 2207 draws (unchanged).
  A spawn still costs ~7 ms (merge loops + mesh upload), so a 240-frame cell that contains a spawn shows a lower 1 % low.
- Not measured: audio and UI per frame (no hitch correlated with them in the trace), memory allocation counts
  (the static memory monitor stayed flat).

## V0.8 lot K — low profile keeps a cheap sun shadow
Low had no shadow at all: the sun lit the saloon through its roof, so the room looked flat.
Low now keeps the sun shadow as one orthogonal map limited to 30 m (medium+ unchanged: 4 splits, 70 m).
perf_lab, PERF_Q=0, same machine, before -> after:
| view | avg ms | GPU ms | draws |
|---|---|---|---|
| street, 10 NPC | 2.72 -> 3.39 | 0.63 -> 0.81 | 488 -> 1049 |
| saloon, 35 NPC | 1.89 -> 1.79 | 0.66 -> 0.80 | 288 -> 496 |
| saloon, 50 NPC | 2.29 -> 2.11 | 0.67 -> 0.81 | 296 -> 516 |
Cost: about +0.15 ms GPU and double draw calls (shadow pass). Board: docs/compare/v08/board_lighting.jpg.
Not measured on weak hardware: the low-profile gain/cost must be checked on a real low-end PC.
