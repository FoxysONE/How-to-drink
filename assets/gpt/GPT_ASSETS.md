# GPT Image packs (provided by the owner, 2026-12-10)

These are 2D images only: sprites, icons, tileable textures and illustrations. There are no 3D meshes.
The zips stay the source of truth. `tools/refs/extract_gpt.py` copies the images the game uses into `assets/textures/` and `assets/ui/`.
Wood, sand and street textures are converted to grey detail maps that Godot tints with the palette.

| Pack | Contents | Use |
|---|---|---|
| Assets | HUD icons, menu and action buttons, inventory tiles, bars | **Used:** HUD icons (money, reputation, clock, open/closed). Buttons and bars are available for the UI restyle. |
| Assets_V2 | Drinks, cursors, panels, ingredients, inventory tiles | **Used:** Cactus Fizz and Sarsaparilla drink icons. Ingredients are kept for the cellar (phase 5). |
| V3_Complete | Badges, signs, labels, wanted posters, ornaments | Saloon signs and wanted posters (props retexture) |
| V4 | 2D concepts of buildings, furniture and outdoor props | Modelling reference (not usable as 3D) |
| V5 | Drinks, food, ingredients, materials, props | Cellar and future menu |
| V6 | Characters, portraits, expressions, turnaround, accessories | Character remodel and recruitment portraits (phase 4) |
| V7 | VFX sprites, emotes, status, particles | **Used:** anger emote. Status icons are kept for satisfaction feedback. |
| V8 | 52-card deck, dice, chips, mini-games, rewards | Secret-room mini-games (phase 5). **Chips and dice: score only, never money.** |
| V9 | Achievements, medals, ranks, rarities, skills, saloon levels | Steam achievements, progression (phases 7–8) |
| V10 | Textures: wood, walls, ground, roofs, fabrics, decor (+ tileable) | **Used:** wood ×4, sand and street as detail maps |
| V11 | Map markers, minimap, equipment, locations, world map | Future town map |
| V12 | 4 illustrations (saloon party and night, town sunset, victory banner) | **Used:** town sunset behind the day summary. The others are kept for Steam and the loading screen. |
| V13 | Glassware, whiskeys, cocktails, craft spirits, legendaries, beers | **Used:** Golden Dust icon. The rest are icons for future fictional drinks; avoid real brand names in their names. |

Several images show real alcohol types (whiskey, beer, rum). The game keeps **fictional** names and recipes, so treat them as fictional drinks.
