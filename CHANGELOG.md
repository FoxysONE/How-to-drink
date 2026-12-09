# CHANGELOG

## 0.1.0 — 2026-12-10 — Phases 0–2 (vertical slice)
### Added
- Infrastructure: Godot 4.7.2 portable, export templates, git, PowerShell automation (generate, import, test, capture, export).
- Procedural asset pipeline: 35 low-poly GLB models (furniture, walls, floor, facade, storefronts, props, desert, a modular character with 2 hats) and 12 synthesized sounds, including an original piano loop.
- FPS controller: walk, run, jump, crouch with a ceiling check, mouse look, head bob, footsteps, layout-independent keys.
- Generic raycast interaction with context prompts; carrying drinks and dirty mugs.
- Saloon interior, street, five storefronts, mesas, cacti and bounds; runtime-baked navmesh; springy swing doors.
- Customers: 8 archetypes, state machine, patience bars, orders, payment and tips, dirty tables, troublemaker incidents with 3 dialogue options.
- Day cycle with goals, last call, end-of-day report and autosave; 4 upgrades through the office ledger.
- UI: main menu (3D background), HUD, ledger, incident dialogue, summary, pause, settings (sensitivity, invert Y, volume, quality, fullscreen, language, key rebinding). FR and EN.
- Save system: versioned JSON, atomic write, .bak rotation, corruption fallback.
- 59 automated headless tests; screenshot capture; Windows release export.
