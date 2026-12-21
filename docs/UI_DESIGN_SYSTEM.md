# UI design system (V0.7)

Source of truth: `scripts/ui/ui_theme.gd` (tokens + components). Every screen is built from these
helpers; do not hard-code colours, sizes or fonts in panels.

## Direction (RAW WESTERN, since 2026-12-11)
Rough-cut planks, beige paper tags, slab type; hard shadows, no glow, no gradient, no rounded corners,
every board a little crooked on purpose (kit: docs/ui_figma/00_design_system.png). Panels, cards, buttons,
tabs, key caps, toasts and bars are 9-slice textures from `assets/ui/skin` (generator
`tools/ui/generate_ui_skin.py`). Wood carries cream text; paper carries ink text. Red plank = primary
action, the only one per screen. The V0.7 tokens below still name the colours used by code.
Focus (keyboard / pad): a hard gold rule under the plank (`_focus_box`), never a generic outline box.

## Tokens
| Group | Tokens |
|---|---|
| Surfaces | `INK` 1d1916 (shades, HUD), `SURFACE` 27211d (modals), `SURFACE_HI` 342c26 (raised), `SURFACE_LO` 1a1613 (inset), `LINE` cream 12 % (hairlines), `BRASS` b8924a (modal rim) |
| Text | `CREAM` f1e6cf, `MUTED` cream 66 %, `FAINT` cream 42 % |
| Accent and status | `GOLD` e6b84c (+ `GOLD_HI`, `GOLD_LO`), `SAGE` 94b583 success/open, `BRICK` d4694c danger, `SKY` 8fb6cc info, `AMBER` e8b38a warning/closed |
| Type faces | Rye (display, titles only), Bitter 600 (headings, money, numbers), Source Sans 3 400/600/700 (body, buttons, captions). All SIL OFL, see ASSET_LICENSES.md |
| Type scale (px at UI scale 1) | caption 13, small 15, body 18, lead 20, h3 22, h2 28, h1 38, display 52 |
| Spacing | 4, 8, 12, 16, 24, 32 (`SP_XS` .. `SP_XXL`) |
| Radii | 4 (chips, key caps), 8 (buttons, rows), 12 (panels) |
| Elevation | modals and toasts: shadow 18 px / 10 px, 45 % black, offset 6 px down |
| Motion | fast 0.12 s, base 0.18 s, slow 0.3 s, cubic ease-out. Modal: fade + scale 97 -> 100 %. Toast: fade in, 3.5 s, fade out. Hover: 2 % scale |

## Components
| Component | Helper | Notes |
|---|---|---|
| Buttons | `button(text, cb, variant)` | `primary` (gold, one per screen), `secondary` (default), `ghost` (chrome, cancel), `danger` |
| Destructive confirm | `confirm_button()` | Two-step: first press asks "Sure? Press again", reverts after 3 s. Used for Main menu / Quit in pause |
| Tabs | `tabs(ids, labels, current, cb)` | Underline style; the open tab is gold; keyboard focus is a soft plate (never gold) |
| Chips | `chip(text, colour)` | Status pills: open/closed, level, cash, counts, "no stakes" |
| Key caps | `keycap()`, `hint(key, action)` | Labels come from `Settings.key_label()` (keyboard layout aware, punctuation as glyphs) |
| Text | `title`, `heading`, `overline`, `label`, `muted`, `empty_state` | `overline` = small caps section label |
| Modal shell | `centered_panel`, `header(box, title, subtitle, on_close)`, `Services._footer` | Header left-aligned with optional X; footer = Esc hint + close button |
| Cards | theme variations `Row`, `Card`, `HudPanel`, `Toast`, `Chip`, `KeyCap` | `Row` = quiet list card in shops/inventory |
| Loading | `LoadingScreen.open / step / done` | Full-screen painting, tip, beer bar following the build |

## Screen rules
- HUD: status card top-left (money, stars, day/time, level chip, open/closed chip), goals card below it,
  guide card bottom-left, prompt = key cap + action under the crosshair, held item chip bottom-centre.
  The HUD fades out while a modal is open; goals and guide hide in build mode.
- Toasts live on their own CanvasLayer above modals (top-right, max 4), so feedback is never hidden.
- Refreshing the same shop screen keeps its scroll position and skips the entrance animation.
- Focus: the first content button gets keyboard/pad focus; tabs and ghost buttons are skipped unless
  nothing else exists.
- Empty lists show an `empty_state` line, never a blank box.
- Plain ASCII markers only (no special glyphs), every string through `tr()`.

## Not done / known limits
- No icon font: icons are the GPT V-pack PNGs (`assets/ui/icons`, `progress`, `furniture`...).
- Resolutions checked by capture at 1600x900 only (see TEST_REPORT.md); 1280x720 and ultrawide need a human pass.
- Mini-game boards (darts, memory, dominoes) keep their own drawing; only their shell was restyled.

## Screens still to refit (mockups 2026-12-13)
In-engine mockups with the real skin, fonts and strings (`tests/ui_mockups.tscn`, FR + `_en`):

| Screen | Mockup | Today | Refit |
|---|---|---|---|
| Town map | `docs/ui_figma/13_map.png` | 760 px modal, unnamed brown boxes, blue arrow, help sentence | Paper sheet drawn from `Town.LOTS`, paper name tags, red X "you are here", horse dot, growth lots dashed, legend + filters + "mark on the map" on a plank, key bar |
| Journal | `14_journal.png` | One column on a plank | Ledger: left page = act, objective card with progress, signature stamps; right page = tabs (objective, evidence, townsfolk, Ezra) and installments with paid / due stamps |
| Ending | `15_ending.png` | DONE (lot 8): `scripts/ui/ending_screen.gd` (EndingScreen), staged illustrations from `tests/capture_endings.gd` | Full screen letterbox: framed photo, title plank, epilogue on paper, run numbers as tags, the 8 endings as slots, "keep the saloon open" / main menu + what free play means |
| Final confrontation | `16_confrontation.png` | Modal with buttons | Kit dialog box over the scene: baron's portrait, numbered replies = open endings, locked ones greyed with what was missing (needs a `Story` lock-reason helper), crowd meter, HUD hidden, toasts held |

## Consistency review (2026-12-13)
- Fixed: the white focus rectangle around the default button (generic Godot look) -> gold rule.
- To fix with the refit: screen titles are Bitter gold on wood, the kit puts display type in cream on a title plank; "Escape" key caps should read "Esc"; modal widths vary (480-760 px) without a rule, use 3 sizes (S 480, M 760, L full); help sentences in gold body text should become a key bar.
- Toasts: several stacked during the Fair scenes in older captures; since P0 ordinary notes wait for the end of cutscenes, to verify in the confrontation by a human.
- Done (lot 8): the ending pictures are staged tableaux (CAPTURE_ONLY=endings, `tests/capture_endings.gd`); the commemorative plinth is stone with a brass plate.
