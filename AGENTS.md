# AGENTS.md — instructions for Codex (or any agent) resuming HOW TO DRINK

1. Read `CLAUDE.md` first: it holds the permanent rules (roles, stack, commands, conventions). They apply to you too.
2. Then read `HANDOFF.md` (current state, what is done, what remains, known traps).
3. Talk to the owner in French; code, identifiers, commit messages and file names in English.
4. Never hand-edit `assets/models/*.glb` or `assets/audio/*.wav`: edit the generators in `tools/` and rerun `tools/generate_assets.ps1`.
5. Run `tools/run_tests.ps1` before every commit (expect 0 failed), then update CHANGELOG / TASKS / TEST_REPORT / BUGS / HANDOFF and commit.
6. Never claim a test or capture ran if it did not. Never publish or pay anything.
