"""Procedural low-poly asset generator for HOW TO DRINK (entry point of the Asset Forge).

Run (from project root):
    blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models [name or family ...]

This file holds the first-generation models (family "legacy" and "building_kit"); the parametric
families live in tools/forge/families/*.py. Shared machinery (palette, Part, export, manifest,
budgets) is tools/forge/core.py. See docs/FORGE.md.
"""
import math, os, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "forge"))
from core import *  # noqa: F401,F403  (Part, asset, empty, PALETTE, ...)
import families  # noqa: F401  registers the forge families

# ---------------------------------------------------------------- furniture
@asset
def table():
    p = Part("table")
    p.add("box", "wood_light", (0, 0, 0.76), (1.1, 1.1, 0.06))
    p.add("box", "wood_dark", (0, 0, 0.69), (0.95, 0.95, 0.08))
    for x in (-0.46, 0.46):
        for y in (-0.46, 0.46):
            p.add("box", "wood_dark", (x, y, 0.36), (0.08, 0.08, 0.72))
    p.build()


@asset
def chair():
    p = Part("chair")
    p.add("box", "wood_light", (0, 0, 0.46), (0.46, 0.46, 0.05))
    for x in (-0.19, 0.19):
        for y in (-0.19, 0.19):
            p.add("box", "wood_dark", (x, y, 0.22), (0.05, 0.05, 0.44))
        p.add("box", "wood_dark", (x, -0.21, 0.74), (0.05, 0.05, 0.56))
    for z in (0.7, 0.92):
        p.add("box", "wood", (0, -0.21, z), (0.44, 0.04, 0.09))
    p.build()


@asset
def stool():
    p = Part("stool")
    p.add("cyl", "wood_light", (0, 0, 0.72), (0.38, 0.38, 0.06), seg=10)
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        p.add("cyl", "wood_dark", (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.35), (0.04, 0.04, 0.72),
              rot=(math.sin(a) * 0.12, -math.cos(a) * 0.12, 0), seg=6)
    p.add("cyl", "metal", (0, 0, 0.25), (0.34, 0.34, 0.025), seg=10)
    p.build()


@asset
def barrel():
    p = Part("barrel")
    p.add("cyl", "wood", (0, 0, 0.225), (0.6, 0.6, 0.45), seg=12, taper=0.35 / 0.3)
    p.add("cyl", "wood", (0, 0, 0.675), (0.7, 0.7, 0.45), seg=12, taper=0.3 / 0.35)
    for z, d in ((0.1, 0.64), (0.45, 0.72), (0.8, 0.64)):
        p.add("cyl", "metal", (0, 0, z), (d, d, 0.05), seg=12)
    p.add("cyl", "wood_dark", (0, 0, 0.9), (0.56, 0.56, 0.02), seg=12)
    p.build()


@asset
def crate():
    p = Part("crate")
    p.add("box", "wood_light", (0, 0, 0.3), (0.58, 0.58, 0.58))
    for z in (0.03, 0.57):
        for y in (-0.28, 0.28):
            p.add("box", "wood_dark", (0, y, z), (0.62, 0.05, 0.07))
        for x in (-0.28, 0.28):
            p.add("box", "wood_dark", (x, 0, z), (0.05, 0.62, 0.07))
    for x in (-0.28, 0.28):
        for y in (-0.28, 0.28):
            p.add("box", "wood_dark", (x, y, 0.3), (0.07, 0.07, 0.6))
    p.add("box", "wood_dark", (0, 0.3, 0.3), (0.75, 0.03, 0.07), rot=(0, 0.78, 0))
    p.build()


@asset
def counter():
    """3 m bar segment, customer side faces +Y (Godot -Z)."""
    p = Part("counter")
    p.add("box", "wood_dark", (0, 0, 0.5), (3.0, 0.7, 1.0))
    p.add("box", "wood_light", (0, 0.04, 1.035), (3.1, 0.86, 0.07))
    for x in (-1.0, 0.0, 1.0):
        p.add("box", "wood", (x, 0.355, 0.55), (0.8, 0.02, 0.62))
        p.add("box", "wood_light", (x, 0.365, 0.55), (0.6, 0.02, 0.44))
    p.add("cyl", "gold", (0, 0.5, 0.15), (0.05, 0.05, 3.0), rot=(0, math.pi / 2, 0), seg=6)
    for x in (-1.4, 0.0, 1.4):
        p.add("box", "gold", (x, 0.43, 0.15), (0.03, 0.16, 0.03))
    p.build()


@asset
def back_shelf():
    p = Part("back_shelf")
    p.add("box", "wood_dark", (0, -0.15, 1.2), (3.0, 0.05, 2.4))
    for x in (-1.5, 1.5):
        p.add("box", "wood", (x, 0, 1.2), (0.08, 0.35, 2.4))
    rnd = random.Random(7)
    for z in (0.9, 1.5, 2.1):
        p.add("box", "wood_light", (0, 0, z), (3.0, 0.35, 0.05))
        x = -1.35
        while x < 1.35:
            h = rnd.uniform(0.2, 0.3)
            g = rnd.choice(["glass", "glass_amber", "glass", "cream"])
            p.add("cyl", g, (x, 0, z + 0.025 + h * 0.35), (0.08, 0.08, h * 0.7), seg=6)
            p.add("cyl", g, (x, 0, z + 0.025 + h * 0.8), (0.035, 0.035, h * 0.3), seg=6)
            x += rnd.uniform(0.12, 0.22)
    p.add("box", "wood_dark", (0, 0, 0.45), (3.0, 0.4, 0.9))
    p.add("box", "wood_light", (0, 0, 2.45), (3.2, 0.42, 0.1))
    p.build()


@asset
def bottle():
    p = Part("bottle")
    p.add("cyl", "glass", (0, 0, 0.1), (0.09, 0.09, 0.2), seg=8)
    p.add("cyl", "glass", (0, 0, 0.23), (0.09, 0.09, 0.06), seg=8, taper=0.4)
    p.add("cyl", "glass", (0, 0, 0.3), (0.036, 0.036, 0.09), seg=6)
    p.add("cyl", "wood_light", (0, 0, 0.355), (0.03, 0.03, 0.03), seg=6)
    p.add("box", "paper", (0, 0.045, 0.1), (0.07, 0.008, 0.08))
    p.build()


@asset
def mug():
    p = Part("mug")
    p.add("cyl", "cream", (0, 0, 0.07), (0.1, 0.1, 0.14), seg=8)
    p.add("cyl", "wood_dark", (0, 0, 0.138), (0.085, 0.085, 0.01), seg=8)
    p.add("box", "cream", (0.065, 0, 0.07), (0.03, 0.02, 0.09))
    p.build()


@asset
def broom():
    """Saloon broom (owner playtest: sweep the spills, chase a troublemaker). Bristle tips at z = 0, handle up Z,
    the flat fan across X. Held in first person by scripts/player/broom.gd (grip around z = 0.8)."""
    p = Part("broom")
    p.add("cyl", "wood_light", (0, 0, 0.82), (0.034, 0.034, 1.0), seg=6)
    p.add("cyl", "wood_dark", (0, 0, 1.33), (0.04, 0.04, 0.03), seg=6)
    # the straw fan: a tapered flat sheaf, tips splayed, then the stitched collar
    p.add("prism", "hay", (0, 0, 0), (1, 0.07, 1), profile=[(-0.17, 0.0), (0.17, 0.0), (0.075, 0.3), (-0.075, 0.3)])
    p.add("prism", "dry", (0, 0, 0), (1, 0.075, 1), profile=[(-0.155, 0.0), (0.155, 0.0), (0.145, 0.05), (-0.145, 0.05)])
    for z in (0.2, 0.25):
        p.add("box", "cloth_red", (0, 0, z), (0.17 - (z - 0.2) * 0.9, 0.085, 0.018))
    p.add("cone", "hay", (0, 0, 0.36), (0.1, 0.075, 0.12), seg=6)
    p.build()


@asset
def keg_tap():
    """Small keg on a stand with a spigot: one per fictional drink on the counter."""
    p = Part("keg_tap")
    p.add("box", "wood_dark", (0, 0, 0.04), (0.36, 0.3, 0.08))
    p.add("cyl", "wood", (0, 0, 0.24), (0.3, 0.3, 0.32), rot=(0, math.pi / 2, 0), seg=10)
    for x in (-0.11, 0.11):
        p.add("cyl", "metal", (x, 0, 0.24), (0.31, 0.31, 0.025), rot=(0, math.pi / 2, 0), seg=10)
    p.add("cyl", "gold", (0, 0.17, 0.2), (0.04, 0.04, 0.1), rot=(math.pi / 2, 0, 0), seg=6)
    p.add("box", "gold", (0, 0.22, 0.26), (0.025, 0.025, 0.1))
    p.build()


@asset
def washtub():
    p = Part("washtub")
    p.add("cyl", "wood", (0, 0, 0.35), (0.8, 0.8, 0.7), seg=12, taper=1.1)
    p.add("cyl", "water", (0, 0, 0.66), (0.78, 0.78, 0.04), seg=12)
    for z in (0.15, 0.55):
        p.add("cyl", "metal", (0, 0, z), (0.84, 0.84, 0.04), seg=12)
    p.add("box", "cream", (0.25, 0.1, 0.7), (0.25, 0.18, 0.02), rot=(0.2, 0.1, 0.5))
    p.build()


@asset
def lantern():
    p = Part("lantern")
    p.add("box", "metal", (0, 0, 0.02), (0.18, 0.18, 0.04))
    p.add("box", "lamp_glow", (0, 0, 0.15), (0.13, 0.13, 0.22))
    for x in (-0.08, 0.08):
        for y in (-0.08, 0.08):
            p.add("box", "metal", (x, y, 0.15), (0.02, 0.02, 0.24))
    p.add("cone", "metal", (0, 0, 0.32), (0.22, 0.22, 0.12), seg=4, rot=(0, 0, math.pi / 4))
    p.add("cyl", "metal", (0, 0, 0.42), (0.06, 0.06, 0.02), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


@asset
def wall_lantern():
    p = Part("wall_lantern")
    p.add("box", "wood_dark", (0, -0.02, 0.0), (0.12, 0.04, 0.3))
    p.add("box", "metal", (0, 0.12, 0.12), (0.03, 0.26, 0.03))
    p.add("box", "metal", (0, 0.22, -0.12), (0.16, 0.16, 0.03))
    p.add("box", "lamp_glow", (0, 0.22, 0.0), (0.12, 0.12, 0.2))
    p.add("cone", "metal", (0, 0.22, 0.15), (0.2, 0.2, 0.1), seg=4, rot=(0, 0, math.pi / 4))
    p.build()


@asset
def door_wing():
    """Saloon bat-wing door. Origin = hinge; the wing extends along +X (0.95 m).
    Owner playtest 2026-12-13 (redo the door textures): framed on both faces, slatted louvres, iron hinges."""
    p = Part("door_wing")
    for x in (0.035, 0.915):  # stiles, through
        p.add("box", "wood_dark", (x, 0, 0.6), (0.07, 0.06, 1.2), bevel=-1)
    for z, h in ((0.07, 0.14), (0.6, 0.1)):  # bottom and mid rails, through
        p.add("box", "wood_dark", (0.475, 0, z), (0.84, 0.056, h), bevel=-1)
    for i in range(9):  # louvres between the bottom and mid rails, tilted
        z = 0.18 + i * 0.042
        p.add("box", "wood", (0.475, 0, z), (0.82, 0.045, 0.012), rot=(0.6, 0, 0))
    for i in range(6):  # scalloped upper slats
        x = 0.12 + i * 0.142
        h = 0.5 + 0.16 * math.cos((x - 0.1) / 0.9 * math.pi / 2)
        p.add("box", "wood_light" if i % 2 else "wood", (x, 0, 0.65 + h / 2), (0.11, 0.032, h), bevel=-1)
    p.add("box", "wood_dark", (0.475, 0, 0.66), (0.84, 0.05, 0.04))
    for z in (0.25, 0.95):  # strap hinges, both faces
        for y in (-0.032, 0.032):
            p.add("box", "charcoal", (0.09, y, z), (0.18, 0.006, 0.035))
    p.add("cyl", "gold", (0.86, 0.04, 0.6), (0.05, 0.05, 0.03), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


@asset
def desk():
    p = Part("desk")
    p.add("box", "wood_light", (0, 0, 0.77), (1.5, 0.75, 0.06))
    p.add("box", "wood_dark", (-0.5, 0, 0.37), (0.45, 0.7, 0.74))
    p.add("box", "wood_dark", (0.66, 0, 0.37), (0.08, 0.7, 0.74))
    for i, z in enumerate((0.2, 0.45, 0.65)):
        p.add("box", "wood", (-0.5, 0.355, z), (0.38, 0.02, 0.18))
        p.add("box", "gold", (-0.5, 0.37, z), (0.08, 0.02, 0.02))
    # ledger book + quill + small lamp
    p.add("box", "brick", (0.1, 0.05, 0.82), (0.5, 0.36, 0.04))
    p.add("box", "paper", (0.1, 0.05, 0.845), (0.46, 0.34, 0.01))
    p.add("box", "white", (0.42, 0.1, 0.84), (0.02, 0.22, 0.01), rot=(0, 0, 0.5))
    p.add("cyl", "charcoal", (0.5, -0.15, 0.83), (0.06, 0.06, 0.06), seg=6)
    p.build()


@asset
def piano():
    p = Part("piano")
    p.add("box", "wood_dark", (0, -0.1, 0.75), (1.5, 0.45, 1.3))
    p.add("box", "wood", (0, 0.2, 0.68), (1.5, 0.3, 0.08))
    p.add("box", "white", (0, 0.23, 0.73), (1.36, 0.22, 0.03))
    for i in range(18):
        if i % 7 not in (2, 6):
            p.add("box", "charcoal", (-0.62 + i * 0.075, 0.18, 0.755), (0.03, 0.12, 0.02))
    p.add("box", "wood", (0, 0.13, 1.1), (1.3, 0.04, 0.4))
    p.add("box", "paper", (0, 0.16, 1.12), (0.3, 0.02, 0.22), rot=(-0.2, 0, 0))
    for x in (-0.68, 0.68):
        p.add("box", "wood_dark", (x, 0.28, 0.34), (0.08, 0.08, 0.68))
    p.add("box", "wood_light", (0, -0.1, 1.42), (1.56, 0.5, 0.05))
    p.build()


@asset
def rug():
    p = Part("rug")
    p.add("box", "brick", (0, 0, 0.005), (3.0, 2.0, 0.01))
    p.add("box", "ochre", (0, 0, 0.007), (2.6, 1.6, 0.01))
    p.add("box", "brick", (0, 0, 0.009), (2.2, 1.2, 0.01))
    for i in range(5):
        p.add("box", "cream", (-0.8 + i * 0.4, 0, 0.011), (0.12, 0.12, 0.01), rot=(0, 0, math.pi / 4))
    p.build()


@asset
def stage():
    """Small musician stage 4 x 2.5 m, 0.3 m high, front faces +Y."""
    p = Part("stage")
    rnd = random.Random(3)
    for i in range(16):
        x = -1.875 + i * 0.25
        p.add("box", rnd.choice(["wood_light", "wood_pale", "wood"]), (x, 0, 0.27), (0.24, 2.5, 0.06))
    p.add("box", "wood_dark", (0, 0, 0.12), (4.0, 2.5, 0.24))
    p.add("box", "brick", (0, 1.26, 0.14), (4.0, 0.02, 0.2))
    for x in (-1.5, -0.5, 0.5, 1.5):
        p.add("box", "gold", (x, 1.28, 0.14), (0.06, 0.02, 0.06), rot=(0, math.pi / 4, 0))
    p.build()


@asset
def wanted_poster():
    p = Part("wanted_poster")
    p.add("box", "paper", (0, 0, 0), (0.5, 0.01, 0.7))
    p.add("box", "wood_light", (0, 0.006, -0.02), (0.32, 0.005, 0.28))
    for z in (-0.25, -0.29):
        p.add("box", "charcoal", (0, 0.006, z), (0.34, 0.004, 0.015))
    p.add("cyl", "metal", (0, 0.01, 0.31), (0.025, 0.025, 0.01), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


@asset
def wagon_wheel():
    p = Part("wagon_wheel")
    n = 14
    for i in range(n):
        a = i / n * math.tau
        p.add("box", "wood", (math.cos(a) * 0.45, 0, math.sin(a) * 0.45), (0.22, 0.06, 0.08), rot=(0, -a + math.pi / 2, 0))
    for i in range(8):
        a = i / 8 * math.pi
        p.add("box", "wood_light", (0, 0, 0), (0.86, 0.04, 0.04), rot=(0, a, 0))
    p.add("cyl", "metal", (0, 0, 0), (0.14, 0.14, 0.09), rot=(math.pi / 2, 0, 0), seg=8)
    p.build()


# ------------------------------------------------------------ architecture
def _planks(p, x0, x1, z0, z1, depth=0.2, seed=1):
    rnd = random.Random(seed)
    x = x0
    w = 0.3
    while x < x1 - 1e-4:
        ww = min(w, x1 - x)
        col = rnd.choice(["wood", "wood", "wood_dark", "wood_light"])
        p.add("box", col, (x + ww / 2, 0, (z0 + z1) / 2), (ww - 0.012, depth + rnd.uniform(0, 0.03), z1 - z0))
        x += ww


def _wall_base(p):
    p.add("box", "wood_dark", (0, 0, 0.1), (4.0, 0.26, 0.2))
    p.add("box", "wood_dark", (0, 0, 3.95), (4.0, 0.26, 0.1))


@asset
def wall_plain():
    p = Part("wall_plain")
    _planks(p, -2, 2, 0, 4, seed=11)
    _wall_base(p)
    p.build()


@asset
def wall_window():
    p = Part("wall_window")
    wx, z0, z1 = 0.65, 1.1, 2.4
    _planks(p, -2, -wx, 0, 4, seed=12)
    _planks(p, wx, 2, 0, 4, seed=13)
    _planks(p, -wx, wx, 0, z0, seed=14)
    _planks(p, -wx, wx, z1, 4, seed=15)
    p.add("box", "window_light", (0, 0, (z0 + z1) / 2), (2 * wx, 0.06, z1 - z0))
    for x in (-wx, wx):
        p.add("box", "wood_light", (x, 0, (z0 + z1) / 2), (0.1, 0.3, z1 - z0 + 0.1))
    p.add("box", "wood_light", (0, 0, z0 - 0.05), (2 * wx + 0.3, 0.36, 0.1))
    p.add("box", "wood_light", (0, 0, z1 + 0.05), (2 * wx + 0.2, 0.3, 0.1))
    p.add("box", "wood_dark", (0, 0, (z0 + z1) / 2), (0.05, 0.1, z1 - z0))
    p.add("box", "wood_dark", (0, 0, (z0 + z1) / 2), (2 * wx, 0.1, 0.05))
    _wall_base(p)
    p.build()


@asset
def wall_door():
    p = Part("wall_door")
    _planks(p, -2, -1, 0, 4, seed=16)
    _planks(p, 1, 2, 0, 4, seed=17)
    _planks(p, -1, 1, 2.8, 4, seed=18)
    for x in (-1.0, 1.0):
        p.add("box", "wood_light", (x, 0, 1.4), (0.12, 0.32, 2.8))
    p.add("box", "wood_light", (0, 0, 2.85), (2.3, 0.32, 0.12))
    p.add("box", "wood_dark", (-1.5, 0, 0.1), (1.0, 0.26, 0.2))
    p.add("box", "wood_dark", (1.5, 0, 0.1), (1.0, 0.26, 0.2))
    p.add("box", "wood_dark", (0, 0, 3.95), (4.0, 0.26, 0.1))
    p.build()


@asset
def floor_tile():
    """4 x 4 m plank floor tile, top surface at z = 0."""
    p = Part("floor_tile")
    rnd = random.Random(21)
    for i in range(16):
        x = -1.875 + i * 0.25
        off = rnd.uniform(0, 2)
        for y0, y1 in ((-2, -2 + off), (-2 + off, 2)):
            if y1 - y0 > 0.05:
                p.add("box", rnd.choice(["wood", "wood_light", "wood_pale", "wood"]),
                      (x, (y0 + y1) / 2, -0.05 + rnd.uniform(0, 0.006)), (0.24, y1 - y0 - 0.01, 0.1))
    p.build()


@asset(family="saloon", budget=4000)
def saloon_facade():
    """False front, balcony and porch for a 12 m wide saloon whose front wall is at y=0 (front +Y).
    Sign board centre at (0, 0.2, 5.35): Godot writes SALOON on it."""
    p = Part("saloon_facade")
    # stepped false front with pilasters and a bracketed cornice
    p.add("box", "wood", (0, 0.05, 5.6), (12.4, 0.25, 3.2))
    p.add("box", "wood", (0, 0.05, 7.6), (7.0, 0.25, 0.8))
    p.add("prism", "wood_light", (0, 0.05, 8.0), (1, 0.25, 1), profile=[(-2.2, 0), (2.2, 0), (0.6, 0.55), (-0.6, 0.55)])
    for x in (-6.05, -3.2, 3.2, 6.05):
        p.add("box", "wood_dark", (x, 0.2, 5.6), (0.3, 0.12, 3.2))
    p.add("box", "wood_dark", (0, 0.3, 7.25), (12.8, 0.5, 0.16))
    for i in range(14):
        p.add("box", "wood_dark", (-6.1 + i * 0.94, 0.25, 7.08), (0.1, 0.3, 0.18), rot=(0.5, 0, 0))
    p.add("box", "wood_dark", (0, 0.25, 8.0), (7.3, 0.35, 0.12))
    # sign board: dark plank with a gold rim
    p.add("box", "gold", (0, 0.2, 5.35), (8.2, 0.05, 1.55))
    p.add("box", "wood_dark", (0, 0.24, 5.35), (7.9, 0.05, 1.3))
    for x in (-4.4, 4.4):
        p.add("cyl", "gold", (x, 0.24, 5.35), (0.45, 0.45, 0.06), rot=(math.pi / 2, 0, 0), seg=8)
        p.add("cyl", "brick", (x, 0.27, 5.35), (0.3, 0.3, 0.04), rot=(math.pi / 2, 0, 0), seg=8)
    # upper windows with shutters (between the sign and the cornice)
    for x in (-4.8, 4.8):
        p.add("box", "window_light", (x, 0.18, 6.55), (0.8, 0.05, 0.75))
        p.add("box", "wood_light", (x, 0.2, 6.55), (0.94, 0.06, 0.88))
        for s in (-1, 1):
            p.add("box", "sage", (x + s * 0.62, 0.22, 6.55), (0.34, 0.05, 0.9))
    # porch roof on posts with corner brackets; balcony with a railing on top
    p.add("box", "wood_dark", (0, 1.4, 3.15), (12.6, 2.9, 0.1))
    p.add("box", "wood", (0, 2.75, 3.0), (12.6, 0.14, 0.3))
    for x in (-5.9, -2.0, 2.0, 5.9):
        p.add("box", "wood_light", (x, 2.7, 1.5), (0.2, 0.2, 3.0))
        for s in (-1, 1):
            p.add("box", "wood_light", (x + s * 0.28, 2.7, 2.75), (0.5, 0.12, 0.12), rot=(0, s * 0.75, 0))
    p.add("box", "wood_light", (0, 2.8, 3.75), (12.6, 0.1, 0.1))
    p.add("box", "wood_light", (0, 2.8, 3.3), (12.6, 0.08, 0.08))
    for i in range(43):
        p.add("box", "wood_light", (-6.25 + i * 0.3, 2.8, 3.52), (0.05, 0.05, 0.42), bevel=-1)
    # porch deck with plank seams, step at the front edge
    p.add("box", "wood_light", (0, 1.45, 0.04), (12.4, 2.9, 0.08))
    for i in range(12):
        p.add("box", "wood_dark", (-5.6 + i * 1.02, 1.45, 0.085), (0.02, 2.9, 0.01), bevel=-1)
    p.add("box", "wood_dark", (0, 2.95, 0.02), (12.4, 0.12, 0.05))
    # hitching rail in front of the porch
    for x in (-4.5, -1.8, 1.8, 4.5):
        p.add("box", "wood_dark", (x, 3.9, 0.45), (0.12, 0.12, 0.9))
    for x in (-3.15, 3.15):
        p.add("cyl", "wood", (x, 3.9, 0.82), (0.09, 0.09, 2.8), rot=(0, math.pi / 2, 0), seg=6)
    p.build()


def _storefront(name, w, h, body, trim, seed):
    p = Part(name)
    rnd = random.Random(seed)
    p.add("box", body, (0, -3.0, h / 2), (w, 6.0, h))
    p.add("box", "wood_dark", (0, -3.0, h + 0.05), (w + 0.3, 6.3, 0.1))
    p.add("box", body, (0, 0.05, h + 0.8), (w + 0.4, 0.2, 1.6))
    p.add("box", trim, (0, 0.18, h + 1.62), (w + 0.6, 0.3, 0.12))
    p.add("box", trim, (0, 0.18, h + 0.05), (w + 0.5, 0.3, 0.1))
    p.add("box", "cream", (0, 0.17, h + 0.8), (w * 0.7, 0.04, 0.8))
    p.add("box", "wood_dark", (0, 0.03, 1.1), (1.1, 0.06, 2.2))
    for x in (-w / 3.2, w / 3.2):
        p.add("box", "window_light", (x, 0.03, 1.7), (1.0, 0.06, 1.1))
        p.add("box", trim, (x, 0.06, 1.7), (1.15, 0.06, 0.08))
        p.add("box", trim, (x, 0.06, 1.7), (0.06, 0.06, 1.2))
    # porch
    p.add("box", "wood_light", (0, 1.0, 0.06), (w, 2.0, 0.12))
    p.add("box", "wood_dark", (0, 1.0, 2.9), (w + 0.2, 2.2, 0.08), rot=(-0.1, 0, 0))
    for x in (-w / 2 + 0.2, 0.0, w / 2 - 0.2):
        if x != 0.0 or w > 7:
            p.add("box", "wood", (x, 1.85, 1.45), (0.15, 0.15, 2.9))
    if rnd.random() < 0.7:
        p.add("box", "wood", (w / 2 - 1.0, 1.2, 0.45), (1.4, 0.5, 0.08))
        for x in (w / 2 - 1.6, w / 2 - 0.4):
            p.add("box", "wood_dark", (x, 1.2, 0.22), (0.08, 0.4, 0.4))
    p.build()


@asset
def storefront_a():
    _storefront("storefront_a", 7.0, 3.6, "sage", "cream", 1)


@asset
def storefront_b():
    _storefront("storefront_b", 8.0, 4.0, "ochre", "wood_dark", 2)


@asset
def storefront_c():
    _storefront("storefront_c", 6.0, 3.4, "brick", "sand", 3)


@asset
def fence():
    p = Part("fence")
    for x in (-1.0, 1.0):
        p.add("box", "wood_dark", (x, 0, 0.55), (0.12, 0.12, 1.1))
    for z in (0.45, 0.85):
        p.add("box", "wood", (0, 0, z), (2.1, 0.06, 0.12), rot=(0, 0.03 if z > 0.5 else -0.02, 0))
    p.build()


@asset
def trough():
    """Horse trough 1.6 m: flared plank sides, end boards, iron bands, low water, splayed trestle feet."""
    p = Part("trough")
    p.add("box", "wood_dark", (0, 0, 0.17), (1.42, 0.42, 0.05))  # bottom
    for s in (-1, 1):
        for i, z in enumerate((0.25, 0.38, 0.5)):
            p.add("box", "wood" if i % 2 else "wood_light", (0, s * (0.23 + 0.03 * i), z), (1.46, 0.05, 0.13), rot=(s * 0.22, 0, 0))
        p.add("box", "wood_dark", (s * 0.73, 0, 0.36), (0.06, 0.62, 0.42))  # end boards
        p.add("box", "metal", (s * 0.48, 0, 0.36), (0.04, 0.66, 0.4), rot=(0, 0, 0))  # iron bands
        for t in (-1, 1):
            p.add("box", "wood_dark", (s * 0.6, t * 0.22, 0.08), (0.08, 0.08, 0.2), rot=(t * -0.25, 0, 0))  # splayed feet
    p.add("box", "water", (0, 0, 0.44), (1.4, 0.5, 0.02), bevel=-1)
    p.add("box", "wood_dark", (0.2, 0.3, 0.57), (0.5, 0.06, 0.03), rot=(0, 0, 0.1))  # worn top rail
    p.build()


def _flute(n, depth=0.1):
    """Ribbed (fluted) cross-section: radius modulated by n ribs, like a real saguaro."""
    def f(v):
        k = 1.0 + depth * math.cos(n * math.atan2(v.y, v.x))
        v.x *= k
        v.y *= k
        return v
    return f


@asset
def cactus():
    """Saguaro: fluted trunk, two elbow arms of different height, rounded tips, a small red flower."""
    p = Part("cactus")
    p.add("cyl", "cactus", (0, 0, 1.05), (0.46, 0.46, 2.1), seg=16, taper=0.78, deform=_flute(8, 0.11))
    p.add("sphere", "cactus", (0, 0, 2.08), (0.36, 0.36, 0.34), sub=1)
    # right arm: elbow out, then up
    p.add("cyl", "cactus", (0.34, 0, 0.95), (0.27, 0.27, 0.46), rot=(0, math.pi / 2, 0), seg=12, deform=_flute(6, 0.1))
    p.add("cyl", "cactus", (0.55, 0, 1.4), (0.27, 0.27, 0.9), seg=12, taper=0.8, deform=_flute(6, 0.1))
    p.add("sphere", "cactus", (0.55, 0, 1.85), (0.22, 0.22, 0.2), sub=1)
    # left arm: lower and shorter
    p.add("cyl", "cactus", (-0.3, 0, 1.3), (0.23, 0.23, 0.4), rot=(0, math.pi / 2, 0), seg=12, deform=_flute(6, 0.1))
    p.add("cyl", "cactus", (-0.47, 0, 1.62), (0.23, 0.23, 0.62), seg=12, taper=0.8, deform=_flute(6, 0.1))
    p.add("sphere", "cactus", (-0.47, 0, 1.94), (0.19, 0.19, 0.17), sub=1)
    p.add("sphere", "cloth_red", (0.08, 0.06, 2.24), (0.13, 0.13, 0.1), sub=1)
    p.add("sphere", "gold", (0.08, 0.06, 2.3), (0.06, 0.06, 0.05), sub=1)
    # a few ground pebbles so the base does not look planted in nothing
    p.add("sphere", "rock", (0.35, -0.3, 0.05), (0.22, 0.18, 0.12), sub=1)
    p.add("sphere", "rock", (-0.3, 0.32, 0.04), (0.18, 0.16, 0.1), sub=1)
    p.build()


@asset
def rock():
    """Three faceted boulders with flat bases and two tones (value variation, no noise)."""
    p = Part("rock")
    rnd = random.Random(5)

    def stone(v):
        v.x *= rnd.uniform(0.82, 1.18)
        v.y *= rnd.uniform(0.82, 1.18)
        v.z = max(v.z * rnd.uniform(0.85, 1.1), -0.18)
        return v

    p.add("sphere", "rock", (0, 0, 0.28), (1.25, 0.95, 0.75), sub=1, deform=stone)
    p.add("sphere", "mountain", (0.62, 0.25, 0.17), (0.62, 0.5, 0.42), sub=1, deform=stone)
    p.add("sphere", "rock", (-0.5, -0.35, 0.12), (0.4, 0.34, 0.28), sub=1, deform=stone)
    p.build()


@asset
def mountain():
    p = Part("mountain")
    rnd = random.Random(9)

    def jit(v):
        if v.z < 0.49:
            v.x *= rnd.uniform(0.8, 1.2)
            v.y *= rnd.uniform(0.8, 1.2)
        return v

    # desert mesa: stacked tapered layers with a flat top
    p.add("cyl", "mountain", (0, 0, 4), (40, 30, 8), seg=11, taper=0.78, deform=jit)
    p.add("cyl", "rock", (0, 0, 10), (31, 23, 4.02), seg=11, taper=0.85, deform=jit)
    p.add("cyl", "mountain", (0, 0, 13.5), (26, 19, 3), seg=11, taper=0.9, deform=jit)
    p.add("cyl", "sand", (0, 0, 15.095), (23.4, 17.1, 0.21), seg=11)
    p.add("cyl", "rock", (14, -8, 3), (16, 12, 6), seg=7, taper=0.6, deform=jit)
    p.build()


# --------------------------------------------------------------- characters
def _hat_cowboy(p, z):
    def curl(v):
        r = abs(v.x)
        if r > 0.14:
            v.z += (r - 0.14) * 0.9
        return v

    p.add("cyl", "hat", (0, 0, z), (0.52, 0.44, 0.03), seg=14, deform=curl)
    p.add("cyl", "hat", (0, 0, z + 0.1), (0.28, 0.25, 0.18), seg=8, taper=0.85)
    p.add("cyl", "hair", (0, 0, z + 0.04), (0.29, 0.26, 0.045), seg=8)
    p.add("box", "hat", (0, 0, z + 0.19), (0.04, 0.2, 0.03))


def _hat_bowler(p, z):
    p.add("cyl", "hat", (0, 0, z), (0.4, 0.38, 0.03), seg=12)
    p.add("sphere", "hat", (0, 0, z + 0.08), (0.3, 0.29, 0.26), sub=2)
    p.add("cyl", "vest", (0, 0, z + 0.03), (0.3, 0.29, 0.04), seg=10)


@asset
def hat_cowboy():
    p = Part("hat_cowboy")
    _hat_cowboy(p, 0.0)
    p.build()


@asset
def character():
    """Modular stylised character. Pivots: hips, shoulders, neck so Godot can animate
    by rotating nodes (no skeleton). Recolor by material name: skin, shirt, pants,
    boots, hat, hair, vest. Faces Blender +Y (Godot -Z)."""
    root = empty("Character")
    torso = Part("Torso")
    torso.add("cyl", "shirt", (0, 0, 1.1), (0.44, 0.32, 0.56), seg=8, taper=1.12)
    torso.add("sphere", "shirt", (0, 0.03, 0.98), (0.46, 0.38, 0.34), sub=1)
    torso.add("box", "vest", (0.11, 0.14, 1.12), (0.15, 0.05, 0.42), rot=(0.12, 0, 0))
    torso.add("box", "vest", (-0.11, 0.14, 1.12), (0.15, 0.05, 0.42), rot=(0.12, 0, 0))
    torso.add("cyl", "boots", (0, 0, 0.84), (0.47, 0.36, 0.07), seg=8)
    torso.add("box", "gold", (0, 0.18, 0.84), (0.09, 0.03, 0.07))
    torso.add("cyl", "skin", (0, 0, 1.41), (0.12, 0.12, 0.08), seg=6)
    torso.build(root)

    head = Part("Head")
    hz = 1.62
    head.add("sphere", "skin", (0, 0, hz), (0.36, 0.34, 0.4), sub=2)
    head.add("sphere", "skin", (0, 0.17, hz - 0.03), (0.08, 0.09, 0.08), sub=1)
    for x in (-0.075, 0.075):
        head.add("sphere", "eyes", (x, 0.158, hz + 0.05), (0.036, 0.02, 0.05), sub=1)
        head.add("box", "hair", (x, 0.16, hz + 0.115), (0.08, 0.02, 0.018), rot=(0, x * 2, 0))
        head.add("sphere", "skin", (x * 2.4, 0, hz), (0.05, 0.08, 0.09), sub=1)
    for sx in (-1, 1):  # droopy moustache, one tilted half per side
        head.add("box", "hair", (sx * 0.045, 0.172, hz - 0.08), (0.1, 0.035, 0.035), rot=(0, sx * 0.35, 0))
    head.add("sphere", "hair", (0, -0.07, hz + 0.1), (0.37, 0.3, 0.22), sub=1)
    h = head.build(root, origin=(0, 0, 1.44))

    hat = Part("Hat")
    _hat_cowboy(hat, 1.79)
    hat.build(h, origin=(0, 0, 1.79))
    bowler = Part("HatBowler")
    _hat_bowler(bowler, 1.79)
    bowler.build(h, origin=(0, 0, 1.79))

    for side, x in (("R", 0.27), ("L", -0.27)):
        arm = Part("Arm" + side)
        arm.add("cyl", "shirt", (x * 1.05, 0, 1.06), (0.13, 0.13, 0.56), seg=6, taper=0.85, rot=(0, -x * 0.25, 0))
        arm.add("sphere", "skin", (x * 1.1, 0, 0.74), (0.12, 0.12, 0.13), sub=1)
        arm.build(root, origin=(x, 0, 1.32))
        leg = Part("Leg" + side)
        lx = x * 0.42
        leg.add("cyl", "pants", (lx, 0, 0.46), (0.17, 0.17, 0.76), seg=6, taper=1.1)
        leg.add("box", "boots", (lx, 0.04, 0.07), (0.16, 0.27, 0.14))
        leg.add("box", "boots", (lx, -0.07, 0.03), (0.15, 0.06, 0.06))
        leg.build(root, origin=(lx, 0, 0.84))


# ------------------------------------------------------------ building kit (interiors)
_kit = lambda f: asset(f, family="building_kit")
# Standard: origin on the floor, front = +Y (Godot -Z). Wall-mounted items: back face at y = 0.
@_kit
def door_leaf():
    """Panel door 1 x 2.4 m. Origin = hinge; the leaf extends along +X. Godot scales X to the opening.
    Owner playtest 2026-12-13 (redo the door textures): five planks with dark joints, a frame and two cross
    rails on both faces, iron strap hinges, a ring pull and a keyhole plate on both faces."""
    p = Part("door_leaf")
    p.add("box", "wood_dark", (0.5, 0, 1.2), (0.99, 0.03, 2.39))  # dark core: shows in the plank joints
    for i in range(5):
        x = 0.1 + i * 0.2
        p.add("box", ("wood", "wood_light", "wood", "wood_pale", "wood_light")[i], (x, 0, 1.2), (0.192, 0.05, 2.38), bevel=-1)
    for y in (-0.03, 0.03):
        for x in (0.045, 0.955):  # stiles
            p.add("box", "wood_dark", (x, y, 1.2), (0.09, 0.016, 2.4), bevel=-1)
        for z in (0.08, 1.15, 2.33):  # rails
            p.add("box", "wood_dark", (0.5, y, z), (0.82, 0.016, 0.12), bevel=-1)
        for z in (0.35, 2.05):  # strap hinges from the hinge side
            p.add("box", "charcoal", (0.17, y * 1.25, z), (0.34, 0.008, 0.05))
            p.add("cyl", "charcoal", (0.33, y * 1.3, z), (0.03, 0.03, 0.01), rot=(math.pi / 2, 0, 0), seg=6)
        p.add("box", "gold", (0.86, y * 1.25, 1.0), (0.07, 0.008, 0.14))  # keyhole plate
        p.add("cyl", "charcoal", (0.86, y * 1.6, 1.12), (0.07, 0.07, 0.012), rot=(math.pi / 2, 0, 0), seg=8)  # ring pull
    p.build()


@_kit
def porch_steps():
    """Three steps 1.6 m wide climbing 0.4 m towards -Y (the porch); Godot scales height to the porch."""
    p = Part("porch_steps")
    for i in range(3):
        h = 0.4 * (3 - i) / 3
        p.add("box", "wood_light" if i % 2 else "wood", (0, 0.15 + i * 0.3, h / 2), (1.6, 0.3, h))
    for x in (-0.82, 0.82):
        p.add("box", "wood_dark", (x, 0.45, 0.2), (0.06, 0.9, 0.4))
    p.build()


@_kit
def stairs():
    """Straight stair, 1 m wide, rising 3.3 m over 4.2 m towards +Y, with a handrail on the +X side."""
    p = Part("stairs")
    n = 15
    for i in range(n):
        p.add("box", "wood_light" if i % 2 else "wood", (0, (i + 0.5) * 4.2 / n, (i + 1) * 3.3 / n - 0.03), (1.0, 4.2 / n + 0.02, 0.06))
        p.add("box", "wood_dark", (0, i * 4.2 / n + 0.02, (i + 0.5) * 3.3 / n), (0.96, 0.03, 3.3 / n))
    ang = math.atan2(3.3, 4.2)
    for x in (-0.52, 0.52):
        p.add("box", "wood_dark", (x, 2.1, 1.6), (0.06, 5.3, 0.25), rot=(ang, 0, 0))
    for i in range(0, n, 3):
        p.add("box", "wood", (0.52, (i + 0.5) * 4.2 / n, (i + 1) * 3.3 / n + 0.45), (0.04, 0.04, 0.9))
    p.add("box", "wood_light", (0.52, 2.1, 2.55), (0.07, 5.3, 0.06), rot=(ang, 0, 0))
    p.build()


@_kit
def railing():
    """1 m balustrade module along X, 1 m high."""
    p = Part("railing")
    p.add("box", "wood_light", (0, 0, 0.98), (1.0, 0.08, 0.06))
    p.add("box", "wood_dark", (0, 0, 0.05), (1.0, 0.07, 0.06))
    p.add("box", "wood", (-0.47, 0, 0.5), (0.07, 0.07, 1.0))
    for i in range(4):
        p.add("cyl", "wood", (-0.3 + i * 0.2, 0, 0.5), (0.04, 0.04, 0.9), seg=6)
    p.build()


@_kit
def partition():
    """1 m interior plank wall module along X, 3.2 m high, 0.1 m thick."""
    p = Part("partition")
    _planks(p, -0.5, 0.5, 0.0, 3.2, depth=0.1, seed=5)
    p.add("box", "wood_dark", (0, 0, 0.08), (1.0, 0.13, 0.16))
    p.add("box", "wood_dark", (0, 0, 1.0), (1.0, 0.12, 0.05))
    p.build()


@_kit
def shop_counter():
    """2.4 m shop counter, customer side +Y, cash register on top."""
    p = Part("shop_counter")
    p.add("box", "wood", (0, 0, 0.48), (2.4, 0.65, 0.96))
    p.add("box", "wood_light", (0, 0.03, 0.99), (2.5, 0.75, 0.06))
    for x in (-0.8, 0, 0.8):
        p.add("box", "wood_dark", (x, 0.33, 0.5), (0.7, 0.02, 0.7))
    p.add("box", "metal", (0.7, -0.1, 1.13), (0.4, 0.32, 0.22))
    p.add("box", "gold", (0.7, -0.03, 1.27), (0.36, 0.2, 0.08), rot=(0.4, 0, 0))
    p.add("box", "paper", (-0.6, 0.05, 1.03), (0.35, 0.25, 0.02))
    p.add("cyl", "glass", (-0.15, 0.05, 1.14), (0.22, 0.22, 0.25), seg=8)
    p.add("cyl", "brick", (-0.15, 0.05, 1.08), (0.18, 0.18, 0.1), seg=8)
    p.build()


@_kit
def shelf_goods():
    """2 m tall shop shelving (0.5 deep) stocked with jars, tins, sacks and boxes. Back at y = -0.25."""
    p = Part("shelf_goods")
    rnd = random.Random(11)
    p.add("box", "wood_dark", (0, -0.23, 1.1), (2.0, 0.04, 2.2))
    for x in (-1.0, 1.0):
        p.add("box", "wood", (x, 0, 1.1), (0.06, 0.5, 2.2))
    for z in (0.1, 0.6, 1.1, 1.6, 2.1):
        p.add("box", "wood_light", (0, 0, z), (2.0, 0.5, 0.04))
        if z > 2:
            continue
        x = -0.9
        while x < 0.85:
            kind = rnd.random()
            if kind < 0.35:
                h = rnd.uniform(0.18, 0.28)
                c = rnd.choice(["glass", "glass_amber", "cream"])
                p.add("cyl", c, (x, 0.05, z + 0.02 + h / 2), (0.14, 0.14, h), seg=8)
                p.add("cyl", "wood_dark", (x, 0.05, z + 0.03 + h), (0.15, 0.15, 0.03), seg=8)
                x += 0.18
            elif kind < 0.6:
                c = rnd.choice(["brick", "sage", "ochre", "metal"])
                for k in range(3):
                    p.add("cyl", c, (x + k * 0.1, 0.06, z + 0.09), (0.09, 0.09, 0.14), seg=8)
                x += 0.32
            elif kind < 0.8:
                p.add("box", rnd.choice(["wood_light", "paper", "wood_pale"]), (x + 0.12, 0.02, z + 0.14), (0.26, 0.34, 0.24))
                x += 0.3
            else:
                p.add("sphere", "sand", (x + 0.12, 0.05, z + 0.15), (0.26, 0.26, 0.32), sub=1)
                x += 0.3
    p.build()


@_kit
def sack():
    p = Part("sack")
    p.add("sphere", "sand", (0, 0, 0.28), (0.5, 0.4, 0.6), sub=1)
    p.add("cyl", "sand", (0, 0, 0.6), (0.2, 0.18, 0.14), seg=6, taper=0.6)
    p.add("cyl", "wood_dark", (0, 0, 0.56), (0.24, 0.22, 0.04), seg=6)
    p.build()


@_kit
def teller_counter():
    """3 m counter with a brass grille and two service windows (bank, station ticket office)."""
    p = Part("teller_counter")
    p.add("box", "wood_dark", (0, 0, 0.5), (3.0, 0.6, 1.0))
    p.add("box", "wood_light", (0, 0.03, 1.03), (3.1, 0.7, 0.06))
    for x in (-1.0, 0, 1.0):
        p.add("box", "wood", (x, 0.31, 0.5), (0.8, 0.02, 0.7))
    p.add("box", "wood", (0, -0.2, 1.65), (3.0, 0.06, 0.08))
    p.add("box", "wood", (0, -0.2, 2.25), (3.0, 0.1, 0.12))
    for x in (-1.5, 1.5, 0):
        p.add("box", "wood", (x, -0.2, 1.65), (0.1, 0.1, 1.3))
    for i in range(29):
        x = -1.4 + i * 0.1
        if abs(abs(x) - 0.75) < 0.3:  # two service windows
            continue
        p.add("cyl", "gold", (x, -0.2, 1.65), (0.02, 0.02, 1.2), seg=4)
    p.build()


@_kit
def vault():
    """Bank vault door set in a steel frame, 2 m high, against the wall (back at y = 0)."""
    p = Part("vault")
    p.add("box", "metal", (0, 0.2, 1.1), (2.0, 0.4, 2.2))
    p.add("cyl", "charcoal", (0, 0.42, 1.05), (1.5, 1.5, 0.08), rot=(math.pi / 2, 0, 0), seg=16)
    p.add("cyl", "metal", (0, 0.48, 1.05), (1.3, 1.3, 0.08), rot=(math.pi / 2, 0, 0), seg=16)
    p.add("cyl", "gold", (0, 0.55, 1.05), (0.3, 0.3, 0.08), rot=(math.pi / 2, 0, 0), seg=10)
    for a in range(3):
        p.add("box", "gold", (0, 0.6, 1.05), (0.7, 0.04, 0.05), rot=(0, a * math.pi / 3, 0))
    for x in (-0.55, 0.55):
        p.add("box", "gold", (x, 0.5, 1.05), (0.14, 0.06, 0.4))
    p.build()


@_kit
def safe():
    p = Part("safe")
    p.add("box", "charcoal", (0, 0, 0.45), (0.7, 0.6, 0.9))
    p.add("box", "metal", (0, 0.31, 0.47), (0.56, 0.02, 0.7))
    p.add("cyl", "gold", (0.08, 0.34, 0.55), (0.14, 0.14, 0.04), rot=(math.pi / 2, 0, 0), seg=10)
    p.add("box", "gold", (-0.15, 0.33, 0.4), (0.04, 0.04, 0.18))
    p.add("box", "gold", (0, 0.31, 0.86), (0.4, 0.02, 0.04))
    p.build()


@_kit
def filing_cabinet():
    p = Part("filing_cabinet")
    p.add("box", "wood_dark", (0, 0, 0.65), (0.55, 0.6, 1.3))
    for i in range(4):
        z = 0.2 + i * 0.3
        p.add("box", "wood", (0, 0.305, z), (0.47, 0.02, 0.26))
        p.add("box", "gold", (0, 0.32, z + 0.05), (0.12, 0.02, 0.03))
        p.add("box", "paper", (0, 0.32, z - 0.05), (0.08, 0.01, 0.05))
    p.build()


@_kit
def bookcase():
    p = Part("bookcase")
    rnd = random.Random(21)
    p.add("box", "wood_dark", (0, -0.18, 1.0), (1.2, 0.038, 2.0))
    for x in (-0.6, 0.6):
        p.add("box", "wood", (x, 0, 1.0), (0.05, 0.4, 2.0))
    for z in (0.05, 0.5, 0.95, 1.4, 1.98):
        p.add("box", "wood", (0, 0, z), (1.2, 0.394, 0.04))
        if z > 1.9:
            continue
        x = -0.55
        while x < 0.52:
            w, h = rnd.uniform(0.04, 0.08), rnd.uniform(0.25, 0.38)
            p.add("box", rnd.choice(["brick", "sage", "ochre", "wood_dark", "cream", "felt"]), (x + w / 2, 0.02, z + 0.018 + h / 2), (w, 0.28, h), bevel=-1)
            x += w + 0.005
    p.build()


@_kit
def bed():
    """Single bed 1 x 2 m, headboard at -Y."""
    p = Part("bed")
    p.add("box", "wood", (0, 0, 0.3), (1.0, 2.0, 0.2))
    for y, h in ((-1.0, 1.1), (1.0, 0.7)):
        p.add("box", "wood_dark", (0, y, h / 2), (1.05, 0.08, h))
    p.add("box", "white", (0, 0, 0.48), (0.92, 1.9, 0.16))
    p.add("box", "brick", (0, 0.3, 0.57), (0.96, 1.3, 0.06))
    p.add("box", "cream", (0, 0.3, 0.6), (0.98, 0.12, 0.02))
    p.add("sphere", "white", (0, -0.72, 0.62), (0.6, 0.32, 0.14), sub=1)
    p.build()


@_kit
def wardrobe():
    p = Part("wardrobe")
    p.add("box", "wood_dark", (0, 0, 1.0), (1.0, 0.55, 2.0))
    for x in (-0.24, 0.24):
        p.add("box", "wood", (x, 0.28, 1.05), (0.44, 0.02, 1.7))
        p.add("box", "gold", (x * 0.2, 0.3, 1.1), (0.03, 0.03, 0.12))
    p.add("box", "wood_light", (0, 0, 2.03), (1.08, 0.6, 0.07))
    p.build()


@_kit
def nightstand():
    p = Part("nightstand")
    p.add("box", "wood", (0, 0, 0.3), (0.45, 0.4, 0.6))
    p.add("box", "wood_dark", (0, 0.205, 0.42), (0.36, 0.02, 0.14))
    p.add("cyl", "metal", (0, 0, 0.62), (0.14, 0.14, 0.02), seg=8)
    p.add("cyl", "cream", (0, 0, 0.7), (0.05, 0.05, 0.14), seg=6)
    p.add("cone", "lamp_glow", (0, 0, 0.8), (0.03, 0.03, 0.06), seg=6)
    p.build()


@_kit
def key_board():
    """Hotel key rack, wall mounted (back at y = 0)."""
    p = Part("key_board")
    p.add("box", "wood_dark", (0, 0.02, 1.6), (0.9, 0.04, 0.6))
    for i in range(8):
        x, z = -0.3 + (i % 4) * 0.2, 1.72 - (i // 4) * 0.26
        p.add("box", "gold", (x, 0.06, z), (0.02, 0.06, 0.02))
        if i != 5:
            p.add("box", "gold", (x, 0.07, z - 0.08), (0.03, 0.01, 0.12))
            p.add("box", "brick", (x, 0.07, z - 0.16), (0.05, 0.01, 0.05))
    p.build()


@_kit
def jail_cell():
    """Cell front 3 m wide x 2.6 m high (bars) with a door; the cell is behind it (-Y)."""
    p = Part("jail_cell")
    for z in (0.05, 1.2, 2.55):
        p.add("box", "metal", (0, 0, z), (3.0, 0.08, 0.08))
    for i in range(21):
        x = -1.45 + i * 0.145
        p.add("cyl", "metal", (x, 0, 1.3), (0.035, 0.035, 2.5), seg=4)
    p.add("box", "metal", (0.75, 0, 1.3), (0.1, 0.1, 2.6))
    p.add("box", "gold", (0.6, 0.06, 1.15), (0.12, 0.05, 0.16))
    p.build()


@_kit
def mail_cabinet():
    """Post office sorting cabinet with pigeonholes, 1.6 x 2 m (back at y = -0.2)."""
    p = Part("mail_cabinet")
    rnd = random.Random(31)
    p.add("box", "wood_dark", (0, -0.18, 1.0), (1.6, 0.04, 2.0))
    p.add("box", "wood", (0, 0, 0.45), (1.6, 0.4, 0.9))
    for i in range(7):
        p.add("box", "wood", (-0.8 + i * 1.6 / 6, 0, 1.45), (0.03, 0.36, 1.1))
    for j in range(5):
        p.add("box", "wood", (0, 0, 0.9 + j * 0.275), (1.6, 0.36, 0.03))
    for i in range(6):
        for j in range(4):
            if rnd.random() < 0.7:
                p.add("box", rnd.choice(["paper", "paper", "cream", "wood_pale"]),
                      (-0.8 + (i + 0.5) * 1.6 / 6, 0.05, 1.0 + j * 0.275), (0.18, 0.25, rnd.uniform(0.06, 0.16)), rot=(0, rnd.uniform(-0.2, 0.2), 0))
    p.add("box", "wood_light", (0, 0.02, 0.92), (1.66, 0.46, 0.04))
    p.build()


@_kit
def parcel():
    p = Part("parcel")
    p.add("box", "wood_pale", (0, 0, 0.13), (0.45, 0.32, 0.26))
    p.add("box", "cream", (0, 0, 0.13), (0.46, 0.04, 0.27))
    p.add("box", "cream", (0, 0, 0.13), (0.04, 0.33, 0.27))
    p.add("box", "brick", (0.12, 0.08, 0.262), (0.1, 0.06, 0.01))
    p.build()


@_kit
def pew():
    """Church pew 2.4 m, seat facing +Y."""
    p = Part("pew")
    p.add("box", "wood", (0, 0, 0.45), (2.4, 0.45, 0.06))
    p.add("box", "wood", (0, -0.22, 0.75), (2.4, 0.05, 0.6), rot=(-0.12, 0, 0))
    for x in (-1.2, 1.2):
        p.add("box", "wood_dark", (x, -0.02, 0.5), (0.07, 0.55, 1.0))
    p.add("box", "wood_dark", (0, -0.25, 0.2), (2.4, 0.05, 0.08))
    p.build()


@_kit
def altar():
    p = Part("altar")
    p.add("box", "wood_dark", (0, 0, 0.5), (1.6, 0.7, 1.0))
    p.add("box", "white", (0, 0, 1.01), (1.7, 0.75, 0.03))
    p.add("box", "brick", (0, 0.37, 0.7), (0.5, 0.02, 0.62))
    p.add("box", "gold", (0, 0.39, 0.75), (0.06, 0.01, 0.34))
    p.add("box", "gold", (0, 0.39, 0.85), (0.22, 0.01, 0.06))
    for x in (-0.6, 0.6):
        p.add("cyl", "gold", (x, 0, 1.06), (0.12, 0.12, 0.04), seg=8)
        p.add("cyl", "cream", (x, 0, 1.2), (0.06, 0.06, 0.26), seg=6)
        p.add("cone", "lamp_glow", (x, 0, 1.37), (0.04, 0.04, 0.08), seg=6)
    p.build()


@_kit
def lectern():
    p = Part("lectern")
    p.add("box", "wood_dark", (0, 0, 0.55), (0.12, 0.12, 1.1))
    p.add("box", "wood_dark", (0, 0, 0.04), (0.5, 0.4, 0.08))
    p.add("box", "wood", (0, 0.02, 1.15), (0.55, 0.42, 0.06), rot=(0.35, 0, 0))
    p.add("box", "paper", (0, 0.04, 1.19), (0.4, 0.3, 0.03), rot=(0.35, 0, 0))
    p.build()


@_kit
def bench():
    """Waiting-room bench 1.8 m with a backrest, seat facing +Y."""
    p = Part("bench")
    for y in (-0.12, 0.0, 0.12):
        p.add("box", "wood_light", (0, y, 0.45), (1.8, 0.11, 0.04))
    for z in (0.65, 0.85):
        p.add("box", "wood_light", (0, -0.22, z), (1.8, 0.03, 0.12))
    for x in (-0.8, 0.8):
        p.add("box", "metal", (x, -0.02, 0.23), (0.05, 0.4, 0.45))
        p.add("box", "metal", (x, -0.22, 0.6), (0.05, 0.04, 0.9))
    p.build()


@_kit
def trunk():
    p = Part("trunk")
    p.add("box", "brick", (0, 0, 0.25), (0.9, 0.5, 0.5))
    p.add("cyl", "brick", (0, 0, 0.5), (0.5, 0.88, 0.2), rot=(0, math.pi / 2, 0), seg=8)
    for x in (-0.3, 0.3):
        p.add("box", "wood_dark", (x, 0, 0.3), (0.08, 0.52, 0.62))
    p.add("box", "gold", (0, 0.26, 0.45), (0.1, 0.02, 0.1))
    p.build()


@_kit
def suitcase():
    p = Part("suitcase")
    p.add("box", "wood", (0, 0, 0.22), (0.6, 0.2, 0.44))
    p.add("box", "wood_dark", (0, 0, 0.22), (0.62, 0.21, 0.04))
    p.add("box", "charcoal", (0, 0, 0.47), (0.16, 0.04, 0.05))
    p.build()


@_kit
def coffin():
    """Pine coffin 2 m long along Y, lid slightly ajar."""
    p = Part("coffin")
    def taper(v):
        k = 1.0 + 0.25 * (v.y + 1.0) / 2.0 if v.y < 0.4 else 1.25 - 0.45 * (v.y - 0.4) / 0.6
        return Vector((v.x * k, v.y, v.z))
    p.add("box", "wood_light", (0, 0, 0.25), (0.5, 2.0, 0.45), deform=taper)
    p.add("box", "wood_pale", (0.06, 0.05, 0.5), (0.52, 2.0, 0.06), rot=(0, 0, 0.06), deform=taper)
    p.add("box", "wood_dark", (0, 0.45, 0.54), (0.05, 0.3, 0.01))
    p.add("box", "wood_dark", (0, 0.5, 0.54), (0.18, 0.05, 0.01))
    p.build()


@_kit
def workbench():
    p = Part("workbench")
    p.add("box", "wood_light", (0, 0, 0.88), (2.0, 0.75, 0.08))
    for x in (-0.9, 0.9):
        for y in (-0.3, 0.3):
            p.add("box", "wood_dark", (x, y, 0.42), (0.09, 0.09, 0.84))
    p.add("box", "wood", (0, 0, 0.2), (1.9, 0.6, 0.04))
    p.add("box", "metal", (-0.5, 0.05, 0.94), (0.55, 0.12, 0.01), rot=(0, 0, 0.2))
    p.add("box", "wood_dark", (-0.25, 0.08, 0.95), (0.14, 0.04, 0.04), rot=(0, 0, 0.2))
    p.add("box", "wood_dark", (0.4, -0.1, 0.96), (0.04, 0.3, 0.04))
    p.add("box", "metal", (0.4, 0.06, 0.97), (0.14, 0.05, 0.05))
    p.add("box", "wood_pale", (0.6, 0.15, 0.94), (0.7, 0.2, 0.04), rot=(0, 0, -0.1))
    p.build()


@_kit
def plank_stack():
    p = Part("plank_stack")
    rnd = random.Random(4)
    for i in range(6):
        p.add("box", rnd.choice(["wood_pale", "wood_light"]), (rnd.uniform(-0.05, 0.05), 0, 0.04 + i * 0.07), (0.3, 2.2, 0.06), rot=(0, 0, rnd.uniform(-0.04, 0.04)))
    p.build()


@_kit
def hay_bale():
    p = Part("hay_bale")
    p.add("box", "hay", (0, 0, 0.23), (1.0, 0.5, 0.46))
    for x in (-0.25, 0.25):
        p.add("box", "wood_dark", (x, 0, 0.23), (0.02, 0.52, 0.48))
    p.add("box", "hay", (0.1, 0.05, 0.47), (0.6, 0.3, 0.04), rot=(0, 0, 0.3))
    p.build()


@_kit
def stall():
    """Horse stall divider 2.6 m deep along Y with a front post and half gate."""
    p = Part("stall")
    for z in (0.3, 0.6, 0.9, 1.2):
        p.add("box", "wood", (0, 0, z), (0.08, 2.6, 0.28))
    p.add("box", "wood_dark", (0, 1.3, 0.8), (0.16, 0.16, 1.6))
    p.add("box", "wood_dark", (0, -1.3, 0.8), (0.16, 0.16, 1.6))
    p.add("box", "wood_light", (0, 0, 1.38), (0.12, 2.7, 0.08))
    p.build()


@_kit
def saddle_stand():
    p = Part("saddle_stand")
    for x in (-0.35, 0.35):
        p.add("box", "wood_dark", (x, 0, 0.45), (0.08, 0.4, 0.9))
    p.add("box", "wood", (0, 0, 0.85), (0.8, 0.1, 0.1))
    p.add("cyl", "wood_dark", (0, 0, 0.95), (0.7, 0.5, 0.2), rot=(0, math.pi / 2, 0), seg=8, taper=0.8)
    p.add("box", "brick", (0, 0, 0.82), (0.5, 0.56, 0.04))
    p.add("cyl", "ochre", (0.32, 0.05, 1.06), (0.08, 0.08, 0.14), seg=6)
    p.build()


@_kit
def horse():
    """Compact ranch horse with shaped sections, a cream blaze and a low, planted stance."""
    p = Part("horse")

    def loft(sections, materials, angles=range(0, 360, 45), blaze_spans=()):
        """Join elliptical sections. Section entries are (center, width radius, depth radius)."""
        centers = [Vector(s[0]) for s in sections]
        angles = [math.radians(a) for a in angles]
        rings = []
        side = Vector((1, 0, 0))
        for i, (_, width, depth) in enumerate(sections):
            axis = centers[min(i + 1, len(centers) - 1)] - centers[max(i - 1, 0)]
            up = side.cross(axis).normalized()
            center = centers[i]
            rings.append([p.bm.verts.new(center + side * (width * math.cos(a)) + up * (depth * math.sin(a)))
                          for a in angles])

        def face(vertices, material):
            if material not in p.mats:
                p.mats.append(material)
            f = p.bm.faces.new(vertices)
            f.material_index = p.mats.index(material)
            return f

        faces = [face(rings[0], materials[0])]
        for span, (a, b) in enumerate(zip(rings, rings[1:])):
            for i in range(len(angles)):
                j = (i + 1) % len(angles)
                material = "cream" if span in blaze_spans and i in (2, 3) else materials[span]
                faces.append(face([a[j], a[i], b[i], b[j]], material))
        faces.append(face(list(reversed(rings[-1])), materials[-1]))
        bmesh.ops.recalc_face_normals(p.bm, faces=faces)

    # Hull, muscular shoulder and neck. The low-poly planes follow the animal's contour.
    loft([((0, -0.83, 0.99), 0.10, 0.17), ((0, -0.66, 1.02), 0.34, 0.34),
          ((0, -0.28, 1.01), 0.38, 0.36), ((0, 0.23, 1.05), 0.36, 0.33),
          ((0, 0.53, 1.12), 0.31, 0.31), ((0, 0.63, 1.16), 0.19, 0.22)], ["coat"] * 5)
    loft([((0, 0.39, 1.04), 0.18, 0.16), ((0, 0.45, 1.30), 0.25, 0.265),
          ((0, 0.56, 1.54), 0.22, 0.245), ((0, 0.65, 1.77), 0.17, 0.192),
          ((0, 0.73, 1.89), 0.13, 0.13)], ["coat"] * 4)

    # Face slopes down from the poll into a broad soft muzzle.
    loft([((0, 0.57, 1.86), 0.123, 0.119), ((0, 0.76, 1.86), 0.223, 0.177),
          ((0, 0.93, 1.76), 0.196, 0.157), ((0, 1.08, 1.64), 0.167, 0.145),
          ((0, 1.19, 1.59), 0.174, 0.133), ((0, 1.29, 1.57), 0.139, 0.101)],
         ["coat", "coat", "coat", "leather", "leather"],
         angles=(0, 40, 73, 90, 107, 140, 180, 225, 270, 315), blaze_spans=(1, 2))

    # Off-center forelock and a swept mane following the crest of the neck.
    loft([((0.045, 0.17, 1.38), 0.035, 0.043), ((0.035, 0.25, 1.56), 0.111, 0.087),
          ((0.02, 0.37, 1.76), 0.109, 0.105), ((0, 0.56, 1.94), 0.137, 0.101),
          ((-0.037, 0.73, 2.005), 0.122, 0.063), ((-0.062, 0.85, 1.97), 0.055, 0.034),
          ((-0.077, 0.91, 1.947), 0.011, 0.012)], ["mane"] * 6, angles=range(0, 360, 60))

    for side in (-1, 1):
        # Ears sit on the poll. A small dark inset gives them depth.
        x = side * 0.135
        loft([((x, 0.67, 1.95), 0.06, 0.060), ((x * 1.22, 0.65, 2.077), 0.056, 0.044),
              ((x * 1.40, 0.63, 2.185), 0.012, 0.015)], ["coat", "coat"], angles=range(0, 360, 60))
        p.add("sphere", "mane", (x * 1.22, 0.686, 2.074), (0.057, 0.019, 0.125), rot=(0, side * 0.17, 0))
        p.add("sphere", "eyes", (side * 0.193, 0.875, 1.838), (0.062, 0.088, 0.095), rot=(0, 0, -side * 0.34), sub=2)
        p.add("sphere", "cream", (side * 0.220, 0.891, 1.86), (0.016, 0.02, 0.02), sub=1)
        p.add("sphere", "eyes", (side * 0.125, 1.25, 1.653), (0.04, 0.032, 0.026), rot=(0, 0, -side * 0.4))

        # Stagger the legs slightly. Hocks and hooves read even at player-eye distance.
        for front in (False, True):
            x = side * (0.20 if front else 0.23)
            y = (0.44 if front else -0.61) + side * 0.055
            hock = y + (0.018 if front else -0.12)
            loft([((x, y, 0), 0.101, 0.111), ((x, y, 0.125), 0.092, 0.095),
                  ((x, hock, 0.43), 0.066, 0.071), ((x, y + 0.035, 0.69), 0.104, 0.105),
                  ((x * 0.88, y, 1.02), 0.132, 0.161)],
                 ["charcoal", "coat", "coat", "coat"], angles=range(0, 360, 60))

    loft([((0, -0.73, 1.22), 0.083, 0.091), ((0.016, -0.87, 1.11), 0.112, 0.108),
          ((0.036, -0.96, 0.87), 0.104, 0.098), ((0.062, -1.01, 0.57), 0.08, 0.077),
          ((0.098, -1.09, 0.39), 0.02, 0.032)], ["mane"] * 4, angles=range(0, 360, 60))
    p.build()


@_kit
def barber_chair():
    p = Part("barber_chair")
    p.add("cyl", "metal", (0, 0, 0.2), (0.4, 0.4, 0.4), seg=8, taper=0.5)
    p.add("box", "brick", (0, 0, 0.5), (0.6, 0.6, 0.14))
    p.add("box", "brick", (0, -0.3, 0.95), (0.6, 0.12, 0.8), rot=(-0.2, 0, 0))
    for x in (-0.33, 0.33):
        p.add("box", "wood_dark", (x, 0.02, 0.72), (0.08, 0.55, 0.06))
    p.add("box", "metal", (0, 0.45, 0.3), (0.4, 0.1, 0.04), rot=(0.6, 0, 0))
    p.build()


@_kit
def mirror():
    """Wall mirror 0.7 x 1.0 m (back at y = 0)."""
    p = Part("mirror")
    p.add("box", "gold", (0, 0.02, 1.6), (0.7, 0.04, 1.0))
    p.add("box", "water", (0, 0.045, 1.6), (0.58, 0.01, 0.88))
    p.add("box", "white", (0.12, 0.052, 1.75), (0.08, 0.005, 0.4), rot=(0, 0.5, 0))
    p.build()


@_kit
def washbasin():
    p = Part("washbasin")
    p.add("box", "wood", (0, 0, 0.4), (0.7, 0.45, 0.8))
    p.add("cyl", "white", (0, 0, 0.86), (0.5, 0.36, 0.12), seg=10, taper=1.2)
    p.add("cyl", "water", (0, 0, 0.9), (0.44, 0.3, 0.02), seg=10)
    p.add("cyl", "white", (0.22, -0.12, 1.0), (0.12, 0.12, 0.26), seg=8)
    p.build()


# stove: moved to tools/forge/families/stove.py (pot-belly stove redone, owner playtest 1)


@_kit
def printing_press():
    """Flatbed hand press (the Gazette): oak bed on a cabinet, iron frame and platen, side flywheel,
    a fresh sheet on the feed board. About 1.6 x 0.9 x 1.75 m, front = +Y (the operator's side)."""
    p = Part("printing_press")
    p.add("box", "wood_dark", (0, 0, 0.36), (1.5, 0.85, 0.72))
    for x in (-0.7, 0.7):
        for y in (-0.38, 0.38):
            p.add("box", "wood", (x, y, 0.06), (0.14, 0.14, 0.12))
    p.add("box", "wood", (0, 0, 0.75), (1.6, 0.9, 0.06))                       # bed
    p.add("box", "iron", (-0.1, 0, 0.8), (0.9, 0.62, 0.05), bevel=-1)           # type forme
    for x in (-0.62, 0.42):                                                     # frame uprights
        p.add("box", "iron", (x, 0, 1.2), (0.12, 0.7, 0.85))
    p.add("box", "iron", (-0.1, 0, 1.66), (1.2, 0.72, 0.16))                    # head
    p.add("cyl", "iron", (-0.1, 0, 1.42), (0.12, 0.12, 0.34), seg=8)            # screw
    p.add("box", "iron", (-0.1, 0, 1.2), (0.86, 0.6, 0.1))                      # platen
    p.add("box", "metal", (-0.1, 0.38, 1.47), (0.06, 0.5, 0.06), rot=(0, 0, 0.6), bevel=-1)  # bar
    p.add("cyl", "iron", (0.82, 0, 1.05), (0.9, 0.9, 0.07), seg=12, rot=(0, math.pi / 2, 0))  # flywheel
    p.add("cyl", "metal", (0.82, 0, 1.05), (0.82, 0.82, 0.08), seg=12, rot=(0, math.pi / 2, 0))
    for k in range(4):
        p.add("box", "iron", (0.85, 0, 1.05), (0.05, 0.8, 0.06), rot=(k * math.pi / 4, 0, 0), bevel=-1)
    p.add("cyl", "iron", (0.62, 0, 1.05), (0.12, 0.12, 0.42), seg=8, rot=(0, math.pi / 2, 0))   # axle
    p.add("box", "wood_light", (-0.1, 0.62, 0.78), (0.9, 0.42, 0.04), rot=(-0.2, 0, 0))        # feed board
    p.add("box", "paper", (-0.1, 0.64, 0.81), (0.62, 0.36, 0.01), rot=(-0.2, 0, 0), bevel=-1)
    for i in range(4):
        p.add("box", "charcoal", (-0.1, 0.56 + i * 0.06, 0.835 - i * 0.012), (0.5 if i else 0.56, 0.02, 0.004), rot=(-0.2, 0, 0), bevel=-1)
    p.add("box", "paper", (-0.1, -0.5, 0.95), (0.6, 0.02, 0.4), rot=(0.25, 0, 0), bevel=-1)   # printed sheet out the back
    p.build()


@_kit
def newspaper():
    """Folded copy of the Gazette lying flat (about 0.42 x 0.3 m): masthead, photo, columns."""
    p = Part("newspaper")
    p.add("box", "paper", (0, 0, 0.006), (0.42, 0.3, 0.012), bevel=-1)
    p.add("box", "cream", (0.01, -0.01, 0.016), (0.4, 0.28, 0.006), rot=(0, 0, 0.04), bevel=-1)
    p.add("box", "charcoal", (0.01, 0.09, 0.021), (0.32, 0.05, 0.003), rot=(0, 0, 0.04), bevel=-1)
    p.add("box", "wood_pale", (-0.08, -0.03, 0.021), (0.14, 0.11, 0.003), rot=(0, 0, 0.04), bevel=-1)
    for i in range(4):
        p.add("box", "charcoal", (0.1, 0.02 - i * 0.03, 0.021), (0.14, 0.012, 0.003), rot=(0, 0, 0.04), bevel=-1)
    p.build()


@_kit
def timetable_board():
    """Station timetable: dark slate in a plank frame, 1.3 x 1.25 m, hung with its back at y = 0,
    bottom at z = 0. The times are Label3D text drawn by the game in front of the slate."""
    p = Part("timetable_board")
    p.add("box", "charcoal", (0, 0.03, 0.62), (1.2, 0.04, 1.15), bevel=-1)
    for z in (0.02, 1.22):
        p.add("box", "wood", (0, 0.05, z), (1.34, 0.07, 0.09), bevel=-1)
    for x in (-0.63, 0.63):
        p.add("box", "wood", (x, 0.05, 0.62), (0.09, 0.07, 1.3), bevel=-1)
    p.add("box", "wood_dark", (0, 0.06, 1.02), (1.1, 0.02, 0.03), bevel=-1)
    p.build()


@_kit
def news_board():
    """Wall board of pinned clippings, 1.0 x 0.7 m; back face at y = 0, origin at the bottom centre."""
    p = Part("news_board")
    rnd = random.Random(7)
    p.add("box", "wood_dark", (0, 0.015, 0.35), (1.0, 0.03, 0.7))
    p.add("box", "rock", (0, 0.032, 0.35), (0.9, 0.01, 0.6), bevel=-1)
    for i, (x, z) in enumerate(((-0.28, 0.48), (0.08, 0.5), (0.32, 0.4), (-0.22, 0.2), (0.16, 0.18))):
        w, h, r = rnd.uniform(0.18, 0.26), rnd.uniform(0.18, 0.28), rnd.uniform(-0.15, 0.15)
        p.add("box", "paper" if i % 2 else "cream", (x, 0.042, z), (w, 0.006, h), rot=(0, r, 0), bevel=-1)
        p.add("box", "charcoal", (x, 0.047, z + h * 0.3), (w * 0.7, 0.004, 0.03), rot=(0, r, 0), bevel=-1)
        p.add("cyl", "brick", (x, 0.05, z + h / 2 - 0.02), (0.02, 0.02, 0.01), seg=6, rot=(math.pi / 2, 0, 0))
    p.build()


@_kit
def stall_front():
    """Front of a horse box, 2.5 m wide along X: corner posts, plank lower half, a Dutch half door
    with a Z brace in the middle, an open top with a rail at 2.4 m. Front = +Y (the aisle)."""
    p = Part("stall_front")
    for x in (-1.22, 1.22):
        p.add("box", "wood", (x, 0, 1.25), (0.14, 0.14, 2.5))
    p.add("box", "wood_dark", (0, 0, 2.42), (2.5, 0.14, 0.14))
    for x0, x1 in ((-1.15, -0.62), (0.62, 1.15)):
        n = 3
        for i in range(n):
            w = (x1 - x0) / n
            p.add("box", "wood_light" if i % 2 else "wood", (x0 + w * (i + 0.5), 0, 0.68), (w - 0.015, 0.06, 1.3), bevel=-1)
    for z in (0.15, 1.28):
        p.add("box", "wood_dark", (0, 0.04, z), (2.3, 0.05, 0.1), bevel=-1)
    for i in range(4):
        p.add("box", "wood_pale" if i % 2 else "wood_light", (-0.45 + i * 0.3, 0.02, 0.72), (0.28, 0.05, 1.24), bevel=-1)
    p.add("box", "wood_dark", (0, 0.06, 0.72), (1.35, 0.04, 0.1), rot=(0, -0.72, 0), bevel=-1)
    for z in (0.3, 1.1):
        p.add("box", "iron", (-0.62, 0.06, z), (0.16, 0.03, 0.05), bevel=-1)
    p.add("box", "iron", (0.55, 0.07, 0.95), (0.05, 0.03, 0.12), bevel=-1)
    p.build()


@_kit
def bucket():
    p = Part("bucket")
    p.add("cyl", "metal", (0, 0, 0.17), (0.34, 0.34, 0.34), seg=10, taper=1.18)
    p.add("cyl", "water", (0, 0, 0.3), (0.34, 0.34, 0.02), seg=10)
    p.add("box", "iron", (0, 0, 0.42), (0.4, 0.02, 0.02), bevel=-1)
    p.build()


@_kit
def pitchfork():
    """Leaning against a wall: lies along +Z (Godot tilts it), tines at the bottom, 1.5 m."""
    p = Part("pitchfork")
    p.add("cyl", "wood_light", (0, 0, 0.85), (0.04, 0.04, 1.2), seg=6)
    p.add("box", "iron", (0, 0, 0.26), (0.26, 0.03, 0.04), bevel=-1)
    for x in (-0.11, -0.037, 0.037, 0.11):
        p.add("box", "iron", (x, 0, 0.13), (0.018, 0.018, 0.26), bevel=-1)
    p.build()


@_kit
def lasso():
    """Coiled rope hung on a wall: back face at y = 0, origin at the bottom of the coil."""
    p = Part("lasso")
    for r, dz in ((0.2, 0.0), (0.17, 0.02), (0.22, -0.02)):
        for k in range(10):
            a = k * math.tau / 10
            p.add("box", "hay", (r * math.cos(a), 0.05, 0.25 + dz + r * math.sin(a)), (0.045, 0.045, 0.14), rot=(0, -a, 0), bevel=-1)
    p.add("box", "iron", (0, 0.02, 0.47), (0.04, 0.04, 0.08), bevel=-1)
    p.build()


@_kit
def horseshoe():
    """Horseshoe nailed on a wall, open end up for luck: back face at y = 0."""
    p = Part("horseshoe")
    for k in range(7):
        a = math.pi * (0.1 + 0.8 * k / 6) + math.pi
        p.add("box", "iron", (0.12 * math.cos(a), 0.015, 0.15 - 0.12 * math.sin(a)), (0.07, 0.03, 0.045), rot=(0, a + math.pi / 2, 0), bevel=-1)
    p.build()


@_kit
def candle_stand():
    p = Part("candle_stand")
    p.add("cyl", "gold", (0, 0, 0.03), (0.35, 0.35, 0.06), seg=8)
    p.add("cyl", "gold", (0, 0, 0.75), (0.05, 0.05, 1.45), seg=6)
    p.add("cyl", "gold", (0, 0, 1.5), (0.16, 0.16, 0.04), seg=8)
    p.add("cyl", "cream", (0, 0, 1.63), (0.07, 0.07, 0.22), seg=6)
    p.add("cone", "lamp_glow", (0, 0, 1.78), (0.05, 0.05, 0.08), seg=6)
    p.build()


@_kit
def hat_rack():
    p = Part("hat_rack")
    p.add("cyl", "wood_dark", (0, 0, 0.9), (0.06, 0.06, 1.8), seg=6)
    p.add("cyl", "wood_dark", (0, 0, 0.03), (0.5, 0.5, 0.06), seg=8)
    for i in range(4):
        a = i * math.pi / 2
        p.add("cyl", "wood", (math.cos(a) * 0.12, math.sin(a) * 0.12, 1.7), (0.03, 0.03, 0.26), rot=(math.sin(a) * 0.8, -math.cos(a) * 0.8, 0), seg=5)
    p.build()


@_kit
def anvil():
    p = Part("anvil")
    p.add("cyl", "wood_dark", (0, 0, 0.3), (0.5, 0.5, 0.6), seg=8)
    p.add("box", "metal", (0, 0, 0.68), (0.25, 0.3, 0.16))
    p.add("box", "metal", (0, 0, 0.82), (0.3, 0.55, 0.12))
    p.add("cone", "metal", (0, 0.42, 0.82), (0.2, 0.25, 0.3), rot=(-math.pi / 2, 0, 0), seg=4)
    p.build()


# ---------------------------------------------------------------- first person
_ARM = [(-0.03, 0.085, 0.075), (0.05, 0.112, 0.095), (0.14, 0.128, 0.104), (0.24, 0.112, 0.088),
        (0.33, 0.082, 0.062), (0.40, 0.061, 0.046), (0.43, 0.066, 0.05)]


def _arm_r(y):
    """Half width (X) and half depth (Z) of the forearm at y (linear between the _ARM rings)."""
    for (y0, w0, d0), (y1, w1, d1) in zip(_ARM, _ARM[1:]):
        if y <= y1:
            t = max(0.0, (y - y0) / (y1 - y0))
            return w0 + (w1 - w0) * t, d0 + (d1 - d0) * t
    return _ARM[-1][1], _ARM[-1][2]


def _vein(p, pts, r=0.0085):
    """A raised vein on the forearm: pts = [(y, angle around the arm), ...] (pi/2 = top, pi = inner side)."""
    sec = []
    for i, (y, a) in enumerate(pts):
        w, d = _arm_r(y)
        k = 1.0 + 0.02
        c = (w * k * math.cos(a), y, d * k * math.sin(a))
        rr = r * 1.35 * (0.45 if i in (0, len(pts) - 1) else 1.0)
        sec.append((c, rr, rr * 0.8))
    p.loft("skin_vein", sec, seg=4, side=(0, 0, 1) if abs(math.cos(pts[0][1])) < 0.7 else (1, 0, 0))


@asset(budget=3000)
def ride_arm():
    """The rider's right forearm, gripping the reins (owner request 2026-12-14: the "huge veiny forearm while
    driving" meme, shown at a gallop). First-person only: elbow at the origin, the arm runs along +Y (front),
    knuckles up (+Z), the fist around y = 0.49 with the reins through it. Held by scripts/player/ride_arm.gd."""
    p = Part("ride_arm")
    p.loft("skin", [((0, y, 0), w, d) for y, w, d in _ARM], seg=10)
    # the muscles: a big brachioradialis ridge on top, the flexor mass on the inner side
    p.loft("skin", [((-0.02, 0.0, 0.03), 0.04, 0.03), ((-0.035, 0.1, 0.062), 0.07, 0.055),
                    ((-0.03, 0.2, 0.05), 0.06, 0.045), ((-0.015, 0.31, 0.03), 0.03, 0.02)], seg=8)
    p.loft("skin_shade", [((-0.06, 0.02, -0.01), 0.035, 0.04), ((-0.085, 0.12, -0.005), 0.05, 0.06),
                          ((-0.065, 0.24, 0.0), 0.04, 0.045), ((-0.035, 0.33, 0.0), 0.02, 0.02)], seg=8)
    p.loft("skin", [((0.05, 0.03, 0.02), 0.03, 0.03), ((0.075, 0.12, 0.03), 0.05, 0.05),
                    ((0.06, 0.22, 0.02), 0.035, 0.04), ((0.03, 0.31, 0.01), 0.02, 0.02)], seg=8)
    # the veins: a main cord snaking up the top, branches across, a fork over the wrist
    _vein(p, [(0.0, 1.35), (0.07, 1.55), (0.13, 1.4), (0.2, 1.65), (0.27, 1.5), (0.34, 1.7), (0.4, 1.6)], 0.011)
    _vein(p, [(0.02, 2.05), (0.09, 2.25), (0.16, 2.1), (0.23, 2.35), (0.3, 2.2), (0.37, 2.4)], 0.01)
    _vein(p, [(0.13, 1.42), (0.17, 1.75), (0.2, 2.05), (0.24, 2.33)], 0.008)
    _vein(p, [(0.04, 1.0), (0.1, 1.15), (0.16, 1.02), (0.22, 1.2), (0.29, 1.12)], 0.009)
    _vein(p, [(0.27, 1.5), (0.31, 1.25), (0.36, 1.15)], 0.007)
    _vein(p, [(0.06, 2.6), (0.13, 2.75), (0.21, 2.6), (0.28, 2.8)], 0.008)
    # the rolled shirt sleeve at the elbow
    p.loft("shirt", [((0, -0.16, 0), 0.13, 0.115), ((0, -0.04, 0), 0.135, 0.12), ((0, -0.01, 0), 0.125, 0.11)], seg=10)
    p.loft("shirt", [((0, -0.07, 0), 0.142, 0.128), ((0, -0.03, 0), 0.142, 0.128)], seg=10)
    # the fist, knuckles up, palm down
    p.add("box", "skin", (0.0, 0.485, 0.01), (0.13, 0.11, 0.1))
    for i, x in enumerate((-0.045, -0.015, 0.015, 0.045)):
        dy = (0.0, 0.006, 0.004, -0.004)[i]
        p.add("box", "skin", (x, 0.548 + dy, -0.005), (0.029, 0.05, 0.088))  # curled fingers
        p.add("box", "skin_shade", (x, 0.528 + dy, 0.058), (0.026, 0.03, 0.016))  # knuckle bumps
    p.loft("skin", [((-0.065, 0.44, 0.0), 0.026, 0.026), ((-0.075, 0.49, 0.025), 0.022, 0.022),
                    ((-0.05, 0.535, 0.04), 0.019, 0.017), ((-0.025, 0.55, 0.04), 0.015, 0.013)], seg=6)  # thumb over
    for x0, x1 in ((-0.03, -0.01), (0.02, 0.035)):
        p.loft("skin_vein", [((x0, 0.44, 0.057), 0.004, 0.003), ((x0 + 0.005, 0.47, 0.064), 0.007, 0.005),
                             ((x1, 0.51, 0.064), 0.004, 0.003)], seg=4, side=(1, 0, 0))
    # the reins through the fist, falling away forward to the bit on both sides
    p.add("box", "leather", (-0.01, 0.55, -0.03), (0.24, 0.022, 0.014), bevel=-1)
    p.loft("leather", [((-0.12, 0.55, -0.03), 0.012, 0.005), ((-0.17, 0.62, -0.12), 0.012, 0.005),
                       ((-0.2, 0.78, -0.28), 0.012, 0.005), ((-0.22, 1.05, -0.42), 0.012, 0.005)], seg=4)
    p.loft("leather", [((0.11, 0.55, -0.03), 0.012, 0.005), ((0.15, 0.63, -0.13), 0.012, 0.005),
                       ((0.17, 0.8, -0.3), 0.012, 0.005), ((0.16, 1.05, -0.44), 0.012, 0.005)], seg=4)
    p.build()


run()
