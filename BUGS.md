# BUGS / KNOWN ISSUES

| # | Severity | Issue | Status |
|---|---|---|---|
| 1 | Low | Customers don't avoid each other and can overlap while walking. | Open (TASKS #2) |
| 2 | Low | A stuck customer teleports to its target after about 4.5 s (by-design fallback, visible if it happens on screen). | Accepted for now |
| 3 | Low | Saving mid-day stores only persistent progress; loading restarts that day in PREP. | By design, documented |
| 4 | Info | The headless test run prints "ObjectDB instances leaked at exit" from static UI and material caches. Harmless. | Accepted |
| 5 | Low | Rebinding changes only the primary key; arrow keys stay as alternates. | Open |
| 6 | Info | Host/Join buttons are disabled until co-op (phase 6). | Planned |
| 7 | Info | No custom exe icon yet. | Backlog |
| 8 | Low | Building colliders are full bounding boxes, so porches cannot be walked on. | Accepted (shortcut) |
| 9 | Info | A "Parse JSON failed" error appeared once during the first import of the new GLBs and did not come back on reimport. | Watch |

Fixed in 0.1.0: the factory-startup cube leaked into table.glb (tables rendered as solid boxes); the tap labels overlapped; the nav test was flaky (async region sync).
