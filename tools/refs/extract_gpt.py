"""Copies the GPT Image assets the game uses out of assets/gpt/*.zip (owner-provided packs).

Usage: python tools/refs/extract_gpt.py   (from the project root; idempotent)
Add a line to USED to bring in another image; the zips stay the source of truth.
"""
import io, os, zipfile
from PIL import Image, ImageOps


ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
T = "How_to_Drink_V10/tileable/"
USED = {  # destination (under assets/) : (zip name, path inside zip)
    "textures/wood_medium.png": ("How_to_Drink_V10", T + "wood/medium_planks.png"),
    "textures/wood_dark.png": ("How_to_Drink_V10", T + "wood/dark_planks.png"),
    "textures/wood_light.png": ("How_to_Drink_V10", T + "wood/light_planks.png"),
    "textures/wood_weathered.png": ("How_to_Drink_V10", T + "wood/weathered_planks.png"),
    "textures/sand.png": ("How_to_Drink_V10", T + "ground/sand_dunes.png"),
    "textures/street.png": ("How_to_Drink_V10", T + "ground/cracked_earth.png"),
    "ui/icons/money.png": ("How_to_Drink_Assets", "01_HUD/icons/money.png"),
    "ui/icons/reputation.png": ("How_to_Drink_Assets", "01_HUD/icons/reputation.png"),
    "ui/icons/clock.png": ("How_to_Drink_Assets", "01_HUD/icons/clock.png"),
    "ui/icons/open.png": ("How_to_Drink_Assets", "01_HUD/icons/saloon_open.png"),
    "ui/icons/closed.png": ("How_to_Drink_Assets", "01_HUD/icons/saloon_closed.png"),
    "ui/icons/hands_full.png": ("How_to_Drink_Assets", "01_HUD/icons/hands_full.png"),
    "ui/icons/objectives.png": ("How_to_Drink_Assets", "01_HUD/icons/objectives.png"),
    "ui/icons/drink_cactus_fizz.png": ("How_to_Drink_Assets_V2", "drinks/cactus_spirit.png"),
    "ui/icons/drink_sarsaparilla.png": ("How_to_Drink_Assets_V2", "drinks/wooden_mug.png"),
    "ui/icons/drink_golden_dust.png": ("How_to_Drink_V13", "legendary/sun.png"),
    "ui/icons/emote_anger.png": ("How_to_Drink_V7", "emotes/anger.png"),
    "ui/illustrations/town_sunset.png": ("How_to_Drink_V12", "How_to_Drink_V12/game_1080p/western_town_sunset.png"),
    "ui/illustrations/saloon_night.png": ("How_to_Drink_V12", "How_to_Drink_V12/game_1080p/saloon_night.png"),  # loading screen
    # interiors (scripts/world/interiors.gd): floors, wainscot, walls as palette-tinted detail maps
    "textures/parquet.png": ("How_to_Drink_V10", T + "ground/parquet.png"),
    "textures/stone_tiles.png": ("How_to_Drink_V10", T + "ground/stone_tiles.png"),
    "textures/vertical_wood.png": ("How_to_Drink_V10", T + "decor/vertical_wood.png"),
    "textures/red_bricks.png": ("How_to_Drink_V10", T + "walls/red_bricks.png"),
    "textures/stone_bricks.png": ("How_to_Drink_V10", T + "walls/stone_bricks.png"),
    "textures/gravel.png": ("How_to_Drink_V10", T + "ground/gravel.png"),
    # saloon v2: wallpaper stripes (tinted muted green in game)
    "textures/striped_fabric.png": ("How_to_Drink_V10", T + "fabric/red_striped_fabric.png"),
    # wanted posters: blank templates, names/rewards printed in game (customisable)
    **{"ui/posters/wanted_%d.png" % i: ("How_to_Drink_V3_Complete", "How_to_Drink_V3_Complete/B/wanted/wanted_0%d.png" % i) for i in (1, 2, 3, 4, 5, 6)},
    # shop plaques and wall decor (framed on 3D boards)
    **{"ui/signs/%s.png" % n: ("How_to_Drink_V3_Complete", "How_to_Drink_V3_Complete/A/signs/%s.png" % n)
       for n in ("bank", "hotel", "general_store", "sheriff", "stables", "barber", "saloon")},
    **{"ui/decor/%s.png" % n: ("How_to_Drink_V3_Complete", "How_to_Drink_V3_Complete/A/decor/%s.png" % n)
       for n in ("landscape", "bull_skull", "horseshoe", "darts", "sheriff_star", "poker")},
    # dialogue portraits (V6) matched to archetypes in scripts/data/archetypes.gd
    **{"ui/portraits/%s.png" % n: ("How_to_Drink_V6", "portraits/%s.png" % n)
       for n in ("sheriff", "gentleman", "merchant", "cowboy", "outlaw", "miner", "server", "bartender", "saloon_hostess")},
    # catalogue (scripts/data/catalog.gd): 40 V13 drinks, containers, ingredients
    **{"ui/drinks/%s_%s.png" % (fam, n): ("How_to_Drink_V13", "%s/%s.png" % (folder, n))
       for fam, folder, names in (
           ("beer", "beer", ("wheat", "frost", "sheriff", "clover", "classic", "amber", "longhorn", "dark")),
           ("whiskey", "whiskey", ("cactus", "cowboy", "barrel", "gold_star", "longhorn", "stallion", "mountain", "outlaw")),
           ("cocktail", "cocktails", ("copper_lime", "blue_tropical", "orange", "margarita", "sunrise", "cherry", "mint", "red_martini")),
           ("craft", "craft_spirits", ("chili", "vanilla", "moonshine", "honey", "herbal", "lavender", "agave", "cherry")),
           ("legendary", "legendary", ("royal", "fire", "skull", "vortex", "ice", "cosmic", "sun", "amethyst"))) for n in names},
    **{"ui/glass/%s.png" % n: ("How_to_Drink_V13", "glassware/%s.png" % n)
       for n in ("tankard", "pint", "wine", "snifter", "flask", "shot", "coupe", "rocks")},
    **{"ui/ingredients/%s.png" % n: ("How_to_Drink_V5", "How_to_Drink_V5/ingredients/%s.png" % n)
       for n in ("lime", "wheat", "orange", "cinnamon", "cherries", "hops", "vanilla", "grapes", "blueberries", "sugar")},
    "ui/ingredients/chili.png": ("How_to_Drink_V5", "How_to_Drink_V5/food/chili.png"),
    "ui/ingredients/coffee.png": ("How_to_Drink_V5", "How_to_Drink_V5/food/coffee.png"),
    "ui/ingredients/cacao.png": ("How_to_Drink_V5", "How_to_Drink_V5/food/cacao.png"),
    "ui/ingredients/mint.png": ("How_to_Drink_Assets_V2", "ingredients/mint.png"),
    **{"ui/map/%s.png" % n: ("How_to_Drink_V11", "How_to_Drink_V11/markers/%s.png" % n) for n in ("saloon", "money", "star", "help", "quest", "pin", "settings", "combat", "mining")},
    **{"ui/map/loc_%s.png" % n: ("How_to_Drink_V11", "How_to_Drink_V11/locations/%s.png" % n) for n in ("supplies", "church", "wagon", "water_tower", "windmill")},
    "ui/map/tracks.png": ("How_to_Drink_V11", "How_to_Drink_V11/minimap/tracks.png"),
    "ui/map/focus.png": ("How_to_Drink_V11", "How_to_Drink_V11/minimap/focus.png"),
    # progression (scripts/data/progression.gd)
    **{"ui/progress/skill_%s.png" % n: ("How_to_Drink_V9", "How_to_Drink_V9/skills/%s.png" % n) for n in ("speed", "earnings", "advertising", "negotiation", "style", "storage", "luck", "repair", "reputation", "accuracy", "customers", "serving")},
    **{"ui/progress/rank_%s.png" % n: ("How_to_Drink_V9", "How_to_Drink_V9/ranks/%s.png" % n) for n in ("novice", "bartender", "manager", "legend", "owner", "notable")},
    **{"ui/progress/ach_%s.png" % n: ("How_to_Drink_V9", "How_to_Drink_V9/achievements/%s.png" % n) for n in ("wealth", "cowboy", "serve", "accuracy", "saloon", "customers")},
    **{"ui/progress/rarity_%s.png" % n: ("How_to_Drink_V9", "How_to_Drink_V9/rarity/%s.png" % n) for n in ("common", "rare", "epic", "legendary")},
    **{"ui/progress/medal_%s.png" % n: ("How_to_Drink_V9", "How_to_Drink_V9/medals/%s.png" % n) for n in ("gold", "silver", "bronze", "epic", "crown")},
    # mini-games (scripts/ui/minigames.gd): V8 cards (no stakes), dartboard
    **{"ui/cards/%s_%s.png" % (su, r): ("How_to_Drink_V8", "deck/%s_%s.png" % (su, r))
       for su in ("clubs", "spades", "hearts", "diamonds") for r in ("a", "2", "3", "4", "5", "6", "7", "8", "9", "10", "j", "q", "k")},
    "ui/cards/back.png": ("How_to_Drink_V8", "cards_extra/back.png"),
    "ui/cards/dartboard.png": ("How_to_Drink_V8", "minigames/dartboard.png"),
    # furniture icons (scripts/data/furniture.gd)
    **{"ui/furniture/%s.png" % n: ("How_to_Drink_Assets_V2", "decor/%s.png" % n) for n in ("cactus", "barrel", "lantern", "cowboy_hat", "crate", "rope", "wagon_wheel")},
    "ui/furniture/mirror.png": ("How_to_Drink_V3_Complete", "How_to_Drink_V3_Complete/A/decor/mirror.png"),
    **{"ui/fx/%s.png" % n: ("How_to_Drink_V7", "%s/%s.png" % (d, n)) for d, n in (("particles", "dust_cloud"), ("particles", "smoke_puffs"), ("particles", "smoke_curl"), ("particles", "wind_gust"),
        ("drinks", "liquid_splash"), ("drinks", "beer_foam"), ("environment", "sparkle_trail"), ("environment", "smoke_wisps"), ("emotes", "sparkles"), ("motion", "dust_trail"))},
    "ui/map/world_map.png": ("How_to_Drink_V11", "How_to_Drink_V11/maps/world_map.png"),
}


ROTATE = {"textures/striped_fabric.png"}


def extract() -> None:
    for dest, (zname, inner) in USED.items():
        out = os.path.join(ROOT, "assets", dest)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        with zipfile.ZipFile(os.path.join(ROOT, "assets", "gpt", zname + ".zip")) as z:
            data = z.read(inner)
        if dest.startswith("textures/"):
            # grey detail map averaging ~0.85: Godot multiplies it by the palette colour (Visuals.textured)
            g = ImageOps.grayscale(Image.open(io.BytesIO(data)))
            mean = sum(i * n for i, n in enumerate(g.histogram())) / (g.width * g.height)
            g = g.point(lambda v: min(255, int(255 * 0.85 * (0.6 + 0.4 * v / mean))))
            if dest in ROTATE:  # stripes must run vertically on walls (triplanar keeps image axes)
                g = g.rotate(90, expand=True)
            g.save(out)
        else:
            with open(out, "wb") as f:
                f.write(data)
    print("extracted", len(USED))


if __name__ == "__main__":
    extract()
