"""Run V2 independently of the game's importer and V1 staging files."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops

HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent))
from forge import ROOT, MODELS, BLENDER_DEFAULT, gltf_json, json_read, json_write, sheet

STAGING=ROOT/"asset_staging/v2"
DOCS=ROOT/"docs/asset-forge-v2"
GODOT_FALLBACK=ROOT.parent/"How to drink/tools/godot/Godot_v4.7.2-stable_win64_console.exe"
GALLERY_IDS=("bar_counter","bar_counter_end","back_bar","stool_bar","table_round","table_square",
             "chair_saloon","bench","bookcase","barrel_v2","crate_v2","rug","chandelier","wall_lamp","wall_clock")


def native(args, mode, destination, rows=()):
    destination.mkdir(parents=True,exist_ok=True)
    env=dict(os.environ,PYTHONDONTWRITEBYTECODE="1")
    with tempfile.TemporaryDirectory(prefix="forge-v2-") as temp:
        job=Path(temp)/"job.json"
        json_write(job,dict(mode=mode,destination=str(destination),rows=list(rows),seed=args.seed))
        command=[args.blender,"-b","--factory-startup","--python-exit-code","1","--python",str(HERE/"job.py"),"--",str(job)]
        with subprocess.Popen(command,cwd=ROOT,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,
                              text=True,errors="replace") as process:
            for line in process.stdout:
                if any(marker in line for marker in ("V2_", "Error", "Traceback", "RuntimeError", "Assertion")):
                    print(line.rstrip(),flush=True)
            if process.wait():
                raise SystemExit(f"V2 Blender {mode} failed")


def original():
    return json_read(ROOT/"asset_staging/MANIFEST.json")


def audit(args):
    native(args,"audit",DOCS,original())
    data=json_read(DOCS/"v1-audit.json")
    assert len(data)==84
    print("V2_AUDIT_ERRORS",[(r["id"],r["variant"]) for r in data if
          not r["source_meshes"] or not all(r["previews"].values()) or
          not r["matches_triangles"] or not r["matches_dimensions"] or
          r["zero_area"] or r["bad_weight"] or r["unweighted"] or r["invalid_normals"]])


def optimize(args):
    selected=[r for r in original() if r["id"] in GALLERY_IDS and r["variant"]=="honey" and r["seed"]==42]
    from palette import build
    build(ROOT,STAGING/"materials")
    native(args,"optimize",STAGING/"materials",selected)
    native(args,"atlas",STAGING/"material-atlas",selected)


def godot_project():
    project=ROOT/"builds/forge-v2-godot"
    project.mkdir(parents=True,exist_ok=True)
    (project/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Asset Forge V2 QA"\n',encoding="utf-8")
    return project


def run_godot(args, project, script, options=()):
    subprocess.run([args.godot,"--path",str(project),*options,"--script",f"res://{script}","--",str(DOCS)],check=True)


def import_godot(args, project):
    subprocess.run([args.godot,"--headless","--path",str(project),"--import"],check=True,
                   stdout=subprocess.DEVNULL)


def benchmark(args):
    project=godot_project()
    shutil.copyfile(HERE/"benchmark.gd",project/"benchmark.gd")
    staged=ROOT/"asset_staging/honey/42"
    for variant, base in (("baseline",MODELS),("candidate",staged),("optimized",STAGING/"materials"),("atlas",STAGING/"material-atlas")):
        folder=project/"gallery"/variant
        folder.mkdir(parents=True,exist_ok=True)
        for name in GALLERY_IDS:
            path=base/f"{name}.glb" if variant=="baseline" else base/name/f"{name}.glb"
            shutil.copyfile(path,folder/path.name)
    import_godot(args,project)
    run_godot(args,project,"benchmark.gd",("--resolution","1440x880","--disable-vsync"))
    result=json_read(DOCS/"benchmark.json")
    result["image_comparison"]={}
    with Image.open(DOCS/"candidate.png") as candidate:
        for mode in ("optimized","atlas"):
            with Image.open(DOCS/f"{mode}.png") as processed:
                data=ImageChops.difference(candidate.convert("RGB"),processed.convert("RGB")).tobytes()
                result["image_comparison"][mode]={"mean_absolute_channel_error":round(sum(data)/len(data),4),
                        "channels_over_8":round(sum(x>8 for x in data)/len(data),4)}
    json_write(DOCS/"benchmark.json",result)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--blender",default=os.environ.get("ASSET_FORGE_BLENDER",BLENDER_DEFAULT))
    parser.add_argument("--godot",default=os.environ.get("ASSET_FORGE_GODOT",str(GODOT_FALLBACK)))
    parser.add_argument("--seed",type=int,default=42)
    parser.add_argument("mode",choices=("audit","optimize","benchmark","characters","models","icons","verify","showroom","wildlife"))
    args=parser.parse_args()
    DOCS.mkdir(exist_ok=True,parents=True)
    if args.mode=="characters":
        native(args,args.mode,STAGING/"characters")
    elif args.mode=="models":
        native(args,args.mode,STAGING/"production")
    elif args.mode=="wildlife":
        native(args,args.mode,STAGING/"wildlife")
    elif args.mode=="icons":
        from package import icons
        icons(args)
    elif args.mode in ("verify","showroom"):
        from package import verify
        verify(args,render=args.mode=="showroom")
    else:
        globals()[args.mode](args)


if __name__=="__main__":
    main()
