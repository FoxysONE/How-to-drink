# TEST REPORT

## 2026-12-10 — v0.1.0
**Automated (`tools/run_tests.ps1`, headless Godot 4.7.2): 59 passed, 0 failed, run 3× consecutively (stable).**

| Suite | Covers |
|---|---|
| test_economy | earn, spend, overspend refusal, reputation clamps |
| test_upgrades | purchase, charge, max level, insufficient funds |
| test_save_load | round trip of money, day, reputation and upgrades |
| test_corrupt_save | corrupt JSON → .bak restore; future version rejected |
| test_localization | fr and en strings |
| test_day_cycle | prep → open → last call → report fields + goal bonus → next day |
| test_world_and_nav | world builds, player spawns, 3 tables, navmesh path street → seat |
| test_interaction | player raycast finds a keg, the prompt names the drink, the drink is picked up |
| test_customer_flow | customer walks in, sits, orders → served → pays → drinks → leaves → dirty table → mugs collected → despawn |
| test_incident | troublemaker goes rowdy → calm succeeds within 3 tries → peaceful stat → escort |
| test_ui_panels | ledger blocks input, pause pauses the tree |

**Exported build smoke test**: `builds/windows/HowToSaloon.exe --headless --quit-after 600` → exit 0, no errors.

**Visual check** (`tools/capture.ps1`, RTX 4060 Ti, 1600×900): 6 screenshots in docs/screenshots, reviewed.

**Not yet tested**: human playtest of fun and pacing, FPS measurement, multiplayer (not implemented), gamepad.
