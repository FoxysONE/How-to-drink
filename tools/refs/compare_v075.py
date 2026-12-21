"""Labelled Claude vs Codex boards from tests/compare_bench (docs/compare/v075/pair_*.png).
Usage: python tools/refs/compare_v075.py  -> docs/compare/v075/board_characters.jpg, board_faces.jpg, board_animals.jpg"""
import os, sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = os.path.join(ROOT, "docs", "compare", "v075")
CHARS = [("cowboy", "cowboy"), ("sheriff", "sheriff"), ("hotelier", "bartender"), ("merchant", "merchant"), ("miner", "miner"),
         ("traveler", "traveler"), ("postal_clerk", "clerk"), ("farmer", "farmer"), ("musician", "musician"), ("commoner", "villager")]
ANIMALS = [("dog", "dog"), ("cat", "cat"), ("chicken", "hen"), ("cow", "cow"), ("horse", "horse")]


def board(files, labels, out, crop, cols=5, cw=380):
    ims = []
    for f in files:
        im = Image.open(os.path.join(D, f)).convert("RGB")
        w, h = im.size
        im = im.crop((int(w * crop[0]), int(h * crop[1]), int(w * crop[2]), int(h * crop[3])))
        ims.append(im.resize((cw, int(cw * im.height / im.width))))
    ch = ims[0].height
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cw, rows * (ch + 26)), (29, 25, 22))
    d = ImageDraw.Draw(sheet)
    for i, (im, lab) in enumerate(zip(ims, labels)):
        x, y = (i % cols) * cw, (i // cols) * (ch + 26)
        sheet.paste(im, (x, y + 22))
        d.text((x + 6, y + 5), lab, fill=(241, 230, 207))
    sheet.save(os.path.join(D, out), quality=88)
    print("BOARD", out)


if sys.argv[1:] == ["lighting"]: # tools/capture_light.ps1: rows = view x hour, columns = low / medium / high / ultra
    L = os.path.join(ROOT, "asset_review", "light")
    rows = [(v, h) for v in ("street", "saloon", "bank") for h in (11, 18, 22)]
    files = [os.path.join(L, "q%d_%02d_%s.png" % (q, h, v)) for v, h in rows for q in range(4)]
    labels = ["%s %s - %s" % (v, {11: "day 11h", 18: "sunset 18h", 22: "night 22h"}[h], ("low", "medium", "high", "ultra")[q]) for v, h in rows for q in range(4)]
    board(files, labels, "board_lighting.jpg", (0.0, 0.0, 1.0, 1.0), cols=4)
    sys.exit()

board(["pair_%s_body.png" % a for a, _ in CHARS], ["%s:  Codex %s (left) | Claude (right)" % (a, b) for a, b in CHARS], "board_characters.jpg", (0.22, 0.0, 0.78, 1.0))
board(["pair_%s_face.png" % a for a, _ in CHARS], ["%s: Codex (left) | Claude (right)" % a for a, _ in CHARS], "board_faces.jpg", (0.1, 0.05, 0.9, 0.85))
board(["pair_%s.png" % a for a, _ in ANIMALS], ["%s: Codex %s (left) | Claude (right)" % (a, b) for a, b in ANIMALS], "board_animals.jpg", (0.05, 0.1, 0.95, 0.9))
