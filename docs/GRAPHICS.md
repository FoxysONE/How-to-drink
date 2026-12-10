# Graphics profiles (V0.6)
| Profile | MSAA | 3D scale | Sun shadow | Light shadows | SSAO | Bloom |
|---|---|---|---|---|---|---|
| Low | off | 0.75 | off | off | off | off |
| Medium | 2x | 1.0 | on | off | off | off |
| High | 4x | 1.0 | on | 2 lanterns | on | off |
| Ultra | 4x | 1.0 | on | 2 lanterns | on | subtle (intensity 0.5, bloom 0.05) |

Why: shadows give the low-poly volumes their read and are the dominant cost (see PERFORMANCE.md), so they are the line between Low and Medium. SSAO grounds furniture in interiors (High). Bloom was previously on for Medium; it is now Ultra only because the lanterns and windows read fine without it and bloom flattens the palette. Depth fog stays on in every profile (cheap, gives the distance ramp).
Not done: volumetric fog, SDFGI (cost not justified for the art style), reflection probes. Not measured on any GPU except the RTX 4060 Ti.
