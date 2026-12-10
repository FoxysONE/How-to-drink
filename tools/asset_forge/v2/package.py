"""Staging import, package manifests, construction icons, and reports."""
import csv
import html
import json
from pathlib import Path
import shutil
import subprocess

from PIL import Image, ImageChops

from pipeline import DOCS, HERE, ROOT, STAGING, godot_project, import_godot, native, original, run_godot
from forge import json_read, json_write, sheet


def entries():
    items=[]
    for group in ("characters","production","materials","material-atlas","wildlife"):
        catalog=STAGING/group/"manifest.json"
        if catalog.exists():
            for asset in json_read(catalog):
                row=dict(asset)
                path=Path(row["path"])
                if not str(path).startswith("asset_staging"):
                    path=(catalog.parent/path).relative_to(ROOT)
                row["path"]=path.as_posix()
                row["unique_id"]=f"{group}/{row['id']}"
                row["package"]=group
                for field in ("preview","blender_source"):
                    if field in row:
                        value=Path(row[field])
                        if not str(value).startswith("asset_staging"):
                            value=(catalog.parent/value).relative_to(ROOT)
                        row[field]=value.as_posix()
                items.append(row)
    return items


def verify(args,render=False):
    project=godot_project()
    shutil.copyfile(HERE/"qa.gd",project/"qa.gd")
    shutil.copyfile(HERE/"palette_adapter.gd",project/"palette_adapter.gd")
    selected=entries()
    for row in selected:
        source=ROOT/row["path"]
        target=project/"v2"/row["unique_id"] / source.name
        target.parent.mkdir(parents=True,exist_ok=True)
        if not target.is_file() or source.read_bytes()!=target.read_bytes():
            shutil.copyfile(source,target)
        row["resource"]="res://"+target.relative_to(project).as_posix()
    json_write(project/"qa.json",selected)
    import_godot(args,project)
    run_godot(args,project,"qa.gd",("--headless",))
    if render:
        shutil.copyfile(HERE/"showroom.gd",project/"showroom.gd")
        run_godot(args,project,"showroom.gd",("--resolution","1440x880","--disable-vsync"))
        frames=sorted((DOCS/"cast-frames").glob("*.png"))
        if frames:
            images=[]
            for path in frames:
                with Image.open(path) as source:
                    image=source.convert("RGB")
                    image.thumbnail((780,480),Image.Resampling.LANCZOS)
                    images.append(image)
            images[0].save(DOCS/"cast-motion.gif",save_all=True,append_images=images[1:],duration=105,loop=0,optimize=True)
    for row in selected:
        row["godot_validated"]=True
    json_write(STAGING/"qa-manifest.json",selected)


def icons(args):
    legacy=[r for r in original() if r["variant"]=="honey" and r["seed"]==42
            and r["category"] in {"saloon_furniture","service_props"}]
    generated=[r for r in entries() if r["category"]=="furniture"]
    items=legacy+generated
    prepared=[dict(id=r["id"],path=r["path"],baked=r in generated) for r in items]
    cache=ROOT/"builds/forge-v2-icons"
    native(args,"icons",cache,prepared)
    catalog=[]
    for row in items:
        name=row["id"]
        target=STAGING/"icons"/name
        target.mkdir(parents=True,exist_ok=True)
        with Image.open(cache/name/"quarter.png") as original_icon:
            image=original_icon.convert("RGBA")
            alpha=image.getchannel("A")
            if alpha.getextrema()!=(0,255) or alpha.getbbox() is None:
                raise ValueError(f"{name}: transparent icon has invalid alpha")
            for resolution in (256,512):
                icon=image.resize((resolution,resolution),Image.Resampling.LANCZOS)
                icon.save(target/f"{resolution}.png",optimize=True)
        stats = row.get("statistics",row)
        loc=row.get("placement","wall" if "wall" in row["pivot"] else "ceiling" if row["pivot"]=="ceiling_hook" else "floor")
        catalog.append(dict(id=name,model_glb=row["path"],name_key=f"FUR_FORGE_{name.upper()}",placement=loc,
                            dimensions_m=stats["dimensions_m"],footprint_m=row.get("footprint_m",
                                  [stats["dimensions_m"][0],stats["dimensions_m"][2]]),pivot=row["pivot"],
                            wall_compatible=loc=="wall",solid=row.get("solid",row["collision"] is not None),
                            collision=row["collision"],interaction_points=row.get("interaction_points",[]),
                            icon_256=(target/"256.png").relative_to(ROOT).as_posix(),
                            icon_512=(target/"512.png").relative_to(ROOT).as_posix(),proposed_new_id=True,
                            legacy_save_id={"bookcase":"bookcase","bench":"bench","rug":"rug","wall_clock":"clock",
                                    "picture_frame":"frame"}.get(name),
                    proposed_price=max(20,round((row["collision"] is not None)*15+
                                             sum(stats["dimensions_m"])*17)),
                    proposed_comfort=1 if loc=="ceiling" else 2,
                    requires_placement_support=loc=="ceiling"))
    json_write(STAGING/"construction-catalog.json",catalog)
    print("V2_ICON_EXPORTS",len(catalog)*2)


def main():
    raise SystemExit("Use pipeline.py icons, verify or showroom")
