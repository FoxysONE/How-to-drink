"""Render standalone browser and eight movable integration manifests from staging data."""
import html
import json
from pathlib import Path

from pipeline import DOCS, HERE, ROOT, STAGING
from package import entries
from forge import json_read, json_write, sheet

PACKAGES=STAGING/"lots"

CATEGORIES={
    "furniture": ({"furniture","saloon_furniture"},"Keep the registered save key when selecting a replacement. Copy requested mesh and icon files only."),
    "service": ({"service_props"},"Test hand pose and glass fill. The V1 service GLBs have no animated Liquid child."),
    "characters": ({"characters","character"},"Use baked casts as prefab pilots. Rigid weights and animation names remain compatible; game outfit/tint lookup needs an adapter."),
    "architecture": ({"buildings","modular_architecture"},"Use local metre bounds, wall offsets, thresholds and compound boxes. Assemble structures and recook navigation independently."),
    "animals": ({"animal","animals"},"Set species spawn scale, radius and height. Animation clips live on the rigid joints and need a runtime controller integration."),
    "environment": ({"environment"},"Match world anchor and view distance. Use explicit LOD pairs only when projected silhouette and material response remain appropriate."),
    "sprites": (set(),"Keep the original archives and reference-only images. A cutout or crop needs a role check before selection."),
    "materials": ({"material_optimized"},"Prefer vertex palettes for static swaps. Apply the documented Godot color flag. Atlas retains metric UVs in the second channel."),
}


def src(path):
    if not path:
        return None
    return "../../"+Path(path).as_posix()


def build():
    PACKAGES.mkdir(exist_ok=True,parents=True)
    v1=json_read(ROOT/"asset_staging/MANIFEST.json")
    v2=json_read(STAGING/"qa-manifest.json")
    construction=json_read(STAGING/"construction-catalog.json")
    icons={r["id"]:r["icon_256"] for r in construction}
    combined=[]
    for r in v2:
        stats=r.get("statistics",r.get("after",{}))
        visual=r.get("preview")
        collision=r.get("collision")
        parts=r["category"]=="material_optimized"
        group=("atlas" if r.get("material_mode")=="atlas" else "materials") if parts else r["category"]
        angles={}
        if visual:
            for angle in ("quarter","front","side","back","wire"):
                path=Path(visual).with_name(angle+".png")
                if (ROOT/path).exists():
                    angles[angle]=src(path)
        elif parts:
            angles={"before":"candidate.png","after":"atlas.png" if group=="atlas" else "optimized.png"}
        combined.append(dict(key=r["unique_id"],id=r["id"],label=r.get("label"),variant=r.get("material_mode"),
             category=group,version="V2",path=src(r["path"]),previews=angles,source=src(r.get("blender_source")),
             comparison="benchmark.json" if parts else None,icon=src(icons.get(r["id"])),
             triangles=stats["triangles"],surfaces=stats["surfaces"],dimensions=stats["dimensions_m"],pivot=r["pivot"],
             status="Réimport Godot vérifié · staging",license="Original procédural · production du projet",
             animations=r.get("animations",[]),collision=collision))
    for r in v1:
        combined.append(dict(key="v1/"+r["id"]+"/"+r["variant"],id=r["id"],variant=r["variant"],
             category=r["category"],version="V1",path=src(r["path"]),source=src(r["source"]),
             previews={k:src(v) for k,v in r["previews"].items()},icon=src(icons.get(r["id"])),
             triangles=r["triangles"],surfaces=len(r["materials"]),dimensions=r["dimensions_m"],
             pivot=r["pivot"],status="V1 réimporté · vérification V2",license=r["license"],
             animations=r["animations"],collision=r["collision"]))
    files=[]
    sprites=json_read(STAGING/"sprites/manifest.json")
    for group,(families,procedure) in CATEGORIES.items():
        rows=[r for r in v1+v2 if r["category"] in families]
        if group=="sprites":
            rows=sprites
        path=PACKAGES/f"{group}.json"
        json_write(path,dict(lot=group,procedure=procedure,entries=rows,integrated=False))
        files.append(path.relative_to(ROOT).as_posix())
    json_write(PACKAGES/"index.json",files)
    template=(HERE/"browser.html").read_text(encoding="utf-8-sig")
    data=json.dumps(combined,ensure_ascii=False).replace("<","\\u003c")
    (DOCS/"browser.html").write_text(template.replace("__ASSET_DATA__",data),encoding="utf-8")
    for group in ("furniture","buildings","characters","animal","environment"):
        gallery=[(r["id"],ROOT/r["preview"]) for r in v2 if r["category"]==group]
        if gallery:
            for i in range(0,len(gallery),24):
                sheet(DOCS/f"{group}-{i//24+1:02}.jpg",gallery[i:i+24],6,172)
    print("V2_PACKAGE",len(combined),"browser records",len(files),"integration lots")


if __name__=="__main__":
    build()
