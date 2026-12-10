"""Glassware and bottles (silhouettes after the GPT pack V13: glassware/*, whiskey, beer, craft spirits,
cocktails, legendary). Godot tints them per drink (scripts/data/catalog.gd):
- glasses: objects "Glass" (glass_clear) and "Liquid" (liquid, foam). Liquid's origin is the bottom of
  the cavity, so scaling it on Y fills the glass. Origin of the model: bottom centre.
- bottles: glass colour slot "glass" (or glass_amber / glass_clear / ceramic), "label", "label_ink",
  "cap". Origin: bottom centre. Heights in metres.
"""
import math
from core import Part, asset, empty


def _glass(name, outer, wall, bottom, fill, seg=10, extra=None, foam=False):
    """outer: [(r, z)] outside profile bottom->rim (r > 0). The inside follows it at `wall`
    thickness down to `bottom`. fill: liquid top height (fraction of the cavity)."""
    rim_r, rim_z = outer[-1]
    inner = [(max(r - wall, 0.004), z) for r, z in reversed(outer[:-1]) if z > bottom]
    bottom_r = max(_r_at(outer, bottom) - wall, 0.004)
    prof = [(0, outer[0][1])] + outer + [(rim_r - wall, rim_z)] + inner + [(bottom_r, bottom), (0, bottom)]
    root = empty(name)
    g = Part("Glass")
    g.add("lathe", "glass_clear", profile=prof, seg=seg)
    if extra:
        extra(g)
    g.build(parent=root)
    top = bottom + (rim_z - bottom) * fill
    liquid_base = bottom + 0.001
    cav = [(max(_r_at(outer, liquid_base) - wall - 0.002, 0.003), liquid_base)]
    cav.extend((max(r - wall - 0.002, 0.003), z) for r, z in outer if liquid_base < z < top - 1e-6)
    cav.append((max(_r_at(outer, top) - wall - 0.002, 0.003), top))
    liq = Part("Liquid")
    liq.add("lathe", "liquid", profile=[(0, liquid_base)] + cav + [(0, top)], seg=seg)
    if foam:
        r = _r_at(outer, top) - wall - 0.002
        liq.add("lathe", "foam", profile=[(r, top), (r * 1.02, top + 0.012), (r * 0.7, top + 0.03), (0, top + 0.034)], seg=seg)
    liq.build(parent=root, origin=(0, 0, bottom))


def _r_at(outer, z):
    for (r0, z0), (r1, z1) in zip(outer, outer[1:]):
        if z0 <= z <= z1:
            return r0 + (r1 - r0) * ((z - z0) / max(z1 - z0, 1e-6))
    return outer[-1][0]


def _handle(g, r, z0, z1, thick=0.018):
    """D handle on the +X side between heights z0 and z1."""
    mid = (z0 + z1) / 2
    h = z1 - z0
    g.add("box", "glass_clear", (r + 0.035, 0, mid), (thick, thick * 1.4, h * 0.8), bevel=0.004)
    for z in (z0 + h * 0.12, z1 - h * 0.12):
        g.add("box", "glass_clear", (r + 0.017, 0, z), (0.04, thick * 1.4, thick), bevel=0.004)


@asset(family="glassware", budget=500)
def glass_tankard():
    _glass("glass_tankard", [(0.045, 0.0), (0.046, 0.012), (0.047, 0.15)], 0.007, 0.018, 0.85, seg=10,
           extra=lambda g: _handle(g, 0.047, 0.03, 0.13), foam=True)


@asset(family="glassware", budget=400)
def glass_pint():
    _glass("glass_pint", [(0.032, 0.0), (0.033, 0.01), (0.043, 0.15), (0.044, 0.16)], 0.005, 0.012, 0.86, foam=True)


@asset(family="glassware", budget=400)
def glass_wine():
    stem = lambda g: (g.add("cyl", "glass_clear", (0, 0, 0.004), (0.065, 0.065, 0.008), seg=10),
                      g.add("cyl", "glass_clear", (0, 0, 0.05), (0.012, 0.012, 0.09), seg=6))
    _glass("glass_wine", [(0.012, 0.09), (0.035, 0.11), (0.04, 0.14), (0.034, 0.18)], 0.004, 0.1, 0.5, extra=stem)


@asset(family="glassware", budget=400)
def glass_snifter():
    stem = lambda g: (g.add("cyl", "glass_clear", (0, 0, 0.004), (0.06, 0.06, 0.008), seg=10),
                      g.add("cyl", "glass_clear", (0, 0, 0.025), (0.014, 0.014, 0.04), seg=6))
    _glass("glass_snifter", [(0.015, 0.045), (0.045, 0.07), (0.05, 0.095), (0.04, 0.125), (0.032, 0.135)], 0.004, 0.052, 0.35, extra=stem)


@asset(family="glassware", budget=300)
def glass_shot():
    _glass("glass_shot", [(0.02, 0.0), (0.021, 0.01), (0.025, 0.06)], 0.004, 0.014, 0.8, seg=8)


@asset(family="glassware", budget=400)
def glass_coupe():
    stem = lambda g: (g.add("cyl", "glass_clear", (0, 0, 0.004), (0.06, 0.06, 0.008), seg=10),
                      g.add("cyl", "glass_clear", (0, 0, 0.045), (0.011, 0.011, 0.08), seg=6))
    _glass("glass_coupe", [(0.01, 0.085), (0.04, 0.098), (0.055, 0.11), (0.056, 0.115)], 0.004, 0.09, 0.7, extra=stem)


@asset(family="glassware", budget=300)
def glass_rocks():
    _glass("glass_rocks", [(0.038, 0.0), (0.039, 0.012), (0.04, 0.085)], 0.005, 0.016, 0.55, seg=8)


@asset(family="glassware", budget=300)
def tin_cup():
    """Enamel camp cup (coffee, cheap whiskey)."""
    root = empty("tin_cup")
    g = Part("Glass")
    g.add("lathe", "water", profile=[(0, 0), (0.04, 0), (0.043, 0.09), (0.04, 0.09), (0.037, 0.008), (0, 0.008)], seg=10)
    g.add("box", "water", (0.055, 0, 0.05), (0.03, 0.01, 0.05), bevel=0.003)
    g.build(parent=root)
    liq = Part("Liquid")
    liq.add("lathe", "liquid", profile=[(0, 0.008), (0.036, 0.008), (0.039, 0.07), (0, 0.07)], seg=10)
    liq.build(parent=root, origin=(0, 0, 0.008))


# ------------------------------------------------------------------ bottles
def _bottle(name, prof, seg=8, glass="glass", label=(0.4, 0.55), label_r=None, cap=("cap", 0.02), extra=None, rot=0.0):
    """prof: outside profile [(r, z)] bottom->lip; label = (z0, z1) fraction of the height."""
    p = Part(name)
    h = prof[-1][1]
    p.add("lathe", glass, profile=[(0, 0)] + prof + [(0, h)], seg=seg, rot=(0, 0, rot))
    if label:
        z0, z1 = label[0] * h, label[1] * h
        r = (label_r or _r_at(prof, (z0 + z1) / 2)) + 0.003
        p.add("lathe", "label", profile=[(r, z0), (r, z1)], seg=seg, rot=(0, 0, rot), cap=False)
        p.add("lathe", "label_ink", profile=[(r + 0.001, z0 + (z1 - z0) * 0.35), (r + 0.001, z0 + (z1 - z0) * 0.6)],
              seg=seg, rot=(0, 0, rot), cap=False)
    if cap:
        cm, ch = cap
        r = prof[-1][0] + 0.002
        p.add("cyl", cm, (0, 0, h + ch / 2 - 0.004), (r * 2, r * 2, ch), seg=6)
    if extra:
        extra(p, h)
    p.build()


@asset(family="bottles", budget=300)
def bottle_whiskey():
    """Square-shouldered whiskey bottle (V13 whiskey/*), 0.29 m."""
    _bottle("bottle_whiskey", [(0.05, 0), (0.05, 0.17), (0.03, 0.2), (0.016, 0.215), (0.015, 0.27), (0.017, 0.28)],
            seg=4, glass="glass_amber", label=(0.2, 0.5), rot=math.pi / 4)


@asset(family="bottles", budget=300)
def bottle_beer():
    """Long-neck beer bottle (V13 beer/*), 0.25 m."""
    _bottle("bottle_beer", [(0.032, 0), (0.033, 0.13), (0.026, 0.16), (0.013, 0.19), (0.012, 0.23), (0.014, 0.24)],
            label=(0.18, 0.42), cap=("brass", 0.012))


@asset(family="bottles", budget=300)
def bottle_spirit():
    """Tall slim craft-spirit bottle (V13 craft_spirits/*), 0.33 m."""
    _bottle("bottle_spirit", [(0.036, 0), (0.037, 0.2), (0.03, 0.23), (0.013, 0.25), (0.012, 0.315), (0.015, 0.325)],
            glass="glass_clear", label=(0.25, 0.55), seg=8)


@asset(family="bottles", budget=400)
def bottle_jug():
    """Moonshine ceramic jug with a finger handle, 0.3 m."""
    def handle(p, h):
        p.add("box", "ceramic", (0.06, 0, h * 0.78), (0.02, 0.025, 0.07), rot=(0, 0.5, 0), bevel=0.005)
    _bottle("bottle_jug", [(0.07, 0), (0.085, 0.08), (0.085, 0.16), (0.05, 0.22), (0.022, 0.25), (0.02, 0.28), (0.022, 0.29)],
            seg=10, glass="ceramic", label=(0.25, 0.48), cap=("wood_light", 0.03), extra=handle)


@asset(family="bottles", budget=500)
def bottle_decanter():
    """Legendary faceted decanter with a crystal stopper and a gold collar (V13 legendary/*), 0.3 m."""
    def stopper(p, h):
        p.add("cyl", "gold", (0, 0, h - 0.004), (0.04, 0.04, 0.012), seg=6)
        p.add("sphere", "glass_clear", (0, 0, h + 0.035), (0.055, 0.055, 0.065), sub=1)
    _bottle("bottle_decanter", [(0.04, 0), (0.07, 0.05), (0.075, 0.12), (0.045, 0.18), (0.02, 0.2), (0.018, 0.24)],
            seg=6, glass="glass", label=None, cap=None, extra=stopper)


@asset(family="bottles", budget=300)
def bottle_wine():
    _bottle("bottle_wine", [(0.036, 0), (0.037, 0.19), (0.03, 0.22), (0.014, 0.25), (0.013, 0.3), (0.015, 0.305)],
            glass="glass", label=(0.22, 0.48), cap=("label_ink", 0.04))


@asset(family="bottles", budget=300)
def bottle_round():
    """Squat round liqueur bottle (V13 cocktails/* mixers), 0.22 m."""
    _bottle("bottle_round", [(0.03, 0), (0.06, 0.03), (0.065, 0.08), (0.05, 0.13), (0.016, 0.16), (0.014, 0.205), (0.016, 0.21)],
            seg=10, glass="glass_clear", label=(0.25, 0.45), cap=("gold", 0.02))


@asset(family="bottles", budget=300)
def hip_flask():
    p = Part("hip_flask")
    p.add("prism", "brass", (0, 0, 0), (1, 0.035, 1),
          profile=[(-0.045, 0.0), (0.045, 0.0), (0.05, 0.1), (0.035, 0.13), (-0.035, 0.13), (-0.05, 0.1)], bevel=0.006)
    p.add("cyl", "iron", (0, 0, 0.142), (0.026, 0.026, 0.025), seg=6)
    p.add("box", "leather", (0, 0, 0.055), (0.1, 0.04, 0.05), bevel=0.004)
    p.build()
