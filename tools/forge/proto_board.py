"""Comparison boards for the character prototypes (docs/characters_proto/boards/).

    python tools/forge/proto_board.py

Needs the Blender renders (tools/forge/render_proto.py) and the Godot captures (tools/proto_bench.ps1 studio/world).
One board per variant (current game character, How to Fish capture, owner's style sheet, Blender, Godot, wireframe,
expressions, in-game) and one overview board with the three variants side by side.
"""
import json, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = os.path.join(ROOT, "docs", "characters_proto")
BL, GD, RF, OUT = (os.path.join(D, x) for x in ("blender", "godot", "refs", "boards"))
os.makedirs(OUT, exist_ok=True)
NAMES = {"a": "A - RAW", "b": "B - GOOFY", "c": "C - WESTERN", "d": "D - SHEET MATCH"}
EXPR = ["neutral", "surprised", "confused", "annoyed", "satisfied", "tired", "side", "drunk"]
BG, INK, PAPER = (52, 38, 30), (240, 226, 200), (226, 205, 170)
stats = json.load(open(os.path.join(D, "stats.json"), encoding="utf-8"))


def font(n):
    try:
        return ImageFont.truetype("arialbd.ttf", n)
    except OSError:
        return ImageFont.load_default(size=n)


def tile(path, w, h, crop=None):
    im = Image.open(path).convert("RGB")
    if crop:  # fractions (l, t, r, b)
        W, H = im.size
        im = im.crop((int(crop[0] * W), int(crop[1] * H), int(crop[2] * W), int(crop[3] * H)))
    im.thumbnail((w, h))
    out = Image.new("RGB", (w, h), PAPER)
    out.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    return out


def row(sheet, dr, y, label, items, w, h, x0=20):
    dr.text((x0, y), label, fill=INK, font=font(26))
    y += 36
    for i, (cap, path, crop) in enumerate(items):
        x = x0 + i * (w + 12)
        if os.path.exists(path):
            sheet.paste(tile(path, w, h, crop), (x, y))
        dr.text((x + 6, y + h + 4), cap, fill=INK, font=font(18))
    return y + h + 34


FACE = (0.2, 0.0, 0.8, 0.85)
BODY = (0.22, 0.05, 0.78, 0.95)
for k, name in NAMES.items():
    W = 6 * 300 + 5 * 12 + 40
    sheet = Image.new("RGB", (W, 2350), BG)
    dr = ImageDraw.Draw(sheet)
    s = stats.get(k, {})
    dr.text((20, 16), "HOW TO DRINK - cowboy prototype %s" % name, fill=INK, font=font(40))
    dr.text((20, 66), "%d tris, %d parts, %d material keys, %.2f m with hat. Flat shading, matte, one merged surface in game."
            % (s.get("tris", 0), s.get("parts", 0), len(s.get("materials", [])), s.get("height_m", 0)), fill=INK, font=font(20))
    y = 110
    y = row(sheet, dr, y, "1. Compare: current game / How to Fish / owner sheet / new (Blender) / new (Godot)", [
        ("current game cowboy", os.path.join(GD, "current_face.png"), FACE),
        ("How to Fish (capture)", os.path.join(RF, "how_to_fish_capture.png"), (0.05, 0.15, 0.45, 0.62)),
        ("owner style sheet", os.path.join(RF, "owner_style_sheet.png"), (0.0, 0.18, 0.25, 0.65)),
        ("owner sheet, full", os.path.join(RF, "owner_style_sheet.png"), (0.36, 0.0, 0.62, 1.0)),
        ("new - Blender", os.path.join(BL, "%s_face.png" % k), None),
        ("new - Godot", os.path.join(GD, "%s_face.png" % k), FACE)], 300, 340)
    y = row(sheet, dr, y, "2. Blender orthographic + three-quarter + wireframe", [
        ("front", os.path.join(BL, "%s_front.png" % k), None), ("side", os.path.join(BL, "%s_side.png" % k), None),
        ("back", os.path.join(BL, "%s_back.png" % k), None), ("three-quarter", os.path.join(BL, "%s_threequarter.png" % k), (0.25, 0.15, 0.75, 0.85)),
        ("wire front", os.path.join(BL, "%s_wire_front.png" % k), None), ("wire face", os.path.join(BL, "%s_wire_face.png" % k), None)], 300, 380)
    y = row(sheet, dr, y, "3. Godot (game materials): full, three-quarter, side; in game day and night", [
        ("full", os.path.join(GD, "%s_full.png" % k), BODY), ("three-quarter", os.path.join(GD, "%s_threequarter.png" % k), BODY),
        ("side", os.path.join(GD, "%s_side.png" % k), BODY), ("saloon, day", os.path.join(GD, "world_day_saloon.png"), (0.25, 0.3, 0.75, 0.85)),
        ("street, day", os.path.join(GD, "world_day_street.png"), (0.3, 0.35, 0.72, 0.78)),
        ("street, night", os.path.join(GD, "world_night_street.png"), (0.38, 0.4, 0.78, 0.8))], 300, 380)
    W8 = (W - 40 - 7 * 12) // 8
    y = row(sheet, dr, y, "4. Expressions (FaceRig: pupils, lids, jaw, head tilt)", [
        (e, os.path.join(GD, "expr_%s_%s.png" % (k, e)), (0.25, 0.05, 0.75, 0.75)) for e in EXPR], W8, 230)
    y = row(sheet, dr, y, "5. Poses in Godot (current, A, B, C side by side)", [
        (p, os.path.join(GD, "pose_%s.png" % p), (0.0, 0.18, 1.0, 0.85)) for p in ("sit", "walk", "drink", "cheer", "angry", "drunk")], 300, 230)
    sheet = sheet.crop((0, 0, W, y + 10))
    sheet.save(os.path.join(OUT, "board_%s.png" % k))
    print("BOARD", k)

# overview: the variants side by side
W = len(NAMES) * 520 + (len(NAMES) - 1) * 16 + 40
sheet = Image.new("RGB", (W, 1900), BG)
dr = ImageDraw.Draw(sheet)
dr.text((20, 16), "HOW TO DRINK - ugly low-poly cowboy: %d prototypes" % len(NAMES), fill=INK, font=font(40))
y = 80
for label, fn, crop, h in (("Blender three-quarter", lambda k: os.path.join(BL, "%s_threequarter.png" % k), (0.25, 0.15, 0.75, 0.85), 560),
                           ("Godot face", lambda k: os.path.join(GD, "%s_face.png" % k), FACE, 440),
                           ("Blender wireframe", lambda k: os.path.join(BL, "%s_wire_threequarter.png" % k), (0.25, 0.15, 0.75, 0.85), 560)):
    dr.text((20, y), label, fill=INK, font=font(24))
    y += 32
    for i, k in enumerate(NAMES):
        x = 20 + i * 536
        sheet.paste(tile(fn(k), 520, h, crop), (x, y))
        dr.text((x + 8, y + 8), "%s  %d tris" % (NAMES[k], stats[k]["tris"]), fill=(60, 40, 30), font=font(24))
    y += h + 20
sheet = sheet.crop((0, 0, W, y))
sheet.save(os.path.join(OUT, "board_overview.png"))
print("BOARD overview")

# D next to the owner's sheet, same layout: hero, head close-up, turnaround, expressions
ref = Image.open(os.path.join(RF, "owner_style_sheet.png")).convert("RGB")
ref.thumbnail((1500, 1130))
W, H = 1500 + 1500 + 60, 1200
sheet = Image.new("RGB", (W, H), BG)
dr = ImageDraw.Draw(sheet)
dr.text((20, 14), "Owner's style sheet", fill=INK, font=font(32))
dr.text((1540, 14), "Prototype D: Blender (hero, head, turnaround) + Godot (expressions)", fill=INK, font=font(32))
sheet.paste(ref, (20, 60))
X = 1540
sheet.paste(tile(os.path.join(BL, "d_hero.png"), 520, 700, (0.15, 0.05, 0.85, 0.85)), (X, 60))
sheet.paste(tile(os.path.join(BL, "d_hero_face.png"), 420, 420, (0.05, 0.0, 0.95, 0.9)), (X + 540, 60))
for i, v in enumerate(("front", "side", "back")):
    sheet.paste(tile(os.path.join(BL, "d_%s.png" % v), 170, 270, (0.2, 0.02, 0.8, 1.0)), (X + 540 + i * 180, 490))
for i, e in enumerate(("neutral", "drunk", "surprised", "annoyed", "tired")):
    sheet.paste(tile(os.path.join(GD, "expr_d_%s.png" % e), 280, 300, (0.22, 0.05, 0.78, 0.75)), (X + i * 292, 790))
    dr.text((X + i * 292 + 6, 1094), e, fill=INK, font=font(20))
sheet.save(os.path.join(OUT, "board_d_vs_sheet.png"))
print("BOARD d_vs_sheet")
