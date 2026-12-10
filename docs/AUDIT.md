# Independent audit — from commit 7df2c67 (2026-12-10)
Method: read the code, scenes, strings, tests and captures; nothing below relies on earlier status notes.

## P0 — missing or fake
1. **No progression system.** Only reputation (0-5) and 4 upgrades exist. No XP, levels, skills, achievements or collections. V9 pack unused.
2. **No saloon layout mode.** `DECOR_SLOTS` (6 fixed spots) is declared but nothing is placed or bought as furniture; the store's "Saloon upgrades" tab lists the same 4 upgrades as the ledger.
3. **No mini-games or activities** (V8 unused), no tutorial or onboarding: a new player sees only a 3-line goal list.
4. **Economy never validated.** Prices, recipes, margins and spawn rate (`16 / (1 + 0.2 * reputation)` s, seat-capped) were set by hand; no simulation exists. Premium drinks (sell 5-25 $) vs ingredients (1-4 $ per unit) may make one drink dominant.
5. **Customers can order a drink that another customer already claimed** (stock is only taken when the player grabs it).
6. **No gamepad support** (no joypad events or bindings anywhere).

## P1 — quality / feel
7. Player: held item only bobs; no grab/place/serve hand animation, no door or furniture feedback, footsteps use a hard-coded rectangle to detect "indoors".
8. Barber, undertaker, stable: counters give only a note or a shave; no real use.
9. Train wheels do not rotate; train has no hit of dust/steam beyond smoke.
10. No music besides `piano_loop`; `cork_pop`, `thud` unused; no conversation murmur.
11. Icons loaded through ~60 scattered `load()` calls (store rows load per refresh).
12. UI is functional but visually plain (default-looking rows, no GPT V12 art, no controller navigation).
13. Dialogues: 3 lines per resident + 14 shared chats; no memory of events, no relationships between residents, no reaction to progression.

## P2 — process
14. Tests are mostly structural; there is no full-day scenario, no economy simulation, no save-migration matrix beyond v1->v2.
15. `docs/PERFORMANCE.md` has not been refreshed since the open-town pass; no multi-density NPC measurements, no build size/load time.
16. 506 of 793 GPT files are "to_integrate" without a per-file decision; licences of GPT packs and Sketchfab refs are still unconfirmed by the owner.
17. Wheels, signs and several kit props are still simple primitive assemblies (see FORGE.md budgets); no before/after boards exist.

## Verified OK
209 tests pass; exe starts; town sim, doors/hours, day-night, catalogue, services, save v2 and corrupt-save fallback behave as tested.

## Plan (lots, one commit each)
L1 completion (icons, wheels, trade counters, stock reservation, day scenario, perf) -> L2 economy simulator + balance -> L3 progression (V9) -> L4 game feel -> L5 saloon layout mode -> L6 mini-games (V8) -> L7 residents depth -> L8 FX/audio (V7) -> L9 UI pass (V12) + tutorial -> L10 validation, build, report. Anything not reached is listed in HANDOFF.md.
