# TECHNICAL ARCHITECTURE

## Environment (audited 2026-12-09)
Windows 11 · Ryzen 9 5900X · RTX 4060 Ti · 64 GB RAM · Python 3.14 · Git 2.49 · gh CLI · .NET present (unused).
Godot 4.7.2-stable portable (tools/godot) + Windows export templates · Blender 5.0.1 installed.

## Integration decisions
| Candidate | Licence / state | Decision |
|---|---|---|
| Godot CLI (headless import/test/export) | MIT | **Used**: the whole pipeline is scriptable |
| Blender CLI (`-b --python`) | GPL (tool only) | **Used** for reproducible assets |
| OREBRON/godot-mcp | **no licence**, 6★ | Rejected (no licence, CLI covers it) |
| ahujasid/blender-mcp | GPL-3.0, very active | Not needed: needs a GUI Blender session; scripted generation is reproducible |
| Donchitos/Claude-Code-Game-Studios | MIT, 49 agents | Not adopted: process overhead; we keep doc-driven memory instead |
| msveshnikov/claude-game-pipeline | MIT | Not adopted: relies on external concept-art generation |
| GodotSteam | MIT | Planned for phase 8 (needs a Steam App ID from the owner) |

## Layout
```
assets/models  generated GLB      assets/audio  generated WAV     assets/fonts  Rye (OFL)
scenes/        main_menu.tscn, game.tscn (thin: scripts build the content)
scripts/autoload  settings.gd (prefs + input map), game.gd (state, economy, day, save, sfx)
scripts/player    player.gd (FPS controller + raycast interaction + held item)
scripts/npc       customer.gd (FSM + NavigationAgent3D), character_visual.gd (procedural anim)
scripts/world     saloon_world.gd (level builder, spawns, seats, upgrades), saloon_table.gd, swing_door.gd, visuals.gd
scripts/interaction interactable.gd      scripts/data customer_types.gd
scripts/ui        ui_theme.gd, game_ui.gd (HUD + modals), settings_panel.gd, main_menu.gd, star_bar.gd
localization/     strings.csv (en, fr) → imported .translation
tests/            test_runner (headless suite), capture (screenshots)
tools/            blender/, audio/, *.ps1 automation, godot/ (ignored)
```

## Key patterns
- **Level as code**: `SaloonWorld` instantiates GLB modules and adds box colliders. Everything static is a child of one `NavigationRegion3D`, baked at runtime (`PARSED_GEOMETRY_STATIC_COLLIDERS`, cell 0.1 m, agent radius 0.4 m). It rebakes when tables are added.
- **Interaction**: the player's RayCast3D (mask 1|4|8, 2.6 m) walks up the tree to the first node with `interact()`. It shows `get_prompt()`, and an empty prompt means not interactable right now.
- **Customers**: an enum state machine. Movement follows `NavigationAgent3D.get_next_path_position()` with a direct-move fallback, a re-path every second, and a teleport-unstick after about 4.5 s without progress.
- **State**: the `Game` autoload owns money, reputation, day, upgrades and stats, and emits signals. The UI only listens.
- **Save**: JSON at `user://saves/slot1.json`, written to `.tmp`, then the old save is rotated to `.bak`, then the new one is renamed into place. Load tries the main file, then `.bak`. `version` field: anything newer than `SAVE_VERSION` is rejected. Settings live in `user://settings.cfg`.
- **Inputs**: built in code from *physical* keycodes (layout-independent). Rebinding stores physical codes.
- **Quality**: Low/Med/High toggle MSAA, render scale, sun shadows, SSAO, glow and two lantern shadows.

## Multiplayer (V1 built 2026-12-14: see HANDOFF.md "Co-op V1"; below the original plan)
Godot high-level multiplayer over ENet, with the host authoritative: `Game` mutations become host-side RPC handlers, and clients send intents (interact with node path X). A MultiplayerSpawner handles customers and players; a MultiplayerSynchronizer handles customer state, position and pose plus table dirt. Solo is a host with no peers. GodotSteam lobbies come later, replacing ENet transport via SteamMultiplayerPeer.
