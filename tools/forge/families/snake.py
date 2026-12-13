"""Desert snakes (owner playtest 1, D3: "add snakes of several colours").

One model per colour variant, all with the same bone-less chain that scripts/world/snake.gd animates:
"Head" (with its child "Tongue"), body segments "S00".."S13" and, on the rattlers, a "Rattle" under the
last segment. Every part's origin is its front joint on the ground, the snake lies along -Y in the rest
pose (front = +Y), so Godot only sets each part's position and yaw along the trail of the head.
Variants: diamondback (tan with dark diamonds, rattle), coral (red / black / yellow bands), green
(racer green with a dark back stripe) and black (glossy black with faint grey chevrons).
"""
import math
from core import PALETTE, Part, asset, empty

PALETTE.update({
    "snake_tan": "C2A06A", "snake_dark": "5A4030", "snake_cream": "E6D3A3", "snake_red": "B8342A",
    "snake_yellow": "E8C440", "snake_black": "231E1C", "snake_green": "6A9440", "snake_green_d": "3F6128",
    "snake_grey": "6A6460", "snake_rattle": "CDBB92", "snake_tongue": "A8323A", "snake_eye": "1A1410",
})

SEGMENTS = 14
SEG_LEN = 0.09   # scripts/world/snake.gd SEG_LEN
HEAD_LEN = 0.11


def _radius(u):
    """Body radius along the body, u = 0 at the neck, 1 at the tail tip: thickest a third of the way."""
    return 0.036 * (0.82 + 0.5 * math.sin(math.pi * min(1.0, u * 1.5)) * (1 - u) ** 0.3) * (1 - 0.78 * u ** 1.8)


SKINS = {
    # base, belly-side band colours per half segment (None = base), dorsal mark, mark colour
    "diamondback": {"base": "snake_tan", "bands": None, "mark": "diamond", "mark_mat": "snake_dark", "rattle": True},
    "coral": {"base": "snake_red", "bands": ["snake_red", "snake_yellow", "snake_black", "snake_yellow"], "mark": None, "rattle": False},
    "green": {"base": "snake_green", "bands": None, "mark": "stripe", "mark_mat": "snake_green_d", "rattle": False},
    "black": {"base": "snake_black", "bands": None, "mark": "chevron", "mark_mat": "snake_grey", "rattle": False},
}


def _snake(variant):
    skin = SKINS[variant]
    root = empty("snake_" + variant)
    base = skin["base"]
    # head: a broad, flat wedge (pit-viper triangle), eyes, nostrils, and the forked tongue
    h = Part("Head")
    r0 = _radius(0.0)
    h.loft(base, [((0, -0.015, r0), r0 * 0.9, r0 * 0.85), ((0, 0.03, r0 * 1.05), r0 * 1.45, r0 * 0.9),
                  ((0, 0.075, r0 * 1.0), r0 * 1.15, r0 * 0.7), ((0, HEAD_LEN, r0 * 0.75), r0 * 0.35, r0 * 0.3)],
           seg=6, side=(1, 0, 0))
    for s in (-1, 1):
        h.add("sphere", "snake_eye", (s * r0 * 1.0, 0.055, r0 * 1.45), (0.014, 0.014, 0.012), sub=1)
    if skin.get("mark") == "diamond":
        h.add("box", skin["mark_mat"], (0, 0.03, r0 * 1.9), (0.035, 0.035, 0.006), rot=(0, 0, math.pi / 4), bevel=-1)
    head = h.build(parent=root, origin=(0, 0, 0))
    t = Part("Tongue")
    t.add("box", "snake_tongue", (0, HEAD_LEN + 0.025, r0 * 0.6), (0.006, 0.05, 0.003), bevel=-1)
    for s in (-1, 1):
        t.add("box", "snake_tongue", (s * 0.006, HEAD_LEN + 0.058, r0 * 0.6), (0.004, 0.022, 0.003), rot=(0, 0, s * 0.45), bevel=-1)
    t.build(parent=head, origin=(0, HEAD_LEN - 0.01, r0 * 0.6))
    # body chain
    last = None
    for i in range(SEGMENTS):
        u0, u1 = i / SEGMENTS, (i + 1) / SEGMENTS
        ra, rb = _radius(u0), _radius(u1)
        y0 = -i * SEG_LEN
        p = Part("S%02d" % i)
        mid = (ra + rb) / 2
        secs = [((0, y0 + 0.012, ra), ra, ra * 0.85), ((0, y0 - SEG_LEN / 2, mid), mid, mid * 0.85),
                ((0, y0 - SEG_LEN - 0.012, rb), rb, rb * 0.85)]
        mats = None
        if skin["bands"]:
            seq = skin["bands"]
            mats = [seq[(2 * i) % len(seq)], seq[(2 * i + 1) % len(seq)]]
        if i == SEGMENTS - 1 and not skin["rattle"]:  # plain tail: taper to a point
            secs[-1] = ((0, y0 - SEG_LEN - 0.03, rb * 0.6), 0.0, 0.0)
        p.loft(base, secs, seg=6, side=(1, 0, 0), materials=mats)
        mark = skin.get("mark")
        top = y0 - SEG_LEN / 2
        if mark == "diamond" and i < SEGMENTS - 1:
            s = 0.75 * mid * 2
            p.add("box", "snake_cream", (0, top, mid * 1.78), (s * 1.12, s * 1.12, 0.004), rot=(0, 0, math.pi / 4), bevel=-1)
            p.add("box", skin["mark_mat"], (0, top, mid * 1.8), (s, s, 0.005), rot=(0, 0, math.pi / 4), bevel=-1)
        elif mark == "stripe":
            p.add("box", skin["mark_mat"], (0, top, mid * 1.8), (mid * 0.5, SEG_LEN + 0.01, 0.005), bevel=-1)
        elif mark == "chevron" and i % 2 == 0 and i < SEGMENTS - 1:
            for sd in (-1, 1):
                p.add("box", skin["mark_mat"], (sd * mid * 0.45, top, mid * 1.72), (mid * 1.0, 0.012, 0.004), rot=(0, 0, sd * 0.6), bevel=-1)
        last = p.build(parent=root, origin=(0, y0, 0))
    if skin["rattle"]:
        rr = Part("Rattle")
        y = -SEGMENTS * SEG_LEN - 0.005
        for k in range(5):
            w = 0.016 - k * 0.0018
            rr.add("sphere", "snake_rattle", (0, y - k * 0.017, _radius(1.0) + 0.006), (w * 2, 0.02, w * 1.5), sub=1)
        rr.build(parent=last, origin=(0, y, 0))


@asset(family="animals", budget=1500)
def snake_diamondback():
    """Western diamondback, 1.4 m: tan with dark cream-edged diamonds, rattle."""
    _snake("diamondback")


@asset(family="animals", budget=1500)
def snake_coral():
    """Coral-like snake, 1.4 m: red, yellow and black bands."""
    _snake("coral")


@asset(family="animals", budget=1500)
def snake_green():
    """Green racer, 1.4 m, dark dorsal stripe."""
    _snake("green")


@asset(family="animals", budget=1500)
def snake_black():
    """Black snake, 1.4 m, faint grey chevrons."""
    _snake("black")
