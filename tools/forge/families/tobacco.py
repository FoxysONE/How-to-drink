"""Tobacco (owner request 2026-12-14): a cigar and a cigarette to smoke, the boxes they are taken from on the bar.

cigar, cigarette: lying along +X, the lit end at +X (Godot puts the ember there: Smoking.TIP), mouth end at -X,
  origin at the centre. Cigar 0.14 m with a gold band near the mouth end; cigarette 0.085 m, rolled paper.
cigar_box: an open cedar box 0.22 x 0.14 m with a row of cigars and the lid standing up at the back (-Y),
  a cream label inside the lid. Front +Y (Godot -Z). Origin: the bottom centre.
cigarette_tin: a flat open tin 0.1 x 0.065 m with cigarettes in a row. Origin: the bottom centre.
"""
import math
from core import PALETTE, Part, asset

PALETTE.update({"tobacco": "6E4128", "tobacco_d": "553020", "ash": "9C978F", "cedar": "8A4E2C", "tin": "8E8A80",
                "tin_red": "9E3A2A"})


def _cigar(p, x, y, z, s=1.0, rot=0.0):
    L, R = 0.14 * s, 0.0095 * s
    p.add("cyl", "tobacco", (x, y, z), (R * 2, R * 2, L * 0.92), rot=(0, math.pi / 2, rot), seg=8)
    p.add("cyl", "ash", (x + math.cos(rot) * L * 0.48, y - math.sin(rot) * L * 0.48, z), (R * 1.9, R * 1.9, L * 0.06),
          rot=(0, math.pi / 2, rot), seg=8)
    p.add("cyl", "gold", (x - math.cos(rot) * L * 0.3, y + math.sin(rot) * L * 0.3, z), (R * 2.15, R * 2.15, L * 0.07),
          rot=(0, math.pi / 2, rot), seg=8)
    p.add("cone", "tobacco_d", (x - math.cos(rot) * L * 0.49, y + math.sin(rot) * L * 0.49, z), (R * 1.9, R * 1.9, L * 0.05),
          rot=(0, -math.pi / 2, rot), seg=8)


def _cigarette(p, x, y, z, s=1.0, rot=0.0):
    L, R = 0.085 * s, 0.0042 * s
    p.add("cyl", "paper", (x, y, z), (R * 2, R * 2, L * 0.95), rot=(0, math.pi / 2, rot), seg=6)
    p.add("cyl", "tobacco", (x + math.cos(rot) * L * 0.485, y - math.sin(rot) * L * 0.485, z), (R * 1.9, R * 1.9, L * 0.04),
          rot=(0, math.pi / 2, rot), seg=6)


@asset(family="tobacco", budget=200)
def cigar():
    """A cigar 0.14 m along +X, lit end +X."""
    p = Part("cigar")
    _cigar(p, 0, 0, 0)
    p.build()


@asset(family="tobacco", budget=120)
def cigarette():
    """A hand-rolled cigarette 0.085 m along +X, lit end +X."""
    p = Part("cigarette")
    _cigarette(p, 0, 0, 0)
    p.build()


@asset(family="tobacco", budget=1200)
def cigar_box():
    """Open cedar cigar box with six cigars and its lid up at the back."""
    p = Part("cigar_box")
    W, D, H, T = 0.22, 0.14, 0.05, 0.008
    p.add("box", "cedar", (0, 0, T / 2), (W, D, T))
    for sx in (-1, 1):
        p.add("box", "cedar", (sx * (W / 2 - T / 2), 0, H / 2), (T, D, H))
    for sy in (-1, 1):
        p.add("box", "cedar", (0, sy * (D / 2 - T / 2), H / 2), (W, T, H))
    p.add("box", "gold", (0, D / 2 + 0.001, H * 0.55), (W * 0.5, 0.002, H * 0.35), bevel=-1)
    for i in range(6):
        _cigar(p, 0, -D / 2 + 0.02 + i * 0.02, H - 0.012, 1.0, 0.0)
    # lid hinged at the back, leaning back a little, a cream label with a red border inside
    p.add("box", "cedar", (0, -D / 2 - 0.012, H + D / 2 - 0.01), (W, T, D), rot=(-0.25, 0, 0))
    p.add("box", "tin_red", (0, -D / 2 - 0.006, H + D / 2 - 0.012), (W * 0.82, 0.002, D * 0.78), rot=(-0.25, 0, 0), bevel=-1)
    p.add("box", "cream", (0, -D / 2 - 0.004, H + D / 2 - 0.012), (W * 0.72, 0.002, D * 0.62), rot=(-0.25, 0, 0), bevel=-1)
    p.build()


@asset(family="tobacco", budget=700)
def cigarette_tin():
    """A flat open tin of cigarettes, red lid folded back."""
    p = Part("cigarette_tin")
    W, D, H = 0.1, 0.065, 0.018
    p.add("box", "tin", (0, 0, 0.001), (W, D, 0.002))
    for sx in (-1, 1):
        p.add("box", "tin", (sx * (W / 2 - 0.001), 0, H / 2), (0.002, D, H))
    for sy in (-1, 1):
        p.add("box", "tin", (0, sy * (D / 2 - 0.001), H / 2), (W, 0.002, H))
    for i in range(6):
        _cigarette(p, 0.004, -D / 2 + 0.008 + i * 0.0098, 0.007, 1.0, 0.0)
    p.add("box", "tin_red", (0, -D / 2 - 0.004, H + D / 2 - 0.004), (W, 0.003, D), rot=(-0.35, 0, 0))
    p.add("box", "cream", (0, -D / 2 - 0.002, H + D / 2 - 0.004), (W * 0.6, 0.002, D * 0.5), rot=(-0.35, 0, 0), bevel=-1)
    p.build()


@asset(family="tobacco", budget=600)
def gold_sign():
    """The gold sign upgrade's card in the saloon ledger: a hanging board with a gilt frame and gilt bars of
    lettering on dark paint, two chains up to a bracket. Front +Y. Origin: the bottom centre of the board."""
    p = Part("gold_sign")
    W, H, T = 1.1, 0.42, 0.05
    p.add("box", "wood_dark", (0, 0, H / 2), (W, T, H), bevel=0.01)
    for sz in (0.03, H - 0.03):
        p.add("box", "gold", (0, T / 2 + 0.006, sz), (W - 0.02, 0.014, 0.035))
    for sx in (-1, 1):
        p.add("box", "gold", (sx * (W / 2 - 0.03), T / 2 + 0.006, H / 2), (0.035, 0.014, H - 0.02))
    # lettering: a row of gilt strokes (no real text: the saloon's name changes)
    for i, w in enumerate((0.09, 0.07, 0.1, 0.08, 0.09, 0.07)):
        x = -0.34 + i * 0.135
        p.add("box", "gold", (x, T / 2 + 0.01, H * 0.56), (w, 0.012, 0.13))
    p.add("box", "gold", (0, T / 2 + 0.01, H * 0.24), (0.6, 0.012, 0.03))
    for sx in (-1, 1):
        for k in range(4):  # chain links up to the bracket
            p.add("box", "iron", (sx * 0.38, 0, H + 0.04 + k * 0.06), (0.018, 0.018, 0.045))
    p.add("box", "iron", (0, 0, H + 0.28), (W * 0.9, 0.04, 0.04))
    p.build()


@asset(family="tobacco", budget=200)
def joint():
    """A hand-rolled joint 0.09 m along +X, lit end +X: a cone of paper with a twist at the tip, a card filter."""
    p = Part("joint")
    L = 0.09
    p.add("cyl", "paper", (0, 0, 0), (0.011, 0.011, L * 0.9), rot=(0, math.pi / 2, 0), seg=6, taper=1.5)  # wider at the lit end
    p.add("cone", "paper", (L * 0.49, 0, 0), (0.008, 0.008, 0.014), rot=(0, math.pi / 2, 0), seg=5)
    p.add("cyl", "cream", (-L * 0.43, 0, 0), (0.0068, 0.0068, L * 0.12), rot=(0, math.pi / 2, 0), seg=6)
    p.build()
