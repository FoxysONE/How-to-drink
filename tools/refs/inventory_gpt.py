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


def main() -> None:
    scripts = ""
    for d, _, files in os.walk(os.path.join(ROOT, "scripts")):
        for f in files:
            if f.endswith(".gd"):
                scripts += open(os.path.join(d, f), encoding="utf-8").read()
    used = {}  # (zip, inner) -> dest, only when the extracted file is referenced by code
    for dest, (zname, inner) in USED.items():
        base = os.path.splitext(os.path.basename(dest))[0]
        if dest in scripts or re.search(r'"%s"' % re.escape(base), scripts) or base in scripts:
            used[(zname, inner)] = dest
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
            if (pack, inner) in used:
                status, usage = "integrated", "assets/" + used[(pack, inner)]
            elif h in seen:
                status, usage = "duplicate", "same bytes as " + seen[h]
            else:
                usage = ""
            seen.setdefault(h, "%s/%s" % (pack, inner))
            rows.append([pack, inner, typ, func, usage or "unused", da, integ, status])
    out = os.path.join(ROOT, "docs", "ASSET_INVENTORY.csv")
    with open(out, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["pack", "path", "type", "function", "current_use", "da_fit", "possible_integration", "status"])
        w.writerows(rows)
    total = collections.Counter(r[7] for r in rows)
    print("files:", len(rows), dict(total))
    for pack in sorted({r[0] for r in rows}):
        c = collections.Counter(r[7] for r in rows if r[0] == pack)
        print("  %-28s %s" % (pack, dict(c)))


if __name__ == "__main__":
    main()
