"""Fresh V1 inspection, optimized re-exports and generated asset batches."""
import sys
from pathlib import Path

import bpy

job_path = Path(sys.argv[-1])
sys.argv[sys.argv.index("--")+1:] = [str(job_path.parent/"scratch")]
sys.path.insert(0,str(Path(__file__).resolve().parent))
from native import PROJECT, bake_atlas, bake_vertices, export, inspect, mesh_objects, photograph, read, reset, write


def audit(rows, destination):
    results = []
    for row in rows:
        reset()
        path = PROJECT/row["path"]
        with bpy.data.libraries.load(str(PROJECT/row["source"]), link=False) as (source, imported):
            imported.objects = source.objects
        source_meshes = sum(obj and obj.type=="MESH" for obj in imported.objects)
        reset()
        bpy.ops.import_scene.gltf(filepath=str(path))
        bpy.context.view_layer.update()
        stats = inspect(mesh_objects())
        images = {view: (PROJECT/pre).is_file() for view,pre in row["previews"].items()}
        stats.update(id=row["id"],variant=row["variant"],path=row["path"],source_meshes=source_meshes,
                     previews=images, pivot=row["pivot"], collision=row["collision"],
                     animations=row["animations"],materials=row["materials"],
                     matches_triangles=stats["triangles"]==row["triangles"],
                     matches_dimensions=max(abs(a-b) for a,b in zip(stats["dimensions_m"],row["dimensions_m"]))<.002)
        results.append(stats)
    write(destination/"v1-audit.json",results)
    print("V2_AUDIT",len(results),flush=True)


def optimize(rows, destination, atlas=False):
    index=[]
    for row in rows:
        reset()
        name=row["id"]
        path=PROJECT/row["path"]
        bpy.ops.import_scene.gltf(filepath=str(path))
        bpy.context.view_layer.update()
        objects=mesh_objects()
        before=inspect(objects)
        bake_vertices(objects)
        if atlas:
            palette=destination.parent/"materials"
            bake_atlas(objects,palette/"shared-palette.png",read(palette/"shared-palette.json"))
        after=inspect(objects)
        assert before["triangles"]==after["triangles"] and before["dimensions_m"]==after["dimensions_m"]
        assert after["surfaces"]<=before["surfaces"]
        target=destination/name
        export(name,target)
        index.append(dict(id=name,category="material_optimized",before=before,after=after,
                          source=str(path.relative_to(PROJECT)),path=str((target/f"{name}.glb").relative_to(PROJECT)),
                          blender_source=str((target/f"{name}.blend").relative_to(PROJECT)),material_mode="atlas" if atlas else "vertex_color",
                          collision=row["collision"],pivot=row["pivot"],runtime_integration=False))
        print("V2_OPTIMIZE",name,before["surfaces"],after["surfaces"],flush=True)
    write(destination/"manifest.json",index)


def main():
    job=read(job_path)
    dest=Path(job["destination"])
    if job["mode"]=="audit":
        audit(job["rows"],dest)
    elif job["mode"] in ("optimize","atlas"):
        optimize(job["rows"],dest,atlas=job["mode"]=="atlas")
    elif job["mode"]=="characters":
        from character_factory import build
        build(dest,job["seed"])
    elif job["mode"]=="models":
        from production import build
        build(dest,job["seed"])
    elif job["mode"]=="wildlife":
        from wildlife import build
        build(dest,job["seed"])
    elif job["mode"]=="icons":
        for row in job["rows"]:
            reset()
            bpy.ops.import_scene.gltf(filepath=str(PROJECT/row["path"]))
            bpy.context.view_layer.update()
            photograph(dest/row["id"],transparent=True,size=512,vertex_colors=row.get("baked",False))
        print("V2_ICONS",len(job["rows"]),flush=True)


if __name__=="__main__":
    main()
