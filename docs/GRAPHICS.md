# Graphics profiles (V0.6)
| Profile | MSAA | 3D scale | Sun shadow | Light shadows | SSAO | Bloom |
|---|---|---|---|---|---|---|
| Low | off | 0.75 | off | off | off | off |
| Medium | 2x | 1.0 | on | off | off | off |
| High | 4x | 1.0 | on | 2 lanterns | on | off |
| Ultra | 4x | 1.0 | on | 2 lanterns | on | subtle (intensity 0.5, bloom 0.05) |

2026-12-16: Ultra adds surface grain and relief (`Visuals.set_detail`), full ground detail (`GroundDetail`, High a third, Medium ruts only), 150 m sun shadows on an 8192 map, SSIL, 5 shadowed lanterns, a light sharpen and less grain.

Why: shadows give the low-poly volumes their read and are the dominant cost (see PERFORMANCE.md), so they are the line between Low and Medium. SSAO grounds furniture in interiors (High). Bloom was previously on for Medium; it is now Ultra only because the lanterns and windows read fine without it and bloom flattens the palette. Depth fog stays on in every profile (cheap, gives the distance ramp).
Not done: volumetric fog, SDFGI (cost not justified for the art style), reflection probes. Not measured on any GPU except the RTX 4060 Ti.

## Grading pass (V0.6)
Problem: sunset street was one orange-pink mass (before/after: docs/compare/lighting_board.png). Changes: cooler ambient fill in the day keyframes (warm sun / cool shadow), mauve ambient and darker horizon at 17.8-18.9 h, slightly denser fog at sunset for depth, noon sun 1.35 -> 1.08 so the street texture is not blown out, global saturation 0.97 / contrast 1.05. Judged by eye on captures only; a human should confirm (the after sunset is calmer and a little greyer).
