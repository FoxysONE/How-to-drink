"""Before/after board for the environment look pass: docs/look/board.jpg (+ board_profiles.jpg).
Usage: python tools/refs/look_board.py   (after tools/capture_look.ps1 before / after)"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = os.path.join(ROOT, "docs", "look")
W, H = 640, 360


def board(rows, cols, out):
    img = Image.new("RGB", (W * len(cols), (H + 28) * len(rows) + 28), (30, 22, 18))
    d = ImageDraw.Draw(img)
    for c, (label, _) in enumerate(cols):
        d.text((c * W + 10, 8), label, fill=(240, 225, 200))
    for r, (shot, title) in enumerate(rows):
        y = 28 + r * (H + 28)
        d.text((10, y + 6), title, fill=(240, 200, 120))
        for c, (_, folder) in enumerate(cols):
            p = os.path.join(D, folder, shot + ".png")
            if os.path.exists(p):
                img.paste(Image.open(p).convert("RGB").resize((W, H)), (c * W, y + 24))
    img.save(os.path.join(D, out), quality=88)


shots = [("q3_1736_wide", "Golden hour 17:36 - wide town + train"), ("q3_1736_street", "Golden hour - main street"),
         ("q3_1736_train", "Golden hour - railway"), ("q3_1230_wide", "Noon 12:30 - wide"),
         ("q3_0700_wide", "Morning 07:00"), ("q3_1900_wide", "Dusk 19:00"), ("q3_2200_street", "Night 22:00")]
board(shots, [("BEFORE", "before"), ("AFTER", "after")], "board.jpg")
board([("q3_1736_wide", "Ultra"), ("q0_1736_wide", "Low"), ("q3_1736_street", "Ultra"), ("q0_1736_street", "Low")],
      [("BEFORE", "before"), ("AFTER", "after")], "board_profiles.jpg")
print("boards ->", D)
