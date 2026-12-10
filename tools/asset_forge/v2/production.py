"""Series production on one export and geometry contract."""
from pathlib import Path

import bpy

from native import bake_vertices, export, inspect, mesh_objects, metric_uv, photograph, reset, write
from building_factory import BUILDINGS, shell
from furniture_factory import RECIPES, model


def build(destination, seed):
    index=[]
    for recipe in RECIPES:
        name=recipe[0]
        reset()
        obj,data=model(recipe)
        metric_uv(obj)
        bake_vertices([obj])
        bpy.context.view_layer.update()
        index.append(save(destination,name,data,seed))
    for role in BUILDINGS:
        name=f"building_{role}"
        reset()
        data=shell(role)
        index.append(save(destination,name,data,seed))
    write(destination/"manifest.json",index)


def save(destination,name,data,seed,animated=False):
    bpy.context.view_layer.update()
    stats=inspect(mesh_objects())
    if stats["zero_area"] or stats["invalid_normals"] or stats["bad_weight"] or stats["unweighted"]:
        raise ValueError(f"{name}: {stats}")
    category = "buildings" if data["placement"]=="building" else data.get("category","furniture")
    budget={"buildings":4600,"furniture":1150,"animal":1800,"environment":1800}[category]
    if stats["triangles"] > budget:
        raise ValueError(f"{name}: {stats['triangles']} > {budget}")
    directory=destination/name
    export(name,directory,animated=animated)
    photograph(directory,angles=("front","side","back","quarter"),vertex_colors=True)
    stats["budget"]=budget
    data.update(id=name,category=category,statistics=stats,seed=seed,
                path=f"{name}/{name}.glb",blender_source=f"{name}/{name}.blend",preview=f"{name}/quarter.png",
                provenance="original_procedural",runtime_integration=False)
    print("V2_PRODUCTION",name,stats["triangles"],stats["surfaces"],flush=True)
    return data
