"""Saloon v2 kit: bar, back bar, furniture, lighting, storage and service equipment.

Chamfered edges (bevel=) everywhere so nothing reads as a raw cube; wood uses the palette keys that
Godot paints with the GPT plank textures (wood, wood_dark, wood_light, wood_pale).
Front = +Y (Godot -Z). Wall pieces: back face at y = 0, extending towards +Y.
"""
import math, random
from mathutils import Vector
from core import Part, asset, empty


# ------------------------------------------------------------------ bar
@asset(family="saloon", budget=2500)
def bar_counter():
    """3 m bar segment, customer side +Y, bartender side -Y. Top at 1.1 m, depth 0.8 m.
    Raised panels on the customer side, brass foot rail on brackets, a shelf behind."""
    p = Part("bar_counter")
    p.add("box", "wood_dark", (0, 0, 0.52), (3.0, 0.62, 1.0), bevel=0.02)
    p.add("box", "wood", (0, 0.05, 1.06), (3.04, 0.82, 0.08), bevel=0.025)  # top
    p.add("box", "wood_dark", (0, 0.33, 0.06), (3.02, 0.06, 0.12), bevel=0.01)  # kick plate
    for i in range(4):  # raised panels
        x = -1.125 + i * 0.75
        p.add("box", "wood", (x, 0.315, 0.56), (0.62, 0.03, 0.72), bevel=0.02)
        p.add("box", "wood_light", (x, 0.33, 0.56), (0.46, 0.02, 0.54), bevel=0.012)
    for i in range(5):  # pilasters
        x = -1.5 + i * 0.75
        p.add("box", "wood_dark", (x, 0.33, 0.56), (0.08, 0.06, 0.92), bevel=0.012)
    p.add("box", "wood_dark", (0, 0.335, 0.97), (3.02, 0.07, 0.08), bevel=0.012)  # cornice under the top
    p.add("cyl", "brass", (0, 0.5, 0.18), (0.05, 0.05, 3.0), rot=(0, math.pi / 2, 0), seg=8)
    for x in (-1.35, 0.0, 1.35):
        p.add("box", "brass", (x, 0.42, 0.18), (0.03, 0.17, 0.03), bevel=0.006)
    p.add("box", "wood_light", (0, -0.33, 0.62), (2.9, 0.12, 0.04), bevel=0.008)  # bartender shelf
    p.build()


@asset(family="saloon", budget=900)
def bar_counter_end():
    """End cap for bar_counter: 0.8 m long return, same height (front +Y, length along X)."""
    p = Part("bar_counter_end")
    p.add("box", "wood_dark", (0, 0, 0.52), (0.62, 0.62, 1.0), bevel=0.02)
    p.add("box", "wood", (0, 0.05, 1.06), (0.7, 0.82, 0.08), bevel=0.025)
    p.add("box", "wood", (0.315, 0.0, 0.56), (0.03, 0.5, 0.72), bevel=0.02)
    p.add("box", "wood_light", (0.33, 0.0, 0.56), (0.02, 0.36, 0.54), bevel=0.012)
    p.add("box", "wood_dark", (0.33, 0.33, 0.56), (0.06, 0.08, 0.92), bevel=0.012)
    p.build()


@asset(family="saloon", budget=3000)
def back_bar():
    """3 m back bar against the wall (back at y = 0): cabinet with doors, counter, a framed mirror
    between two shelf towers, and a carved crown at 3.1 m. Bottles are added in Godot (slots at
    shelf heights 1.55, 2.0, 2.45 m on the towers, 1.0 m on the counter)."""
    p = Part("back_bar")
    p.add("box", "wood_dark", (0, 0.27, 0.45), (3.0, 0.5, 0.9), bevel=0.02)
    for i in range(4):
        x = -1.125 + i * 0.75
        p.add("box", "wood", (x, 0.52, 0.45), (0.66, 0.03, 0.74), bevel=0.015)
        p.add("cyl", "brass", (x + (0.24 if i % 2 else -0.24), 0.545, 0.5), (0.03, 0.03, 0.03), rot=(math.pi / 2, 0, 0), seg=6)
    p.add("box", "wood", (0, 0.28, 0.93), (3.06, 0.56, 0.06), bevel=0.015)  # counter top
    p.add("box", "wood_dark", (0, 0.03, 2.0), (3.0, 0.06, 2.1), bevel=0.01)  # back panel
    p.add("box", "mirror", (0, 0.07, 1.85), (1.3, 0.02, 1.2))
    p.add("box", "wood_light", (0, 0.08, 2.5), (1.46, 0.04, 0.1), bevel=0.012)  # mirror frame
    p.add("box", "wood_light", (0, 0.08, 1.2), (1.46, 0.04, 0.1), bevel=0.012)
    for x in (-0.73, 0.73):
        p.add("box", "wood_light", (x, 0.08, 1.85), (0.1, 0.04, 1.4), bevel=0.012)
    for x in (-1.2, 1.2):  # shelf towers
        for sx in (-0.33, 0.33):
            p.add("box", "wood", (x + sx, 0.17, 1.95), (0.05, 0.3, 2.0), bevel=0.01)
        for z in (1.5, 1.95, 2.4):
            p.add("box", "wood_light", (x, 0.17, z), (0.66, 0.3, 0.035), bevel=0.006)
    p.add("box", "wood_dark", (0, 0.2, 3.0), (3.1, 0.4, 0.14), bevel=0.02)  # crown
    p.add("prism", "wood", (0, 0.2, 3.07), (1, 0.3, 1),
          profile=[(-0.7, 0.0), (0.7, 0.0), (0.45, 0.22), (0.12, 0.3), (-0.12, 0.3), (-0.45, 0.22)], bevel=0.01)
    p.add("cyl", "gold", (0, 0.36, 3.2), (0.14, 0.14, 0.03), rot=(math.pi / 2, 0, 0), seg=8)
    p.build()


@asset(family="saloon", budget=1500)
def beer_tower():
    """Brass tap column with three handles, on the bar top (origin on the counter surface)."""
    p = Part("beer_tower")
    p.add("box", "brass", (0, 0, 0.015), (0.6, 0.16, 0.03), bevel=0.008)
    p.add("box", "iron", (0, 0.04, 0.03), (0.56, 0.12, 0.012))  # drip tray grid
    for x in (-0.2, 0.2):
        p.add("cyl", "brass", (x, -0.03, 0.22), (0.045, 0.045, 0.4), seg=8)
    p.add("cyl", "brass", (0, -0.03, 0.42), (0.05, 0.05, 0.5), rot=(0, math.pi / 2, 0), seg=8)
    for x in (-0.18, 0.0, 0.18):
        p.add("cyl", "brass", (x, 0.02, 0.4), (0.025, 0.025, 0.08), rot=(math.pi / 2, 0, 0), seg=6)
        p.add("cyl", "brass", (x, 0.06, 0.37), (0.018, 0.018, 0.06), seg=6)
        p.add("cyl", "wood_dark", (x, 0.0, 0.52), (0.028, 0.028, 0.16), seg=6, taper=1.4)
    p.build()


@asset(family="saloon", budget=1400)
def glass_rack():
    """Wall rack (back at y = 0) with two rows of hanging stemmed glasses, 1.2 m wide."""
    p = Part("glass_rack")
    p.add("box", "wood", (0, 0.12, 0.0), (1.2, 0.24, 0.05), bevel=0.01)
    for x in (-0.58, 0.58):
        p.add("box", "wood_dark", (x, 0.12, 0.12), (0.04, 0.24, 0.24), bevel=0.008)
    for row, y in enumerate((0.07, 0.17)):
        for i in range(6):
            x = -0.5 + i * 0.2 + row * 0.1 - 0.05
            p.add("cyl", "glass_clear", (x, y, -0.04), (0.05, 0.05, 0.004), seg=6)
            p.add("cyl", "glass_clear", (x, y, -0.08), (0.008, 0.008, 0.07), seg=4)
            p.add("cone", "glass_clear", (x, y, -0.15), (0.07, 0.07, 0.08), seg=6)  # bowl hangs open side down
    p.build()


@asset(family="saloon", budget=900)
def bar_sink():
    """Zinc wash basin on legs (0.9 x 0.6 m), the glass-washing station."""
    p = Part("bar_sink")
    p.add("box", "wood_dark", (0, 0, 0.42), (0.9, 0.6, 0.84), bevel=0.02)
    p.add("box", "metal", (0, 0, 0.87), (0.92, 0.62, 0.06), bevel=0.01)
    p.add("box", "water", (0, 0, 0.885), (0.74, 0.46, 0.04))
    p.add("cyl", "brass", (0.0, -0.26, 1.0), (0.03, 0.03, 0.22), seg=6)
    p.add("cyl", "brass", (0.0, -0.18, 1.1), (0.025, 0.025, 0.18), rot=(math.pi / 2, 0, 0), seg=6)
    p.add("box", "cream", (0.28, 0.15, 0.91), (0.25, 0.18, 0.015), rot=(0, 0, 0.4))
    p.build()


@asset(family="saloon", budget=1200)
def cash_register():
    """Ornate brass till (0.4 m), drawer towards -Y (bartender)."""
    p = Part("cash_register")
    p.add("box", "brass", (0, 0, 0.06), (0.4, 0.34, 0.12), bevel=0.012)
    p.add("prism", "brass", (0, 0.02, 0.12), (1, 0.28, 1),
          profile=[(-0.18, 0.0), (0.18, 0.0), (0.16, 0.14), (0.1, 0.2), (-0.1, 0.2), (-0.16, 0.14)], bevel=0.008)
    for i in range(3):
        for j in range(4):
            p.add("cyl", "cream", (-0.12 + j * 0.08, -0.13 + i * 0.03, 0.13 + i * 0.02), (0.025, 0.025, 0.015), seg=6)
    p.add("box", "cream", (0, 0.06, 0.3), (0.16, 0.02, 0.06), bevel=0.004)
    p.add("box", "wood_dark", (0, -0.17, 0.05), (0.36, 0.04, 0.08), bevel=0.008)
    p.build()


@asset(family="saloon", budget=1500)
def keg_rack():
    """Floor rack holding three horizontal kegs (1.8 m wide), the saloon's stock."""
    p = Part("keg_rack")
    for x in (-0.85, 0.85):
        p.add("box", "wood_dark", (x, 0, 0.25), (0.08, 0.6, 0.5), bevel=0.01)
    for y in (-0.22, 0.22):
        p.add("box", "wood", (0, y, 0.2), (1.8, 0.08, 0.08), bevel=0.01)
    for x in (-0.56, 0.0, 0.56):
        prof = [(0.17, -0.25), (0.21, -0.12), (0.22, 0.0), (0.21, 0.12), (0.17, 0.25)]
        p.add("lathe", "wood", (x, 0, 0.45), (1, 1, 1), rot=(math.pi / 2, 0, 0), profile=prof, seg=10)
        for z in (-0.17, 0.17):
            p.add("lathe", "iron", (x, z, 0.45), rot=(math.pi / 2, 0, 0),
                  profile=[(0.205, -0.015), (0.215, 0.0), (0.205, 0.015)], seg=10, cap=False)
        p.add("cyl", "brass", (x, 0.27, 0.42), (0.035, 0.035, 0.06), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


# ------------------------------------------------------------------ furniture
@asset(family="furniture", budget=900)
def table_round():
    """Round saloon table, 1 m diameter, pedestal foot."""
    p = Part("table_round")
    p.add("lathe", "wood_light", profile=[(0.5, 0.72), (0.52, 0.745), (0.5, 0.77)], seg=12)
    p.add("lathe", "wood_dark", profile=[(0.4, 0.69), (0.42, 0.72)], seg=12, cap=False)
    p.add("lathe", "wood_dark", profile=[(0, 0.02), (0.33, 0.02), (0.3, 0.07), (0.07, 0.12), (0.055, 0.6), (0.1, 0.7), (0, 0.7)], seg=8)
    p.build()


@asset(family="furniture", budget=900)
def table_square():
    """Square plank table 1.1 m with turned legs and a skirt."""
    p = Part("table_square")
    p.add("box", "wood_light", (0, 0, 0.75), (1.1, 1.1, 0.06), bevel=0.015)
    for i, x in enumerate((-0.36, -0.12, 0.12, 0.36)):
        p.add("box", "wood_pale", (x, 0, 0.782), (0.2, 1.06, 0.004))
    for y in (-0.47, 0.47):
        p.add("box", "wood_dark", (0, y, 0.67), (0.92, 0.04, 0.1), bevel=0.008)
        p.add("box", "wood_dark", (y, 0, 0.67), (0.04, 0.92, 0.1), bevel=0.008)
    for x in (-0.47, 0.47):
        for y in (-0.47, 0.47):
            p.add("lathe", "wood_dark", (x, y, 0), profile=[(0.035, 0), (0.045, 0.05), (0.03, 0.3), (0.042, 0.5), (0.035, 0.72)], seg=6)
    p.build()


@asset(family="furniture", budget=900)
def chair_saloon():
    """Spindle-back saloon chair, seat 0.46 m, back towards -Y."""
    p = Part("chair_saloon")
    p.add("box", "wood_light", (0, 0, 0.46), (0.46, 0.44, 0.05), bevel=0.012)
    for x in (-0.19, 0.19):
        for y in (-0.18, 0.18):
            p.add("cyl", "wood_dark", (x, y, 0.22), (0.045, 0.045, 0.44), seg=6, taper=0.8)
        p.add("cyl", "wood_dark", (x, -0.2, 0.72), (0.045, 0.045, 0.52), seg=6)
    p.add("box", "wood", (0, -0.2, 0.98), (0.48, 0.05, 0.08), bevel=0.012)
    for x in (-0.1, 0.0, 0.1):
        p.add("cyl", "wood", (x, -0.2, 0.72), (0.025, 0.025, 0.46), seg=5)
    for y in (-0.18, 0.18):
        p.add("cyl", "wood_dark", (0, y, 0.12), (0.025, 0.025, 0.38), rot=(0, math.pi / 2, 0), seg=5)
    p.build()


@asset(family="furniture", budget=700)
def stool_bar():
    """Tall bar stool 0.78 m with a round seat and a brass foot ring."""
    p = Part("stool_bar")
    p.add("lathe", "leather", profile=[(0, 0.76), (0.19, 0.76), (0.2, 0.79), (0.17, 0.82), (0, 0.825)], seg=10)
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        p.add("cyl", "wood_dark", (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.38), (0.04, 0.04, 0.77),
              rot=(math.sin(a) * 0.1, -math.cos(a) * 0.1, 0), seg=6)
    p.add("lathe", "brass", profile=[(0.16, 0.27), (0.175, 0.285), (0.16, 0.3)], seg=10, cap=False)
    p.build()


@asset(family="furniture", budget=1200)
def poker_table():
    """Octagonal poker table 1.3 m with green felt, chip trays and a pedestal."""
    p = Part("poker_table")
    p.add("cyl", "wood", (0, 0, 0.74), (1.34, 1.34, 0.07), seg=8, rot=(0, 0, math.pi / 8))
    p.add("cyl", "felt", (0, 0, 0.778), (1.12, 1.12, 0.01), seg=8, rot=(0, 0, math.pi / 8))
    p.add("lathe", "wood_dark", profile=[(0, 0.02), (0.38, 0.02), (0.35, 0.08), (0.09, 0.14), (0.08, 0.7), (0, 0.7)], seg=8)
    r = random.Random(3)
    for i in range(5):
        a = i * 2 * math.pi / 5
        for k in range(r.randint(2, 5)):
            p.add("cyl", r.choice(["cloth_red", "cream", "charcoal"]), (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.79 + k * 0.012),
                  (0.04, 0.04, 0.011), seg=6)
    p.add("box", "paper", (0.05, 0.0, 0.787), (0.07, 0.1, 0.006), rot=(0, 0, 0.3))
    p.build()


# ------------------------------------------------------------------ lighting & decor
@asset(family="decor", budget=1500)
def chandelier():
    """Wagon-wheel chandelier, 1.1 m across, six oil lamps; hangs from its origin (top) on a chain."""
    p = Part("chandelier")
    p.add("lathe", "wood_dark", (0, 0, -0.9), profile=[(0.5, -0.03), (0.55, 0.0), (0.5, 0.03), (0.45, 0.0)], seg=12, cap=False)
    p.add("cyl", "iron", (0, 0, -0.9), (0.12, 0.12, 0.1), seg=8)
    for i in range(6):
        a = i * math.pi / 3
        p.add("box", "wood_dark", (math.cos(a) * 0.25, math.sin(a) * 0.25, -0.9), (0.46, 0.04, 0.04), rot=(0, 0, a))
        x, y = math.cos(a) * 0.52, math.sin(a) * 0.52
        p.add("cyl", "brass", (x, y, -0.86), (0.07, 0.07, 0.03), seg=6)
        p.add("lathe", "glass_clear", (x, y, -0.84), profile=[(0.035, 0), (0.045, 0.05), (0.02, 0.12), (0.022, 0.16)], seg=6)
        p.add("cyl", "lamp_glow", (x, y, -0.8), (0.03, 0.03, 0.05), seg=6)
        if i % 2 == 0:  # three chains from the hook ring down to the rim
            a0, a1 = Vector((x, y, -0.88)), Vector((0, 0, -0.25))
            d = a1 - a0
            p.add("cyl", "iron", tuple((a0 + a1) / 2), (0.012, 0.012, d.length), rot=tuple(d.to_track_quat("Z", "Y").to_euler()), seg=4)
    p.add("cyl", "iron", (0, 0, -0.12), (0.02, 0.02, 0.26), seg=4)
    p.add("lathe", "iron", (0, 0, -0.25), profile=[(0.05, -0.01), (0.06, 0.0), (0.05, 0.01)], seg=6, cap=False)
    p.build()


@asset(family="decor", budget=700)
def wall_lamp():
    """Oil lamp on a wall bracket (back at y = 0), glass chimney, brass reflector."""
    p = Part("wall_lamp")
    p.add("box", "wood_dark", (0, 0.02, 0.0), (0.14, 0.04, 0.24), bevel=0.01)
    p.add("box", "iron", (0, 0.12, -0.06), (0.03, 0.2, 0.03))
    p.add("lathe", "brass", (0, 0.22, -0.1), profile=[(0, 0), (0.06, 0.0), (0.07, 0.04), (0.035, 0.08), (0.03, 0.09)], seg=8)
    p.add("lathe", "glass_clear", (0, 0.22, -0.01), profile=[(0.03, 0), (0.05, 0.06), (0.025, 0.14), (0.028, 0.2)], seg=8, cap=False)
    p.add("cyl", "lamp_glow", (0, 0.22, 0.04), (0.035, 0.035, 0.06), seg=6)
    p.build()


@asset(family="decor", budget=900)
def longhorn_mount():
    """Longhorn skull trophy on a shield plaque (back at y = 0), 1.3 m span."""
    p = Part("longhorn_mount")
    p.add("prism", "wood", (0, 0.02, 0), (1, 0.04, 1),
          profile=[(-0.18, 0.2), (0.18, 0.2), (0.2, 0.0), (0.0, -0.22), (-0.2, 0.0)], bevel=0.01)
    p.add("prism", "cream", (0, 0.1, 0.02), (1, 0.12, 1),
          profile=[(-0.1, 0.12), (0.1, 0.12), (0.07, -0.08), (0.03, -0.2), (-0.03, -0.2), (-0.07, -0.08)], bevel=0.015)
    for s in (-1, 1):
        p.add("cone", "cream", (s * 0.34, 0.1, 0.12), (0.07, 0.07, 0.5), rot=(0, s * 1.35, 0), seg=6)
        p.add("cone", "charcoal", (s * 0.6, 0.1, 0.2), (0.035, 0.035, 0.12), rot=(0, s * 0.9, 0), seg=6)
        p.add("box", "charcoal", (s * 0.04, 0.165, 0.04), (0.04, 0.01, 0.04))
    p.build()


@asset(family="decor", budget=700)
def wall_clock():
    """Pendulum regulator clock (back at y = 0), 0.9 m tall; Godot animates the node 'Pendulum'."""
    root = empty("wall_clock")
    p = Part("Case")
    p.add("box", "wood", (0, 0.07, 0), (0.36, 0.14, 0.9), bevel=0.02)
    p.add("prism", "wood_dark", (0, 0.07, 0.45), (1, 0.15, 1), profile=[(-0.2, 0), (0.2, 0), (0, 0.12)], bevel=0.01)
    p.add("cyl", "cream", (0, 0.145, 0.25), (0.26, 0.26, 0.02), rot=(math.pi / 2, 0, 0), seg=12)
    p.add("box", "charcoal", (0.03, 0.16, 0.27), (0.08, 0.005, 0.012), rot=(0, 0.6, 0))
    p.add("box", "charcoal", (0, 0.16, 0.22), (0.01, 0.005, 0.1))
    p.add("box", "glass_clear", (0, 0.145, -0.15), (0.26, 0.01, 0.45))
    p.build(parent=root)
    pe = Part("Pendulum")
    pe.add("box", "brass", (0, 0.1, -0.12), (0.01, 0.01, 0.24))
    pe.add("cyl", "brass", (0, 0.1, -0.26), (0.07, 0.07, 0.015), rot=(math.pi / 2, 0, 0), seg=8)
    pe.build(parent=root, origin=(0, 0, 0.02))


@asset(family="decor", budget=500)
def picture_frame():
    """Empty 1 x 0.7 m frame (back at y = 0): Godot puts a GPT painting at y = 0.025."""
    p = Part("picture_frame")
    for z, w, h in ((0.35, 1.08, 0.08), (-0.35, 1.08, 0.08)):
        p.add("box", "gold", (0, 0.02, z), (w, 0.04, h), bevel=0.012)
    for x in (-0.5, 0.5):
        p.add("box", "gold", (x, 0.02, 0), (0.08, 0.038, 0.632), bevel=0.012)
    p.add("box", "wood_dark", (0, 0.005, 0), (1.0, 0.01, 0.7))
    p.build()


@asset(family="decor", budget=400)
def spittoon():
    p = Part("spittoon")
    p.add("lathe", "brass", profile=[(0, 0), (0.12, 0), (0.15, 0.06), (0.12, 0.13), (0.07, 0.15), (0.13, 0.2), (0.11, 0.2), (0.05, 0.16), (0, 0.16)], seg=10)
    p.build()


@asset(family="decor", budget=600)
def dartboard():
    """Dartboard on a wooden backing (back at y = 0), with two darts."""
    p = Part("dartboard")
    p.add("cyl", "wood_dark", (0, 0.02, 0), (0.6, 0.6, 0.04), rot=(math.pi / 2, 0, 0), seg=10)
    for r, m in ((0.45, "cream"), (0.35, "cloth_red"), (0.25, "cream"), (0.15, "cloth_green"), (0.05, "cloth_red")):
        p.add("cyl", m, (0, 0.045 + (0.45 - r) * 0.01, 0), (r, r, 0.01), rot=(math.pi / 2, 0, 0), seg=12)
    for x, z in ((0.06, 0.03), (-0.1, -0.08)):
        p.add("cyl", "iron", (x, 0.1, z), (0.008, 0.008, 0.1), rot=(math.pi / 2, 0, 0), seg=4)
        p.add("cone", "cloth_red", (x, 0.16, z), (0.03, 0.03, 0.04), rot=(-math.pi / 2, 0, 0), seg=4)
    p.build()


@asset(family="decor", budget=600)
def menu_board():
    """Chalk menu board on an easel (front +Y), 1.4 m; Godot writes the drink list on it."""
    p = Part("menu_board")
    p.add("box", "charcoal", (0, 0, 1.0), (0.8, 0.03, 0.6))
    for z in (0.69, 1.31):
        p.add("box", "wood", (0, 0.0, z), (0.86, 0.05, 0.05), bevel=0.01)
    for x in (-0.42, 0.42):
        p.add("box", "wood", (x, 0.0, 1.0), (0.05, 0.05, 0.66), bevel=0.01)
        p.add("box", "wood_dark", (x * 0.9, 0.12, 0.55), (0.05, 0.05, 1.15), rot=(0.18, 0, 0), bevel=0.008)
    p.add("box", "wood_dark", (0, -0.2, 0.55), (0.05, 0.05, 1.15), rot=(-0.3, 0, 0), bevel=0.008)
    p.add("box", "wood_light", (0, 0.04, 0.67), (0.7, 0.06, 0.02))
    p.build()


@asset(family="decor", budget=900)
def saloon_window():
    """Sash window frame 1.4 x 1.6 m with mullions, set in a wall (centre of the opening at the
    origin, front +Y). Godot cuts nothing: it overlays the frame on its wall opening."""
    p = Part("saloon_window")
    for z in (-0.8, 0.8):
        p.add("box", "wood_light", (0, 0, z), (1.5, 0.14, 0.1), bevel=0.015)
    for x in (-0.7, 0.7):
        p.add("box", "wood_light", (x, 0, 0), (0.1, 0.138, 1.51), bevel=0.015)
    p.add("box", "wood_light", (0, 0, 0), (1.4, 0.08, 0.06), bevel=0.01)
    p.add("box", "wood_light", (0, 0, 0), (0.05, 0.06, 1.6))
    p.add("box", "wood", (0, 0.12, -0.86), (1.6, 0.22, 0.06), bevel=0.012)  # sill
    p.build()


@asset(family="decor", budget=1000)
def piano_stool():
    p = Part("piano_stool")
    p.add("lathe", "cloth_red", profile=[(0, 0.5), (0.18, 0.5), (0.19, 0.53), (0.16, 0.56), (0, 0.56)], seg=10)
    p.add("lathe", "wood_dark", profile=[(0, 0), (0.2, 0.0), (0.08, 0.08), (0.04, 0.45), (0.1, 0.5), (0, 0.5)], seg=8)
    p.build()


@asset(family="decor", budget=400)
def coat_hooks():
    """Wall hook board (back at y = 0), 1 m, with a hat and a coat hanging."""
    p = Part("coat_hooks")
    p.add("box", "wood", (0, 0.015, 0), (1.0, 0.03, 0.12), bevel=0.008)
    for x in (-0.35, 0.0, 0.35):
        p.add("cyl", "brass", (x, 0.07, 0.0), (0.02, 0.02, 0.1), rot=(math.pi / 2 - 0.3, 0, 0), seg=5)
    p.add("lathe", "hat", (-0.35, 0.12, 0.0), profile=[(0, 0), (0.16, 0.0), (0.17, 0.015), (0.09, 0.02), (0.08, 0.11), (0, 0.12)], seg=10)
    p.add("prism", "jacket", (0.35, 0.08, -0.45), (1, 0.1, 1), profile=[(-0.18, -0.4), (0.18, -0.4), (0.14, 0.4), (-0.14, 0.4)], bevel=0.02)
    p.build()


# ------------------------------------------------------------------ storage
@asset(family="barrels", budget=900)
def barrel_v2():
    """Oak barrel 0.95 m with bulge, three iron hoops and a lid."""
    p = Part("barrel_v2")
    prof = [(0, 0), (0.27, 0), (0.31, 0.12), (0.34, 0.47), (0.31, 0.83), (0.27, 0.95), (0.25, 0.95), (0, 0.93)]
    p.add("lathe", "wood", profile=prof, seg=12)
    for z, r in ((0.1, 0.305), (0.47, 0.345), (0.84, 0.305)):
        p.add("lathe", "iron", profile=[(r, z - 0.03), (r + 0.01, z), (r, z + 0.03)], seg=12, cap=False)
    p.build()


@asset(family="barrels", budget=600)
def barrel_small():
    """Half-size cask 0.5 m, lying on its side (axis along X) on a cradle; brass spigot +Y."""
    p = Part("barrel_small")
    prof = [(0, -0.25), (0.15, -0.25), (0.18, -0.12), (0.19, 0.0), (0.18, 0.12), (0.15, 0.25), (0, 0.25)]
    p.add("lathe", "wood", (0, 0, 0.24), rot=(0, math.pi / 2, 0), profile=prof, seg=10)
    for x in (-0.15, 0.15):
        p.add("lathe", "iron", (x, 0, 0.24), rot=(0, math.pi / 2, 0), profile=[(0.18, -0.015), (0.19, 0.0), (0.18, 0.015)], seg=10, cap=False)
        p.add("box", "wood_dark", (x, 0, 0.04), (0.05, 0.3, 0.08), bevel=0.01)
    p.add("cyl", "brass", (0, 0.2, 0.2), (0.03, 0.03, 0.06), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


@asset(family="crates", budget=800)
def crate_bottles():
    """Open crate (0.6 x 0.4 m) with six bottles; stencil board on +Y."""
    p = Part("crate_bottles")
    p.add("box", "wood_light", (0, 0, 0.02), (0.6, 0.4, 0.04))
    for y in (-0.19, 0.19):
        p.add("box", "wood_light", (0, y, 0.14), (0.6, 0.02, 0.24), bevel=0.005)
    for x in (-0.29, 0.29):
        p.add("box", "wood", (x, 0, 0.16), (0.03, 0.4, 0.28), bevel=0.006)
    p.add("box", "wood_dark", (0, 0.205, 0.16), (0.3, 0.005, 0.08))
    for i in range(3):
        for j in range(2):
            x, y = -0.18 + i * 0.18, -0.09 + j * 0.18
            p.add("lathe", "glass_amber", (x, y, 0.04), profile=[(0, 0), (0.035, 0), (0.035, 0.18), (0.014, 0.23), (0.013, 0.28), (0, 0.28)], seg=6)
    p.build()


@asset(family="crates", budget=600)
def crate_v2():
    """Lidded shipping crate 0.7 m with corner battens and a stencilled X."""
    p = Part("crate_v2")
    p.add("box", "wood_light", (0, 0, 0.35), (0.7, 0.7, 0.7), bevel=0.01)
    for x in (-0.33, 0.33):
        for y in (-0.33, 0.33):
            p.add("box", "wood_dark", (x, y, 0.35), (0.07, 0.07, 0.72), bevel=0.008)
    for z in (0.04, 0.66):
        for y in (-0.355, 0.355):
            p.add("box", "wood", (0, y, z), (0.66, 0.02, 0.08), bevel=0.005)
    for s in (-1, 1):
        p.add("box", "charcoal", (0, 0.356, 0.35), (0.42, 0.005, 0.05), rot=(0, s * 0.78, 0))
    p.build()


@asset(family="equipment", budget=800)
def ice_box():
    """Oak ice box 0.9 m with brass hinges (front +Y), the cool store for beer and fresh fruit."""
    p = Part("ice_box")
    p.add("box", "wood", (0, 0, 0.47), (0.8, 0.6, 0.9), bevel=0.02)
    for z in (0.28, 0.7):
        p.add("box", "wood_light", (0, 0.31, z), (0.66, 0.03, 0.34), bevel=0.012)
        p.add("box", "brass", (0.27, 0.33, z), (0.05, 0.03, 0.08), bevel=0.006)
    for x in (-0.36, 0.36):
        p.add("box", "wood_dark", (x, 0, 0.04), (0.08, 0.6, 0.08))
    p.build()


@asset(family="equipment", budget=500)
def shaker():
    """Cocktail shaker (0.2 m) for the mixing station."""
    p = Part("shaker")
    p.add("lathe", "metal", profile=[(0, 0), (0.035, 0), (0.042, 0.13), (0.03, 0.16), (0.012, 0.19), (0.014, 0.2), (0, 0.2)], seg=8)
    p.build()
