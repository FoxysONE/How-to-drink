"""Inventory of every image in the GPT packs (assets/gpt/*.zip) with its real usage in the game.

Usage: python tools/refs/inventory_gpt.py   (from the project root)
Writes docs/ASSET_INVENTORY.csv (one row per file) and prints a summary per pack and status.
"Integrated" means: listed in extract_gpt.USED AND its extracted file is referenced by a script.
"""
import csv, hashlib, os, re, sys, zipfile, collections

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extract_gpt import USED  # noqa: E402

# (regex on "zip/inner path", type, function, DA fit, default status, possible integration)
# First match wins. Status: to_integrate | reference | rejected (integrated/duplicate are computed).
RULES = [
    (r"\.(txt|json)$", "metadata", "pack readme / manifest", "n/a", "reference", "none"),
    (r"preview\.jpg$|(^|/)source\.png$|00_Source/", "contact sheet", "pack preview / source sheet", "n/a", "reference", "none (sheet of the other files)"),
    (r"examples/|hud_examples/", "UI mockup", "layout example", "ok", "reference", "HUD layout reference"),
    (r"V4/", "concept art", "2D concept of building/furniture/prop", "ok (style target)", "reference", "modelling reference for tools/blender props"),
    (r"turnaround/|mannequins/", "concept art", "character turnaround / body types", "ok (style target)", "reference", "character remodel reference"),
    (r"revolver|holster|dynamite|crossed_guns|revolvers", "icon", "weapon/explosive", "conflicts with non-lethal tone", "rejected", "none (non-lethal game)"),
    (r"skull_rum|red_skull|outlaw_whiskey|sheriff_bourbon|blue_agave|vodka|whiskey|bourbon|tequila|rum\.png|gin\.png|rye\.png|brandy|moonshine|beer|wine", "icon", "real-spirit style drink art", "ok (rename as fictional drink)", "to_integrate", "future fictional drinks (menu, cellar)"),
    (r"V3_Complete/./wanted", "illustration", "wanted poster", "ok", "to_integrate", "sheriff board and saloon walls (texture on 3D poster)"),
    (r"V3_Complete/./signs", "sign", "shop sign / plaque", "ok", "to_integrate", "building plaques (texture on 3D board)"),
    (r"V3_Complete/./(labels|badges)", "label", "bottle label / badge", "ok", "to_integrate", "bottle labels, reputation badges"),
    (r"V3_Complete/./(decor|ornaments)", "decor sprite", "wall decor / UI ornament", "ok", "to_integrate", "interior wall decor, UI dividers"),
    (r"V10/tileable/", "tileable texture", "material detail map", "ok (tint by palette)", "to_integrate", "interior/exterior surfaces (Visuals.textured)"),
    (r"V10/textures/", "texture (non tileable)", "material swatch", "ok", "duplicate", "use the tileable version"),
    (r"V11/(markers|flags)", "icon", "map marker", "ok", "to_integrate", "town map and minimap markers"),
    (r"V11/(locations|maps|minimap)", "icon/illustration", "map location / map art", "ok", "to_integrate", "town map"),
    (r"V11/equipment", "icon", "exploration equipment", "ok", "to_integrate", "inventory / collections"),
    (r"V12/", "illustration", "key art 1080p", "ok", "to_integrate", "loading screen, menus, Steam"),
    (r"V13/", "icon", "drink / glassware icon", "ok (fictional names)", "to_integrate", "drink menu, collection book"),
    (r"V5/(drinks|food|ingredients|materials|props)", "icon", "item icon", "ok", "to_integrate", "shop catalogue, inventory, cellar"),
    (r"V6/portraits", "portrait", "character portrait", "ok", "to_integrate", "dialogue portraits"),
    (r"V6/expressions", "portrait", "expression variant", "ok", "to_integrate", "dialogue reactions"),
    (r"V6/(characters|accessories)", "sprite", "character / accessory sprite", "ok", "to_integrate", "recruitment cards, wardrobe"),
    (r"V7/", "sprite", "VFX / emote / status", "ok", "to_integrate", "customer feedback above heads"),
    (r"V8/(deck|cards_extra)", "sprite", "playing card", "ok (score only)", "to_integrate", "card mini-game (no real money)"),
    (r"V8/chips", "sprite", "poker chips", "gambling look: score only", "to_integrate", "mini-game score tokens only"),
    (r"V8/", "sprite", "dice / mini-game / reward", "ok (score only)", "to_integrate", "mini-games and rewards"),
    (r"V9/", "icon", "achievement / medal / rank / skill / level", "ok", "to_integrate", "progression, achievements, skills"),
    (r"Assets_V2/(cursors)", "UI", "cursor", "ok", "to_integrate", "menu cursor"),
    (r"Assets_V2/", "icon/UI", "drink, ingredient, panel, management icon", "ok", "to_integrate", "management UI, shop, inventory"),
    (r"Assets/", "icon/UI", "HUD icon, button, inventory tile, meter", "ok", "to_integrate", "HUD and UI restyle"),
]


# The 7 statuses of the V0.7 inventory (one per file, with a justification):
#   used          extracted AND referenced by game code (code_ref says where)
#   ready         clean file whose destination system exists in the game; can be wired as is
#   needs_retouch usable once fixed: bad cut-out (halo / not cut / cropped) or real-world naming to rename
#   3d_reference  concept art / turnarounds that guide the Blender generators, never shown in game
#   future        good file for a system the game does not have yet (wardrobe, exploration, cursors...)
#   duplicate     same bytes as another file, or a pack sheet repeating the individual files
#   rejected      conflicts with the game (weapons, gambling look) or is not an image
FUTURE = re.compile(r"V6/(characters|accessories)|V11/equipment|Assets_V2/cursors|V8/(chips|cards_extra)|V8/(?!deck)")
NO_CUT_NEEDED = ("illustration", "tileable texture", "texture (non tileable)", "concept art", "contact sheet", "UI mockup", "icon/illustration")


def cut_quality(img, typ):
    """Automatic cut-out check on a 128 px copy: clean / halo / not_cut / cropped / soft_edges / full_bleed."""
    if typ in NO_CUT_NEEDED:
        return "full_bleed"
    from PIL import Image
    im = img.convert("RGBA")
    im.thumbnail((128, 128))
    w, h = im.size
    px = im.load()
    alpha = [px[x, y][3] for y in range(h) for x in range(w)]
    if min(alpha) > 250:
        c = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
        flat = max(abs(a[i] - c[0][i]) for a in c for i in range(3)) < 12
        return "not_cut" if flat else "full_bleed"
    border = [px[x, 0][3] for x in range(w)] + [px[x, h - 1][3] for x in range(w)] + [px[0, y][3] for y in range(h)] + [px[w - 1, y][3] for y in range(h)]
    if sum(1 for a in border if a > 128) > 0.15 * len(border):
        return "edge_to_edge"  # panels, bars and plaques fill their canvas by design (checked visually)
    edge, light, soft, solid = 0, 0, 0, 0
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a > 200:
                solid += 1
                if min(px[x + dx, y + dy][3] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 20:
                    edge += 1
                    if min(r, g, b) > 225:
                        light += 1
            elif a > 20:
                soft += 1
    if edge and light > 0.35 * edge:
        return "halo"
    if solid and soft > 0.6 * solid:
        return "soft_glow"  # VFX glows are soft on purpose (checked visually)
    return "clean"


# Findings of the visual review of flagged files (docs/compare/gpt_flags.png): appended to the justification.
NOTES = {
    "V12/": "key art shows card tables and poker chips: crop out the chips before any store/marketing use",
    "decor/poker": "POKER plaque: tally marks only (no money), kept as decor; owner to confirm tone",
}


def classify(key, typ, status, cut, integ):
    """-> (status7, justification) for a file that is not used and not a byte duplicate."""
    if status == "rejected":
        return "rejected", "conflicts with the non-lethal, no-gambling tone" if typ != "metadata" else "not an image"
    if typ == "metadata":
        return "rejected", "pack readme / manifest, not a game asset"
    if typ == "contact sheet":
        return "duplicate", "pack sheet that repeats the individual files"
    if status == "reference":
        if typ == "concept art":
            return "3d_reference", "style and proportion target for the Blender generators"
        return "3d_reference", "layout reference only (" + typ + ")"
    if "chips" in key:
        return "rejected", "poker-chip look reads as gambling; the mini-games use their own score tokens"
    if "real-spirit" in typ or "rename" in integ or re.search(r"whiskey|bourbon|tequila|vodka|rum|gin|brandy|moonshine", key):
        return "needs_retouch", "real-spirit label: rename/repaint as a fictional drink before use"
    if cut in ("halo", "not_cut"):
        return "needs_retouch", "cut-out check: " + cut
    if status == "duplicate":
        return "duplicate", "same content in another format (use the tileable version)"
    if FUTURE.search(key):
        return "future", "no game system yet for: " + integ
    return "ready", "clean file, destination exists: " + integ


def main() -> None:
    import io
    from PIL import Image
    code = {}
    for sub in ("scripts", "tests"):
        for d, _, files in os.walk(os.path.join(ROOT, sub)):
            for f in files:
                if f.endswith(".gd"):
                    code[os.path.relpath(os.path.join(d, f), ROOT).replace("\\", "/")] = open(os.path.join(d, f), encoding="utf-8").read()
    scripts = "".join(code.values())

    def where(dest):
        base = os.path.splitext(os.path.basename(dest))[0]
        stem = re.sub(r"_?\d+$", "", base)
        for path, txt in code.items():
            if dest in txt or '"%s"' % base in txt:
                return path
        for path, txt in code.items():  # paths built at run time ("wanted_%d", "%s.png")
            if os.path.dirname(dest) in txt and (stem in txt or "%s" in txt or "%d" in txt):
                return path
        return ""

    used = {}  # (zip, inner) -> (dest, code file), only when the extracted file is referenced by code
    for dest, (zname, inner) in USED.items():
        base = os.path.splitext(os.path.basename(dest))[0]
        if dest in scripts or re.search(r'"%s"' % re.escape(base), scripts) or base in scripts:
            used[(zname, inner)] = (dest, where(dest))
    rows, seen = [], {}
    for zn in sorted(f for f in os.listdir(os.path.join(ROOT, "assets", "gpt")) if f.endswith(".zip")):
        z = zipfile.ZipFile(os.path.join(ROOT, "assets", "gpt", zn))
        pack = zn[:-4]
        for inner in sorted(z.namelist()):
            if inner.endswith("/"):
                continue
            data = z.read(inner)
            h = hashlib.md5(data).hexdigest()
            key = pack.replace("How_to_Drink_", "") + "/" + inner.replace(pack + "/", "")
            rule = next((r for r in RULES if re.search(r[0], key)), None)
            typ, func, da, status, integ = rule[1:] if rule else ("other", "?", "?", "reference", "?")
            wd = ht = ""
            alpha, cut = "", "n/a"
            if inner.lower().endswith((".png", ".jpg", ".jpeg", ".webp")):
                img = Image.open(io.BytesIO(data))
                wd, ht = img.size
                alpha = "yes" if img.mode in ("RGBA", "LA", "PA") or "transparency" in img.info else "no"
                cut = cut_quality(img, typ)
            dest, ref = "", ""
            if (pack, inner) in used:
                dest, ref = used[(pack, inner)]
                st7, why = "used", "integrated in game"
                dest = "assets/" + dest
            elif h in seen:
                st7, why = "duplicate", "same bytes as " + seen[h]
            else:
                st7, why = classify(key, func if "real-spirit" in func else typ, status, cut, integ)
                dest = integ if st7 in ("ready", "future", "needs_retouch") else ""
            why += "".join("; " + v for k, v in NOTES.items() if k in key and wd)
            seen.setdefault(h, "%s/%s" % (pack, inner))
            rows.append(["G%04d" % (len(rows) + 1), pack, inner, typ, func, wd, ht, alpha, cut, da, st7, dest, ref, why])
    out = os.path.join(ROOT, "docs", "ASSET_INVENTORY.csv")
    with open(out, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["id", "pack", "path", "type", "function", "width", "height", "alpha", "cut_quality", "da_fit",
                    "status", "destination", "code_ref", "justification"])
        w.writerows(rows)
    total = collections.Counter(r[10] for r in rows)
    print("files:", len(rows), dict(total))
    print("cut:", dict(collections.Counter(r[8] for r in rows)))
    for pack in sorted({r[1] for r in rows}):
        c = collections.Counter(r[10] for r in rows if r[1] == pack)
        print("  %-28s %s" % (pack, dict(c)))


if __name__ == "__main__":
    main()
