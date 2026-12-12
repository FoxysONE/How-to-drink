"""The Great Centennial Fair (slice 8): temporary dressing for Dusty Spur, placed by scripts/world/fair.gd.

fair_stall: market stall with a striped red and cream canvas roof and a front counter.
fair_podium: the Governor's little stage, draped in red, cream and blue, with steps.
fair_cake: the Centennial cake, three tiers with a candle and a tiny locomotive on top (the crash target).
fair_poster_board: a post with a framed blank board (Label3D text goes on its front, 1.55 m high).
Front = Blender +Y (Godot -Z). Origin: ground, centre.
"""
from core import PALETTE, Part, asset

PALETTE.update({
    "fair_red": "B0402E", "fair_cream": "EBDDBE", "fair_blue": "4F6178", "fair_wood": "8A6340",
    "fair_wood_d": "6B4A30", "fair_icing": "F4ECDD", "fair_pink": "D98C8C", "fair_gold": "C8892E",
})


@asset(family="building_kit", budget=900)
def fair_stall():
    """2.4 x 1.4 stall, counter 1.0 high, canvas roof at 2.4 m."""
    p = Part("fair_stall")
    for x in (-1.1, 1.1):
        for y in (-0.6, 0.6):
            p.add("box", "fair_wood_d", (x, y, 1.25), (0.09, 0.09, 2.5))
    p.add("box", "fair_wood", (0, 0.6, 0.5), (2.3, 0.12, 1.0))  # counter front
    p.add("box", "fair_wood_d", (0, 0.55, 1.03), (2.45, 0.42, 0.06))  # counter top
    p.add("box", "fair_red", (0, 0.67, 0.55), (2.0, 0.02, 0.55))  # front banner (blank, Label3D)
    for i in range(6):  # striped canvas, sloping to the front
        x = -1.05 + i * 0.42
        p.add("box", "fair_red" if i % 2 == 0 else "fair_cream", (x, 0.0, 2.55), (0.42, 1.6, 0.05), rot=(0.22, 0, 0))
    for i in range(8):  # scalloped valance
        x = -1.12 + i * 0.32
        p.add("prism", "fair_cream" if i % 2 else "fair_red", (x, 0.83, 2.33), (1, 0.03, 1),
              profile=[(-0.16, 0.0), (0.16, 0.0), (0.0, -0.18)])
    p.build()


@asset(family="building_kit", budget=700)
def fair_podium():
    """2.2 x 1.6 stage, 0.55 high, steps at the back (-Y)."""
    p = Part("fair_podium")
    p.add("box", "fair_wood", (0, 0, 0.5), (2.2, 1.6, 0.1))
    p.add("box", "fair_wood_d", (0, 0, 0.23), (2.1, 1.5, 0.45))
    for i, m in enumerate(("fair_red", "fair_cream", "fair_blue")):  # tricolour drape on the front
        p.add("box", m, (0, 0.81, 0.42 - i * 0.13), (2.2, 0.03, 0.13))
    for i, z in enumerate((0.36, 0.18)):  # two steps down the back
        p.add("box", "fair_wood", (0, -0.95 - i * 0.3, z / 2), (0.9, 0.3, z))
    p.add("box", "fair_wood_d", (0.0, 0.35, 0.95), (0.5, 0.35, 0.8))  # lectern
    p.add("box", "fair_red", (0.0, 0.53, 0.98), (0.4, 0.02, 0.5))
    p.build()


@asset(family="building_kit", budget=700)
def fair_cake():
    """The Centennial cake: 1.6 m wide, 1.5 m high, a gold locomotive on top."""
    p = Part("fair_cake")
    p.add("box", "fair_wood", (0, 0, 0.12), (1.9, 1.9, 0.24))  # table top
    for r, z, h in ((0.8, 0.24, 0.42), (0.58, 0.66, 0.36), (0.36, 1.02, 0.3)):
        p.add("cyl", "fair_icing", (0, 0, z + h / 2), (r * 2, r * 2, h), seg=10)
        p.add("cyl", "fair_pink", (0, 0, z + h - 0.03), (r * 2 + 0.06, r * 2 + 0.06, 0.06), seg=10)
    p.add("box", "fair_gold", (0, 0, 1.42), (0.34, 0.16, 0.14))
    p.add("cyl", "fair_gold", (0.12, 0, 1.53), (0.06, 0.06, 0.12), seg=6)
    p.add("cyl", "fair_red", (-0.25, 0.2, 1.42), (0.04, 0.04, 0.2), seg=6)  # candle
    p.build()


@asset(family="building_kit", budget=300)
def fair_poster_board():
    """Framed board 0.9 x 1.2 on a post, board centre at 1.55 m, front face at y = +0.04."""
    p = Part("fair_poster_board")
    p.add("box", "fair_wood_d", (0, -0.05, 1.0), (0.1, 0.1, 2.0))
    p.add("box", "fair_wood", (0, 0.0, 1.55), (1.0, 0.06, 1.3))
    p.add("box", "fair_cream", (0, 0.035, 1.55), (0.86, 0.02, 1.16))
    p.add("box", "fair_red", (0, 0.045, 2.05), (0.86, 0.02, 0.16))
    p.build()
