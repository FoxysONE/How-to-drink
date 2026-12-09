# GAME DESIGN — HOW TO SALOON

## Pillars
1. **Fun first**: short readable loops and funny situations, especially in co-op.
2. **Readable at a glance**: every need is visible in the world (bubbles, patience bars, dirty mugs).
3. **Peaceful mischief**: incidents are humorous and non-graphic, and calm solutions pay off best.
4. **Small but complete**: a compact world, polished rather than wide.

## Core loop (implemented, vertical slice)
PREP → open sign → OPEN (240 s = 16:00–24:00) → LAST CALL → last customer leaves → SUMMARY → next day (autosave).

| System | Rules (current values, tune in code) |
|---|---|
| Spawning | every `16 / (1 + 0.2·rep)` s ±30 %; ×0.8 with the Golden sign; max = seats + 2 |
| Patience | 55 s × type multiplier (×1.25 with piano); 1.6× faster drain while someone is rowdy |
| Service | right drink → price + tip; tip = price·0.5·satisfaction·type tip·rand(0.6–1.2) |
| Satisfaction | 0.35 + 0.65·(patience left) (+0.1 with lanterns) |
| Reputation | 0–5 stars; +0.06·(sat−0.45) per serve, −0.1 per unhappy exit, +0.15 peaceful calm, +0.02 per washed mugs |
| Dirty tables | happy customers leave mugs; a dirty table seats no one until cleaned |
| Incident | 1 troublemaker per day (40–120 s after opening). Options: calm (70 %, always succeeds by the 3rd try), escort, sheriff ($15). Ignored for 35 s: −$10, −0.3 rep |
| Day goals | serve 3+2·day, earn 30+20·day, calm 1 troublemaker peacefully: +$25 each |
| Upkeep | $10 + $5 per upgrade level, every night |

### Drinks (fictional, no real process)
Cactus Fizz ($6), Sarsaparilla ($5), Golden Dust ($9, VIP favourite).

### Customer archetypes
Traveler, Cowboy, Merchant, Regular (rep ≥ 1.5), VIP (rep ≥ 2.5), Impatient, Troublemaker, Mysterious stranger (rep ≥ 2; drops hints about the cellar).

### Upgrades
Extra table ×2 ($120 / $220), Brass lanterns ($90), Old piano ($250, live music), Golden sign ($160).

## Planned (see ROADMAP.md)
- **Staff** (phase 4): waiter, barman, bouncer, cleaner, musician, stock keeper. Each has a name, a look, a wage, a skill, an efficiency and an experience level, and gradually automates one task.
- **Entrance control** (phase 4): a ledger of fictional IDs and wanted posters, with the option to refuse entry.
- **Cellar** (phase 5): barrels of fictional drinks with abstract in-game maturation, quality, rarity and a collection book.
- **Secret room** (phase 5): memory games, cards without stakes, reflex duels, horseshoes, arm wrestling and target practice. Rewards are scores, trophies and cosmetics only. **No real money, no betting, no token purchases.**
- **Co-op 1–4** (phase 6): host-authoritative, shared economy, host saves the world.

## Out of scope
Open world, real alcohol recipes, gambling of any kind, lethal violence.
