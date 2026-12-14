"""Hotbar slot skin from the owner's parchment medallion (art_src/ui/hotbar_slot_source.png).

Cuts the black backdrop away (flood fill from the border, soft edge), crops to the medallion, and writes
assets/ui/skin/hotbar_slot.png plus hotbar_slot_on.png (the same with a gold halo for the slot in hand).
Run: python tools/textures/make_hotbar_slot.py   (needs Pillow)
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hotbar_slot_source.png"
OUT = ROOT / "assets/ui/skin"
SIZE = 160   # output square, px
HALO = 10    # gold halo width on the selected skin, px (inside SIZE)
GOLD = (236, 202, 130)


def cut(im: Image.Image) -> Image.Image:
    rgb = im.convert("RGB")
    lum = rgb.convert("L")
    # backdrop = near-black pixels connected to the border
    mark = lum.point(lambda v: 255 if v < 28 else 0)
    w, h = mark.size
    fill = mark.copy()
    for seed in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        if fill.getpixel(seed) == 255:
            ImageDraw.floodfill(fill, seed, 128)
    back = fill.point(lambda v: 255 if v == 128 else 0)
    alpha = ImageChops.invert(back).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.6))
    out = rgb.copy()
    out.putalpha(alpha)
    return out.crop(alpha.point(lambda v: 255 if v > 8 else 0).getbbox())


def square(im: Image.Image, inner: int) -> Image.Image:
    s = max(im.size)
    pad = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    pad.paste(im, ((s - im.width) // 2, (s - im.height) // 2))
    pad = pad.resize((inner, inner), Image.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.paste(pad, ((SIZE - inner) // 2, (SIZE - inner) // 2))
    return canvas


def main() -> None:
    med = cut(Image.open(SRC))
    inner = SIZE - 2 * HALO
    plain = square(med, inner)
    plain.save(OUT / "hotbar_slot.png")
    a = plain.split()[-1]
    glow = a.filter(ImageFilter.MaxFilter(2 * HALO - 1)).filter(ImageFilter.GaussianBlur(HALO * 0.45))
    halo = Image.new("RGBA", (SIZE, SIZE), GOLD + (0,))
    halo.putalpha(glow.point(lambda v: int(v * 0.95)))
    on = Image.alpha_composite(halo, plain)
    on.save(OUT / "hotbar_slot_on.png")
    print("hotbar_slot.png / hotbar_slot_on.png", plain.size)


if __name__ == "__main__":
    main()
