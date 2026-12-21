"""Assembles docs/forge/thumbs/*.png into one labelled sheet per family (docs/forge/<family>.png).

    python tools/forge/contact_sheet.py
"""
import json, os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
man = json.load(open(os.path.join(ROOT, "assets", "models", "MANIFEST.json"), encoding="utf-8"))
thumbs = os.path.join(ROOT, "docs", "forge", "thumbs")
fams = {}
for name, e in man.items():
    if os.path.exists(os.path.join(thumbs, name + ".png")):
        fams.setdefault(e["family"], []).append((name, e))
for fam, items in fams.items():
    cols = min(6, len(items))
    rows = (len(items) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * 256, rows * 286), (43, 39, 36))
    dr = ImageDraw.Draw(sheet)
    for i, (name, e) in enumerate(items):
        x, y = (i % cols) * 256, (i // cols) * 286
        sheet.paste(Image.open(os.path.join(thumbs, name + ".png")).convert("RGB"), (x, y))
        col = (239, 227, 200) if e["within_budget"] else (232, 115, 90)
        dr.text((x + 6, y + 262), "%s  %d/%d tris" % (name, e["tris"], e["budget"]), fill=col)
    sheet.save(os.path.join(ROOT, "docs", "forge", fam + ".png"))
    print("SHEET", fam, len(items))
