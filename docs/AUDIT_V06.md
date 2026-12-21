# Quality audit V0.6 (2026-12-10)
Basis: commits 8b1d759, 4dbc760, 94cbc64, the 60 captures in docs/screenshots, code size/structure, PERF lines. Visual judgements are mine, not a human playtest.

## P0 - hurts perceived quality now
| # | Area | Finding |
|---|---|---|
| 1 | Ergonomics | HUD text is clipped (goal line "pacifiquement" runs under the panel edge); notifications stack and overlap the next one; the guide line wraps inside the goals box. |
| 2 | Ergonomics | No gamepad at all; input is read directly from keys in many scripts. Menu navigation by keyboard/pad is absent. |
| 3 | Visual | Street palette is uniformly orange-pink at sunset (05_street): little value contrast, ground and walls merge. The brief asks to avoid excessive orange. |
| 4 | Game depth | Layout mode is 10 fixed slots, no preview, no free placement, no undo (superseded by Lot E). |
| 5 | Polish | Main menu shows v0.2.0 (project version never bumped); "Host/Join" buttons are disabled stubs shown to players. |
| 6 | Audio | One master volume only; no buses (music/sfx/ambience); 1 music loop (piano), no wind/dust ambience by place; doors/furniture silent. |
| 7 | Immersion | No particles anywhere (dust, steam, splashes); V7 pack unused. |

## P1
| # | Area | Finding |
|---|---|---|
| 8 | Visual consistency | UI is already coherent (dark panel, gold title, V-pack icons) but only partly via `UITheme`; several panels hard-code colours/sizes. Transitions: modals appear instantly. |
| 9 | Visual | Shadows of lamp posts/people are long hard blobs in street views (sun low); acceptable but heavy. Distant buildings lack a value ramp (no atmospheric fog tint). |
| 10 | Characters | Heads do not track, no conversation gestures, few idle variants. |
| 11 | Game feel | Doors swing but are silent; props have no placement animation. |
| 12 | Accessibility | Only a motion slider; no UI scale, no subtitles, no invert-Y, no sensitivity. |
| 13 | Performance | Graphics quality is 3 levels with MSAA/scale only; no ultra, no per-effect toggles; no NPC-density benchmark. Church interior is the worst case (3100 draws). |

## P2
| # | Area | Finding |
|---|---|---|
| 14 | Tech debt | `saloon_world.gd` 879 lines, `game.gd` 885 (economy, progression, layout, tutorial in one autoload). Works, tested, but a split is due. |
| 15 | Assets | 506 GPT files still undecided; inventory CSV stale; licences unconfirmed. |
| 16 | Models | Many props are chamfered boxes. Worst silhouettes (judgement from captures): barrels, crates, wagon, benches, porch steps. |
| 17 | Tests | 270 tests are structural/logic; none measures art or feel. |

## Plan (honest scope)
Done in this pass, one commit per lot: A audit; B UI polish + transitions; D graphics profiles (4) and grading; I input abstraction + gamepad + accessibility; G audio buses + ambience + particle library; J performance lab (NPC densities); H inventory regeneration; E free-placement build mode (if time allows); build + docs.
Not attempted unless noted in the final report: new 3D model families (needs Blender iteration + visual review), image-to-3D / Blender MCP (no demonstrated benefit, not installed), video capture.
