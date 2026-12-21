"""Generates the RAW WESTERN UI skin: hand-cut wood planks and paper scraps used as 9-slice
StyleBoxTextures by scripts/ui/ui_theme.gd (art direction: Figma file, docs/ui_figma/).

Usage: python tools/ui/generate_ui_skin.py   (from anywhere; deterministic, idempotent)
Wood grain comes from the game's own textures (assets/textures), so the UI matches the 3D saloon.
Every crack, chip and nail sits inside the 9-slice margins, so stretching never smears them.
"""
import math, os, random
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "ui", "skin")
SS = 2  # supersampling for clean edges

INK = (43, 29, 22)
PAL = {
    "wood_dark": (75, 48, 36), "wood": (118, 80, 58), "wood_hi": (138, 96, 70), "wood_lo": (92, 62, 45),
    "red": (153, 78, 59), "red_hi": (172, 92, 70), "red_lo": (122, 60, 45), "red_dark": (105, 50, 40),
    "paper": (216, 194, 155), "paper_hi": (230, 211, 176), "cream": (242, 230, 207),
    "ochre": (161, 125, 85), "olive": (104, 111, 80), "ink": INK,
}


def _gray(name):
    return Image.open(os.path.join(ROOT, "assets", "textures", name)).convert("L")


WOOD = _gray("wood_weathered.png")
WOOD_FINE = _gray("wood_medium.png")
SAND = _gray("sand.png")


def _tile(tex, w, h, scale):
    t = tex.resize((max(1, int(tex.width * scale)), max(1, int(tex.height * scale))), Image.LANCZOS)
    out = Image.new("L", (w, h))
    for y in range(0, h, t.height):
        for x in range(0, w, t.width):
            out.paste(t, (x, y))
    return out


def _rough_poly(rng, w, h, inset, paper):
    """Hand-cut outline: jittered edges, a few chips bitten out, uneven chamfers."""
    pts = []
    cap = min(w, h) * 0.18  # tiny pieces (slider track, key caps) keep their shape
    c = [inset + min(cap, (3 + rng.random() * (5 if paper else 9)) * SS) for _ in range(4)]
    def edge(x0, y0, x1, y1, nx, ny):
        n = max(2, round(math.hypot(x1 - x0, y1 - y0) / ((10 if paper else 20) * SS)))
        for i in range(n):
            t = i / n
            d = (rng.random() - 0.5) * (2.0 if paper else 2.6) * SS
            if not paper and i > 0 and h > 40 * SS and rng.random() < 0.14:
                d = -(2.5 + rng.random() * 4.5) * SS
            if paper and rng.random() < 0.3:
                d = -rng.random() * 2.5 * SS
            pts.append((x0 + (x1 - x0) * t + nx * d, y0 + (y1 - y0) * t + ny * d))
    l, t_, r, b = inset, inset, w - inset, h - inset
    edge(l + c[0], t_, r - c[1], t_, 0, -1)
    edge(r, t_ + c[1], r, b - c[2], 1, 0)
    edge(r - c[2], b, l + c[3], b, 0, 1)
    edge(l, b - c[3], l, t_ + c[0], -1, 0)
    return pts


def _crack(draw, rng, w, h, inset, margin, color):
    """A short jagged crack starting at an edge, kept inside the slice margin band."""
    side = rng.randrange(4)
    m = margin * 0.85
    if side == 0: x, y, dx, dy = rng.uniform(inset + 8 * SS, w - inset - 8 * SS), inset, 0, 1
    elif side == 1: x, y, dx, dy = w - inset, rng.uniform(inset + 6 * SS, h - inset - 6 * SS), -1, 0
    elif side == 2: x, y, dx, dy = rng.uniform(inset + 8 * SS, w - inset - 8 * SS), h - inset, 0, -1
    else: x, y, dx, dy = inset, rng.uniform(inset + 6 * SS, h - inset - 6 * SS), 1, 0
    length = min(m, rng.uniform(6, 18) * SS)
    pts = [(x, y)]
    steps = rng.randint(3, 5)
    for i in range(1, steps + 1):
        k = length * i / steps
        j = (rng.random() - 0.5) * 6 * SS
        pts.append((x + dx * k + (j if dy else 0), y + dy * k + (j if dx else 0)))
    draw.line(pts, fill=color, width=int(1.4 * SS), joint="curve")
    if rng.random() < 0.5:
        a = pts[len(pts) // 2]
        draw.line([a, (a[0] + (rng.random() - 0.5) * 10 * SS + dx * 5 * SS, a[1] + (rng.random() - 0.5) * 10 * SS + dy * 5 * SS)],
                  fill=color, width=int(1.1 * SS))


def make(name, w, h, color, margin, *, paper=False, nails=False, cracks=2, shadow=4, seed=1, grain=0.6, knot=False):
    rng = random.Random(seed)
    W, H, S, M = w * SS, h * SS, shadow * SS, margin * SS
    inset = 2 * SS
    poly = _rough_poly(rng, W, H - S, inset, paper)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if shadow:  # hard, offset shadow: no blur, like the mockups
        sh = Image.new("L", (W, H), 0)
        ImageDraw.Draw(sh).polygon([(x, y + S) for x, y in poly], fill=150)
        img.paste(Image.new("RGBA", (W, H), INK + (255,)), (0, 0), sh)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    base = Image.new("RGB", (W, H), PAL[color])
    tex = _tile(SAND if paper else (WOOD_FINE if w / h > 3 else WOOD), W, H, 0.5 * SS if paper else 0.32 * SS)
    strength = 0.32 if paper else grain
    tex = tex.point(lambda v: int(255 * (1 - strength) + v * strength))
    body = ImageChops.multiply(base, Image.merge("RGB", (tex, tex, tex)))
    d = ImageDraw.Draw(body)
    edge = PAL["ochre"] if paper else INK
    for _ in range(cracks):
        _crack(d, rng, W, H - S, inset, M, edge)
    if knot and w > 120:
        kx, ky = rng.uniform(M, W - M), rng.uniform(inset + 6 * SS, M - 4 * SS)
        d.ellipse([kx - 7 * SS, ky - 3.5 * SS, kx + 7 * SS, ky + 3.5 * SS], outline=INK, width=int(1.2 * SS))
    if paper and w >= 128:  # whisky-glass ring in a corner
        r = 18 * SS
        cx, cy = W - M * 0.75, (H - S) - M * 0.75
        d.arc([cx - r, cy - r, cx + r, cy + r], 20, 330, fill=tuple(int(v * 0.86) for v in PAL[color]), width=int(2.2 * SS))
    if nails:
        for nx, ny in [(M * 0.42, M * 0.42), (W - M * 0.42, M * 0.42), (M * 0.42, H - S - M * 0.42), (W - M * 0.42, H - S - M * 0.42)]:
            rr = 3.6 * SS
            d.ellipse([nx - rr, ny - rr, nx + rr, ny + rr], fill=(92, 78, 62), outline=INK, width=int(1.3 * SS))
            d.point((nx - rr * 0.35, ny - rr * 0.35), fill=(170, 150, 120))
    img.paste(body, (0, 0), mask)
    # cut-edge rim: dark on wood, ochre on paper
    ImageDraw.Draw(img).line(poly + [poly[0]], fill=edge + (200 if not paper else 150,), width=int((2 if not paper else 1.2) * SS), joint="curve")
    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"))
    return name


def knob(name, w, h, seed):
    rng = random.Random(seed)
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    poly = _rough_poly(rng, W, H - 3 * SS, SS, True)
    sh = Image.new("L", (W, H), 0)
    ImageDraw.Draw(sh).polygon([(x, y + 3 * SS) for x, y in poly], fill=160)
    img.paste(Image.new("RGBA", (W, H), INK + (255,)), (0, 0), sh)
    ImageDraw.Draw(img).polygon(poly, fill=PAL["paper"] + (255,), outline=INK + (255,), width=2 * SS)
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    made = [
        make("panel", 256, 200, "wood_dark", 40, nails=True, cracks=5, shadow=6, seed=11, knot=True),
        make("hud", 160, 96, "wood_dark", 22, cracks=3, seed=12),
        make("card", 160, 96, "wood", 20, cracks=2, seed=13),
        make("row", 160, 72, "wood_dark", 16, cracks=1, shadow=0, seed=14, grain=0.45),
        make("toast", 192, 96, "wood_dark", 24, cracks=2, seed=15, knot=True),
        make("btn", 192, 64, "wood", 20, cracks=2, seed=21),
        make("btn_hover", 192, 64, "wood_hi", 20, cracks=2, seed=21),
        make("btn_pressed", 192, 64, "wood_lo", 20, cracks=2, shadow=2, seed=21),
        make("btn_primary", 192, 64, "red", 20, cracks=2, seed=22),
        make("btn_primary_hover", 192, 64, "red_hi", 20, cracks=2, seed=22),
        make("btn_primary_pressed", 192, 64, "red_lo", 20, cracks=2, shadow=2, seed=22),
        make("btn_danger", 192, 64, "red_dark", 20, cracks=3, seed=23),
        make("btn_input", 192, 64, "wood_dark", 20, cracks=1, shadow=0, seed=24),
        make("tab_on", 128, 48, "paper", 14, paper=True, cracks=0, shadow=3, seed=31),
        make("paper", 160, 96, "paper", 20, paper=True, cracks=1, seed=32),
        make("keycap", 48, 44, "cream", 12, paper=True, cracks=0, shadow=3, seed=33),
        make("track", 96, 22, "ink", 8, cracks=0, shadow=2, seed=41, grain=0.5),
        make("fill", 96, 18, "ochre", 7, cracks=0, shadow=0, seed=42, grain=0.5),
    ]
    knob("grabber", 22, 32, 51)
    print("UI skin:", len(made) + 1, "textures ->", OUT)


if __name__ == "__main__":
    main()
