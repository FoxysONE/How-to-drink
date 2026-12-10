"""Review queue for V1 GPT flags. Work on copies and preserve source dimensions."""
import csv
from io import BytesIO
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

from PIL import Image, ImageDraw

from pipeline import DOCS, ROOT, STAGING
from forge import csv_write, sheet

STAGE=STAGING/"sprites"
REPORT=DOCS/"sprite-review"
V1=ROOT/"docs/asset-forge/gpt-inventory.csv"
SAFE_FRAMES={"small_source_review","possible_embedded_text_review","fixed_ui_value_confirmed","embedded_reward_value"}
EXAMPLES=("hud_examples/","/examples/","wanted_originals/","source/","previews/","/preview.")
DECOR_TEXT=("label","wanted","banner","sign","rank","achievement","poster","menu")
SHARP_SLICES=("glassware","icons","sprites","ingredients","emotes","markers","fx","dice","chips")


def label(row, image):
    member=row["member"].lower()
    flags=row["flags"].split(" | ")
    if "fixed_ui_value_confirmed" in flags or "embedded_reward_value" in flags or any(x in member for x in EXAMPLES):
        return "reference_only", "Layout, illustration or value embedded in the image"
    if "visible_incomplete_contour" in flags:
        return "exclude_pending_redraw", "Incomplete outline visible in the sheet"
    if row["similar_candidate"]:
        return "compare_duplicates", "Keep both rasters until alternate framing or dimensions are confirmed"
    if image.getchannel("A").getbbox() is None:
        return "exclude_pending_redraw", "Empty alpha channel"
    if "alpha_touches_edge" in flags or "concept_tile_tight_crop" in flags:
        return "review_crop", "Silhouette touches an edge or source framing is tight"
    if "detached_alpha_islands_review" in flags:
        return "review_neighbors", "Check whether detached shapes belong to the subject"
    if any(x in flags for x in ("opaque_uniform_corners","opaque_graphic_review")):
        return "review_background", "Opaque graphic requires a decision on its backdrop"
    if any(k in member for k in DECOR_TEXT):
        return "review_text", "Read the inscription before using it as a game sprite"
    if min(image.size)<96:
        return "small_only", "Readability depends on final displayed size"
    return "reference_only", "Preserve the supplied graphic pending art approval"


def visual_review(index, decision, reason):
    # Observations made on queue-01 through queue-04. Indices follow the V1 queue order.
    if index in range(12,18):
        return "review_text","French words are baked into the button", "menu text"
    if index in (18,19,21,25,26,27,30,34,35):
        return "reference_only","HUD example contains a fixed value, rank or complete panel", "example content"
    if index in range(99,110):
        return "reference_only","Full-screen illustration or wanted poster with baked title/reward", "fixed composition"
    if index in range(116,132) or index in range(138,144) or index in range(149,165):
        return "review_text","Readable title, shop name or embedded drink label", "lettering"
    if index in range(165,182):
        return "reference_only","Furniture or architecture concept with its original crop", "art reference"
    if index in range(183,187):
        return "reuse_candidate","Detached shapes are part of the authored effect", "intentional fragments"
    if index in range(189,195):
        return "small_only","Pips are legible at source size; avoid enlargement", "small die face"
    if index in range(195,201):
        return "review_text","French rank title is part of the badge", "fixed wording"
    if index==201:
        return "exclude_pending_redraw","Only a partial faint outline is visible", "incomplete outline"
    if index in range(202,207):
        return "reference_only","Baked filled state or progress example", "filled meter example"
    if 70<=index<=83 or 85<=index<=97 or 132<=index<=137 or index>=207:
        return "reuse_candidate","Single stylized subject suitable for catalog art after local review", "legible prop"
    return decision,reason,"reviewed on contact sheet"

def thumb(image, destination):
    image=image.copy()
    image.thumbnail((105,105),Image.Resampling.LANCZOS)
    checker=Image.new("RGBA",image.size,"#ad9b86")
    draw=ImageDraw.Draw(checker)
    for y in range(0,image.height,8):
        for x in range(0,image.width,8):
            if (x+y)//8%2:
                draw.rectangle((x,y,x+7,y+7),fill="#8d7f6d")
    checker.alpha_composite(image)
    checker.convert("RGB").save(destination)


def build():
    STAGE.mkdir(exist_ok=True,parents=True)
    REPORT.mkdir(exist_ok=True,parents=True)
    flagged=[r for r in csv.DictReader(V1.open(encoding="utf-8",newline="")) if r["status"]=="review"]
    scratch=ROOT/"builds/forge-v2-sprite-review"
    scratch.mkdir(exist_ok=True,parents=True)
    results, tiles, pairs = [], [], []
    for pack in sorted({r["pack"] for r in flagged}):
        with ZipFile(ROOT/"assets/gpt"/pack) as archive:
            for row in (r for r in flagged if r["pack"]==pack):
                source=Image.open(BytesIO(archive.read(row["member"]))).convert("RGBA")
                index=len(results)+1
                decision,reason,observation=visual_review(index,*label(row,source))
                baseline=scratch/f"{index:03}.png"
                thumb(source,baseline)
                tiles.append((f"{index:03} {PurePosixPath(row['member']).stem[:14]}",baseline))
                saved=""
                # Save only invisible RGB corrections. Keep framing and meaningful transparent marks.
                if row["corrections"]=="cleared_invisible_rgb" and decision not in {"reference_only","exclude_pending_redraw"}:
                    alpha=source.getchannel("A")
                    clean=Image.composite(source,Image.new("RGBA",source.size),alpha.point(lambda x:255 if x else 0))
                    target=STAGE/f"{index:03}.png"
                    clean.save(target,optimize=True)
                    saved=target.relative_to(ROOT).as_posix()
                    if len(pairs)<20:
                        # Display hidden RGB directly so that the cleanup can be inspected.
                        raw_opaque=source.copy()
                        raw_opaque.putalpha(255)
                        clean_opaque=clean.copy()
                        clean_opaque.putalpha(255)
                        a,b=scratch/f"{index:03}-before.png",scratch/f"{index:03}-after.png"
                        thumb(raw_opaque,a)
                        thumb(clean_opaque,b)
                        pairs.extend([(f"{index:03} before RGB",a),(f"{index:03} after RGB",b)])
                crop_path=""
                crop_box=""
                if decision=="reuse_candidate" and observation=="legible prop":
                    bounds=source.getchannel("A").getbbox()
                    if bounds and all((bounds[0]>2,bounds[1]>2,bounds[2]<source.width-2,bounds[3]<source.height-2)):
                        crop=(bounds[0]-2,bounds[1]-2,bounds[2]+2,bounds[3]+2)
                        if (crop[2]-crop[0])*(crop[3]-crop[1]) < source.width*source.height*.90:
                            target=STAGE/f"{index:03}-crop.png"
                            source.crop(crop).save(target,optimize=True)
                            crop_path=target.relative_to(ROOT).as_posix()
                            crop_box=",".join(map(str,crop))
                results.append(dict(id=f"{index:03}",pack=pack,member=row["member"],width=row["width"],
                    height=row["height"],flags=row["flags"],decision=decision,reason=reason,visual_observation=observation,
                    correction=row["corrections"] if saved else "",candidate=saved,crop_alternative=crop_path,crop_box=crop_box,approved_for_game=False))
    for start in range(0,len(tiles),54):
        sheet(REPORT/f"queue-{start//54+1:02}.jpg",tiles[start:start+54],9,116)
    if pairs:
        sheet(REPORT/"before-after-rgb.jpg",pairs,4,162)
    csv_write(REPORT/"queue.csv",results)
    from forge import json_write
    json_write(STAGE/"manifest.json",results)
    print("V2_SPRITES",len(results),"corrected",sum(bool(r["candidate"]) for r in results),"crop_alternatives",sum(bool(r["crop_alternative"]) for r in results))


if __name__=="__main__":
    build()
