import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "asset_staging"
AUDIT = ROOT / "builds/asset-forge-audit"
REPORTS = ROOT / "docs/asset-forge"
MODELS = ROOT / "assets/models"
PILOT = ("bar_counter", "bar_counter_end", "table_round", "table_square", "chair_saloon",
         "stool_bar", "barrel_v2", "crate_v2", "bookcase")
DECOR = ("bench","back_bar","wardrobe","chandelier","wall_lamp","piano","stove","wall_clock","picture_frame","rug","lantern","display_case")
PROPS = ("service_pint","service_mug","service_pitcher","service_plate","service_tray","ledger_book",
         "pocket_book","brass_key","trade_coin","coin_purse","wrapped_parcel","workshop_hammer","collectible_token")
ARCHITECTURE = ("kit_wall","kit_doorway","kit_windowbay","kit_porch","kit_steps","kit_railing","kit_roof","kit_beam","kit_floor","kit_door_leaf","kit_divider","kit_facade_crown")
ENVIRONMENT = ("desert_saguaro","desert_rock","desert_snag","ranch_fence","trail_signpost","ranch_water_tower","desert_scrub","dry_grass_clump","ranch_windpump","ranch_wagon","ranch_water_tower_lod1","ranch_donkey")
CHARACTERS = ("townsfolk",)
ANIMALS = ("ranch_dog","barn_cat","ranch_cow","barn_hen")
CATALOG = PILOT + DECOR + PROPS + ARCHITECTURE + ENVIRONMENT + CHARACTERS + ANIMALS
BLENDER_DEFAULT = r"C:\Program Files\Blender Foundation\Blender 5.0\blender.exe"
GODOT_DEFAULT = ROOT / "tools/godot/Godot_v4.7.2-stable_win64_console.exe"
VIEWS = ("front", "side", "back", "quarter")


def stable_hash(*values):
    return hashlib.sha256(json.dumps(values, sort_keys=True).encode()).hexdigest()


def file_hash(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def json_write(path, data):
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def json_read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def blender_version(exe):
    return subprocess.check_output([exe, "--version"], text=True).splitlines()[0]


def run_blender(exe, mode, jobs):
    if not jobs:
        print(f"{mode}: all requested assets were cache hits")
        return
    with tempfile.TemporaryDirectory(prefix="asset-forge-") as temp:
        job = Path(temp) / "job.json"
        json_write(job, {"mode": mode, "items": jobs})
        env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1")
        command = [exe, "-b", "--factory-startup", "--python-exit-code", "1",
                   "--python", str(HERE / "blender_job.py"), "--", str(job)]
        with subprocess.Popen(command, cwd=ROOT, env=env, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, text=True, errors="replace") as process:
            for line in process.stdout:
                if any(word in line for word in ("FORGE_", "Traceback", "Error", "Warning")):
                    print(line.rstrip(), flush=True)
            if process.wait():
                raise SystemExit(f"Blender {mode} failed")


def cached(folder, meta, key, required):
    path = folder / meta
    try:
        return all((folder / f).is_file() for f in required) and json_read(path)["key"] == key
    except (OSError, ValueError, KeyError):
        return False


def compare_size(name, manifest):
    known = manifest.get(name, {}).get("size_m", [0,0,0])
    return max(known) * 1.24


def build(args):
    unknown = set(args.names) - set(CATALOG)
    if unknown:
        raise SystemExit(f"Unknown models: {', '.join(sorted(unknown))}")
    manifest = json_read(MODELS / "MANIFEST.json")
    groups = [(PILOT, "furniture"), (DECOR, "decor"), (PROPS, "props"),
              (ARCHITECTURE, "architecture"), (ENVIRONMENT, "environment"),
              (CHARACTERS, "character"), (ANIMALS, "animals")]
    generator_dirs = HERE/"generators"
    shared = [HERE/"blender_job.py", ROOT/"tools/forge/core.py", generator_dirs/"furniture.py"]
    group_for = {name: group for names, group in groups for name in names}
    group_paths = {"environment": [generator_dirs/"decor.py"], "animals": [generator_dirs/"decor.py"],
                   "character": [ROOT/"tools/forge/families/characters.py"]}
    hashes = {}
    for _, group in groups:
        paths = set(shared + [generator_dirs/f"{group}.py"] + group_paths.get(group, []))
        hashes[group] = [file_hash(path) for path in sorted(paths)]
    version = blender_version(args.blender)
    jobs = []
    for name in args.names or CATALOG:
        source_hash = hashes[group_for[name]]
        folder = OUT / args.look / str(args.seed) / name
        key = stable_hash(version, source_hash, args.look, args.seed, name, compare_size(name,manifest))
        required = [f"{name}.glb", f"{name}.blend", *(f"{v}.png" for v in (*VIEWS,"wire"))]
        if not cached(folder,"asset.json",key,required):
            jobs.append(dict(folder=str(folder),key=key,name=name,seed=args.seed,look=args.look,
                             compare_scale=compare_size(name,manifest)))
    if not jobs:
        print("build: all requested assets were cache hits")
        return
    scratch = ROOT / "builds"
    scratch.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="forge-build-", dir=scratch) as temporary:
        temporary = Path(temporary)
        pending = [job | {"folder": str(temporary / job["name"])} for job in jobs]
        try:
            run_blender(args.blender, "build", pending)
        finally:
            # Successful jobs are publishable even if a different item in the batch failed.
            for job in jobs:
                source = temporary / job["name"]
                metadata = source / "asset.json"
                if not metadata.is_file():
                    continue
                target = Path(job["folder"])
                target.mkdir(parents=True, exist_ok=True)
                for file in sorted(source.iterdir()):
                    if file.suffix == ".png":
                        with Image.open(file) as preview:
                            compact = preview.convert("RGB").quantize(colors=256, dither=Image.Dither.NONE)
                        compact.save(file, optimize=True)
                    if file != metadata:
                        file.replace(target / file.name)
                metadata.replace(target / metadata.name)


def provenance(name, family):
    if family != "reference":
        return "original_procedural", "project-owned candidate"
    return "external_reference_conversion", "source match and attribution require confirmation"


def audit(args):
    manifest = json_read(MODELS / "MANIFEST.json")
    version = blender_version(args.blender)
    script = file_hash(HERE/"blender_job.py")
    names = [p.stem for p in sorted(MODELS.glob("*.glb"))]
    jobs = []
    for name in names:
        folder = AUDIT / "models" / name
        key = stable_hash(version,script,file_hash(MODELS/f"{name}.glb"),compare_size(name,manifest))
        if not cached(folder,"audit.json",key,[f"{v}.png" for v in VIEWS]):
            jobs.append(dict(folder=str(folder),key=key,name=name,compare_scale=compare_size(name,manifest)))
    run_blender(args.blender,"audit",jobs)
    rows = []
    notes_path = REPORTS/"baseline-notes.json"
    notes = json.loads(notes_path.read_text(encoding="utf-8-sig")) if notes_path.exists() else {}
    collisions = {p.stem for p in MODELS.glob("*.json")} - {"MANIFEST"}
    for name in names:
        stats = json_read(AUDIT/"models"/name/"audit.json")
        entry = manifest.get(name,{})
        family = entry.get("family","reference")
        origin, license_status = provenance(name,family)
        if family == "reference":
            priority, quality = "high", "reference mesh; licence to confirm"
        elif name in PILOT or name in DECOR or name in CHARACTERS:
            priority, quality = "high", "saloon focal point; replacement staged"
        elif stats["zero_area"] or stats["coincident"] and name != "townsfolk":
            priority, quality = "high", "geometry flagged"
        elif family in {"legacy","building_kit","characters","animals"}:
            priority, quality = "medium", "style review and cohesion"
        else:
            priority, quality = "low", "second-pass polish"
        glb = gltf_json(MODELS/f"{name}.glb")
        rows.append(dict(id=name,category=family,path=f"assets/models/{name}.glb",triangles=stats["triangles"],
                         budget=entry.get("budget",""),materials=len(stats["materials"]),
                         surfaces=sum(len(m["primitives"]) for m in glb.get("meshes",[])),
                         dimensions_m=" x ".join(map(str,stats["dimensions_m"])),floor_offset_m=stats["floor_offset_m"],
                         uv_meshes=stats["uv_meshes"],meshes=stats["meshes"],zero_area=stats["zero_area"],
                         coincident=stats["coincident"],animations=" | ".join(a["name"] for a in glb.get("animations",[]) if "name" in a),
                         collision="town metadata; runtime trimesh and lining" if name in collisions else "runtime per instance",
                         pivot_check="verify model role" if abs(stats["floor_offset_m"])>.002 else "ground-aligned",
                         quality=quality,visual_note=notes.get(name,""),priority=priority,provenance=origin,license=license_status))
    REPORTS.mkdir(exist_ok=True,parents=True)
    csv_write(REPORTS/"model-inventory.csv",rows)
    for start in range(0,len(names),24):
        sheet(REPORTS/f"baseline-{start//24+1:02}.jpg",[(n,AUDIT/"models"/n/"quarter.png") for n in names[start:start+24]],6,178)
    print(f"Audited {len(rows)} models")


def gltf_json(path):
    data = path.read_bytes()
    size = int.from_bytes(data[12:16],"little")
    if data[:4] != b"glTF" or data[16:20] != b"JSON":
        raise ValueError(f"Invalid GLB: {path}")
    return json.loads(data[20:20+size])


def csv_write(path,rows):
    with path.open("w",encoding="utf-8",newline="") as file:
        writer=csv.DictWriter(file,fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def sheet(path,tiles,columns,cell):
    row_height = cell+25
    image = Image.new("RGB",(columns*cell,((len(tiles)+columns-1)//columns)*row_height),"#2b2724")
    draw=ImageDraw.Draw(image)
    for i,(label,source) in enumerate(tiles):
        x,y=i%columns*cell,i//columns*row_height
        with Image.open(source) as thumb:
            thumb.thumbnail((cell-4,cell-4),Image.Resampling.LANCZOS)
            image.paste(thumb.convert("RGB"),(x+(cell-thumb.width)//2,y+(cell-thumb.height)//2))
        draw.text((x+7,y+cell+5),label,fill="#efe3c8")
    image.save(path,quality=91,optimize=True)


def report(_args):
    rows = []
    reviews_path = REPORTS/"visual-review.json"
    reviews = json_read(reviews_path) if reviews_path.is_file() else {}
    for path in sorted(OUT.glob("*/*/*/asset.json")):
        row=json_read(path)
        glb = path.parent/row["path"]
        review = reviews.get(file_hash(glb))
        if review:
            row["visual_status"] = "reviewed_candidate"
            row["visual_note"] = review
        row["path"] = glb.relative_to(ROOT).as_posix()
        row["source"] = (path.parent/row["source"]).relative_to(ROOT).as_posix()
        row["previews"] = {view: (path.parent / f"{view}.png").relative_to(ROOT).as_posix() for view in (*VIEWS,"wire")}
        rows.append(row)
    if not rows:
        raise SystemExit("Build models first")
    json_write(OUT/"MANIFEST.json",rows)
    ready = {r["id"]: ROOT/r["path"] for r in rows if r["variant"]=="honey" and r["seed"]==42}
    comparison = []
    for name in PILOT:
        if name in ready and (AUDIT/"models"/name/"quarter.png").is_file():
            comparison.extend([(f"{name} / base",AUDIT/"models"/name/"quarter.png"),
                               (f"{name} / candidate",ready[name].parent/"quarter.png")])
    if comparison:
        sheet(REPORTS/"pilot-comparison.jpg",comparison,6,246)
    decor = [(n,ready[n].parent/"quarter.png") for n in DECOR if n in ready]
    if decor:
        sheet(REPORTS/"decor-candidates.jpg",decor,5,220)
    props = [(n,ready[n].parent/"quarter.png") for n in PROPS if n in ready]
    if props:
        sheet(REPORTS/"service-props.jpg",props,5,205)
    for group, name in [(ARCHITECTURE,"architecture"),(ENVIRONMENT,"environment"),(CHARACTERS,"character"),(ANIMALS,"animal")]:
        entries = [(n,ready[n].parent/"quarter.png") for n in group if n in ready]
        if entries:
            sheet(REPORTS/f"{name}-candidates.jpg",entries,5,220)
    sheets = AUDIT/"candidate-views"
    sheets.mkdir(parents=True,exist_ok=True)
    for start in range(0,len(rows),8):
        entries = [(f"{row['id']} / {view}", ROOT/row["previews"][view])
                   for row in rows[start:start+8] for view in VIEWS]
        sheet(sheets/f"angles-{start//8+1:02}.jpg",entries,4,162)
    aged = [(row["id"], ROOT/row["previews"]["quarter"]) for row in rows
            if row["variant"] == "aged" and row["seed"] == 42]
    if aged:
        sheet(REPORTS/"aged-variants.jpg",aged,6,162)
    print(f"Published local manifest for {len(rows)} candidates")


def verify(args):
    rows = sorted(OUT.glob("*/*/*/asset.json"))
    if not rows:
        raise SystemExit("Build models first")
    project = ROOT / "builds/asset-forge-godot"
    project.mkdir(exist_ok=True,parents=True)
    (project/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Asset Forge QA"\n',encoding="utf-8")
    shutil.copyfile(HERE/"verify.gd",project/"verify.gd")
    candidates = []
    for path in rows:
        row=json_read(path)
        source=path.parent/row["path"]
        target=project/"models"/row["variant"]/str(row["seed"])/source.name
        target.parent.mkdir(exist_ok=True,parents=True)
        if not target.is_file() or file_hash(target)!=file_hash(source):
            shutil.copyfile(source,target)
        candidates.append(dict(path="res://"+target.relative_to(project).as_posix(),dimensions=row["dimensions_m"],
                               materials=row["materials"],collision=row["collision"],meshes=row["meshes"],pivot=row["pivot"],
                               named_nodes=row["named_nodes"],animations=row["animations"]))
    json_write(project/"candidates.json",candidates)
    for option in (["--import"],["--script","res://verify.gd"]):
        subprocess.run([args.godot,"--headless","--path",str(project),*option],check=True)
    for path in rows:
        row=json_read(path)
        row["godot_reimported"]=True
        json_write(path,row)


def gallery(args):
    project = ROOT / "builds/asset-forge-godot"
    project.mkdir(parents=True,exist_ok=True)
    REPORTS.mkdir(parents=True,exist_ok=True)
    (project/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Asset Forge QA"\n',encoding="utf-8")
    source = HERE/"gallery.gd"
    names = [line.split('"')[1] for line in source.read_text(encoding="utf-8-sig").splitlines()
             if line.startswith('	"') and ': Vector3(' in line]
    shutil.copyfile(source,project/"gallery.gd")
    for variant, base in (("baseline",MODELS),("candidate",OUT/"honey"/"42")):
        dest=project/"gallery"/variant
        dest.mkdir(exist_ok=True,parents=True)
        for name in names:
            asset = base/f"{name}.glb" if variant=="baseline" else base/name/f"{name}.glb"
            shutil.copyfile(asset,dest/asset.name)
    subprocess.run([args.godot,"--headless","--path",str(project),"--import"],check=True)
    subprocess.run([args.godot,"--path",str(project),"--resolution","1440x880","--script","res://gallery.gd",
                    "--",str(REPORTS)],check=True)
    for variant in ("baseline","candidate"):
        png=REPORTS/f"{variant}.png"
        with Image.open(png) as source:
            source.convert("RGB").save(REPORTS/f"gallery-{variant}.jpg",quality=95,optimize=True)
        png.unlink()


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--blender",default=os.environ.get("ASSET_FORGE_BLENDER",BLENDER_DEFAULT))
    parser.add_argument("--godot",default=os.environ.get("ASSET_FORGE_GODOT",str(GODOT_DEFAULT)))
    sub=parser.add_subparsers(dest="mode",required=True)
    sub.add_parser("audit").set_defaults(run=audit)
    build_args=sub.add_parser("build")
    build_args.add_argument("names",nargs="*",metavar="MODEL")
    build_args.add_argument("--look",choices=["honey","aged"],default="honey")
    build_args.add_argument("--seed",type=int,default=42)
    build_args.set_defaults(run=build)
    sub.add_parser("verify").set_defaults(run=verify)
    sub.add_parser("report").set_defaults(run=report)
    sub.add_parser("gallery").set_defaults(run=gallery)
    args=parser.parse_args()
    args.run(args)


if __name__=="__main__":
    main()
