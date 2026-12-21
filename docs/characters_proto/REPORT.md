# Character overhaul, phase 1: ugly low-poly cowboy prototypes

Branch `characters-ugly-proto`. The game is unchanged: townsfolk still load `townsfolk.glb`.
The prototypes are separate files and are only used by the benches. Reverting means deleting the branch.

## Update: prototype D (after the owner's "AI slop / too rigid" feedback)
Why A/B/C read as rigid and generated, next to the sheet:
1. Stick limbs: thin tubes with a constant radius; the sheet has chunky blocky arms and legs, big fists, heavy boots.
2. Mannequin pose: perfectly straight and symmetric, arms glued to the body. The sheet uses contrapposto: weight on one leg, hand on the belt, head pushed forward.
3. Lathe topology: identical evenly spaced rings with tiny jitter, so everything is a smooth round tube. The sheet has flat planes and uneven facets.
4. Lampshade poncho with a straight stripe; the sheet's poncho is draped, deep point, zigzag chevron, jagged fringe.
5. Lollipop head on a pencil neck; the sheet's head and neck are one sausage.
6. One flat colour per material; the sheet has per-facet tone and soft occlusion.

D (`tools/forge/families/cowboy_ref.py`, 2712 tris) addresses each point:
- Boxy superellipse sections with angle and radius jitter.
- Chunky proportions.
- A head-neck sausage with a ray-cast grimace mouth.
- A draped poncho with a zigzag chevron and a fringe.
- A contrapposto idle, for this model only.
- AO baked per face into the colour attribute.

Side by side with the sheet: `boards/board_d_vs_sheet.png`. Video: `proto_cowboy_d_animations.mp4`.

Shared fixes:
- `CharacterVisual._merge` now converts glTF vertex colours (linear) to sRGB before BODY_MAT, which reads sRGB. Without it, the mottle of the current townsfolk was darker than intended.
- The FaceRig lid range was widened so tired/annoyed/satisfied read.
- Known: the D expression crops cut off the mouth.

## What to look at (owner)
- `boards/board_overview.png`: the three variants side by side.
- `boards/board_a.png`, `board_b.png`, `board_c.png`: comparison of the current game character, the How to Fish capture, the owner's sheet, the new model in Blender and the new model in Godot; orthographic views and wireframe; game views by day and night; 8 expressions; poses.
- `proto_cowboy_c_animations.mp4`: variant C in Godot (idle, walk, talk, drink, drunk, angry, cheer, sit, laugh), about 16 s.
- Raw images: `blender/` (Blender, EEVEE) and `godot/` (Godot, game materials).

## Variants
| | A - RAW | B - GOOFY | C - WESTERN |
|---|---|---|---|
| Idea | coarsest (7-sided rings), small blank eyes, pupils dead centre, faded blue shirt, crude flat hat | big mismatched eyes, pupils wandering apart, overbite, head pushed forward, jug ears, vest + bandana, hat pushed back | the style sheet: poncho with chevron and jagged hem, vest, square buckle, holster, tall boots, creased cowboy hat |
| Triangles | 1590 | 1954 | 2102 |
| Parts / material keys | 21 / 11 | 23 / 13 | 24 / 15 |
| Height with hat | 2.08 m | 2.12 m | 2.12 m |

## Modelling (tools/forge/families/cowboy_proto.py)
- No raw primitives. The bodies are rings of vertices placed by hand (`ring` + `shell`). The head and neck are one continuous mesh: long thin neck, narrow chin, hollow cheeks, brow ridge, faceted skull.
- Small solids are convex hulls of hand-placed points (`hull`): angular nose, ears, mouth, teeth, hands, boots, heels, buckle, holster.
- Eyes are irregular icospheres, half sunk under the brow. Each vertex gets seeded jitter: slight asymmetry that stays the same on every export.
- Flat shading, matte materials, one colour per palette key. No texture, no grain. In game, a character merges into one surface (`CharacterVisual._merge`).
- Hands: palm, two curled finger blocks and a thumb. Hat: a brim with curled sides and a dipped front; the crown tapers and has a front pinch and a crease on top.
- Sources: `art_src/characters_proto/proto_cowboy_<x>.blend` (with `.gdignore`). Exports: `assets/models/proto_cowboy_<x>.glb`.
- Rebuild everything:
  1. Models: `blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models proto_cowboy_a proto_cowboy_b proto_cowboy_c`
  2. Blender renders: `blender -b --factory-startup --python tools/forge/render_proto.py -- .`
  3. Godot renders: `tools/proto_bench.ps1 studio|world|anim`
  4. Boards: `python tools/forge/proto_board.py`

## Technical compatibility
| Item | Result |
|---|---|
| Skeleton | Same 20 game bone names, same hierarchy. New: `eye_l/r`, `lid_l/r`, `jaw` (children of `head`). |
| 14 actions | Shared with the game (`characters._anims`). All present, checked by a test. |
| Seats | Hips 0.92 m, shin + foot 0.5 m, as before: the `sit` pose lands on the game chairs (Godot pose captures). |
| Head tracking (HeadLook) | Works (capture `godot/headlook.png`). |
| Expressions | `scripts/npc/face_rig.gd` (SkeletonModifier3D). Presets: neutral, surprised, confused, annoyed, satisfied, tired, side, drunk. Controls: pupils, lids, mouth, head tilt. Not yet driven by gameplay. |
| Objects in hand | The game has no attachment point (no BoneAttachment): nothing to preserve. The hands are posed half-closed, ready to hold. |
| Navigation / collision | Unchanged (capsule on the NPC side, not in the model). |
| Godot cache (BUGS #26) | Unchanged: same `_merge` path and same array cache, keyed by file. |
| Tests | `test_character_protos`: bones, actions, single merged surface, the rig opens the jaw. 494 passed, 0 failed. |

## Performance
- Triangles: 1590 to 2102 per character. Today's `townsfolk.glb` holds all variants in 6162 triangles; one current character uses part of them.
- Draw calls: unchanged (one surface per character after the merge, the same as today).
- Animation cost: +5 bones per skeleton, plus a small modifier when expressions are used.
- **Not measured**: 26 / 35 / 50 NPC. The prototypes do not spawn as customers yet. Run it in production (perf_lab) once the population is rebuilt.

## Known defects (to fix in production)
- Raised arms (cheer, angry) go through variant C's poncho: the poncho is attached to the chest only.
- Total height is 2.08 to 2.12 m with the hat; the archetypes scale it again by up to x1.12. Check door frames and low ceilings, or lower the archetype scale.
- In Blender, the brim shades the eyes (sun from the front-left); in Godot they stay readable.
- The lids are tuned by eye; check the expressions in motion.
- The 3/4 views in the game environment are set up shots (characters facing the camera); not a real play session.

## Decisions for the owner
1. Which variant to keep as the base (or a mix, e.g. C's silhouette with B's face).
2. Height: keep the tall, awkward silhouette (2.1 m) or shorten the neck by about 5 cm.
3. Then phase 2: rebuild the population. Per archetype: skulls, jaws, noses, eyes, facial hair, hats, outfits, body types.
