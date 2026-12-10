# UI design system (V0.7)

Source of truth: `scripts/ui/ui_theme.gd` (tokens + components). Every screen is built from these
helpers; do not hard-code colours, sizes or fonts in panels.

## Direction
Sober dark-ink base, cream text, **one** gold accent. Western flavour is kept to three controlled
touches: the Rye display face for screen titles only, Bitter slab serif for headings and numbers, and a
thin brass rim on modal panels. No wood-plank panels, no gradients on controls, no decorative glyphs.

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
| Loading | `loading_screen(parent)` | V12 "saloon night" illustration, rotating tip |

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
