"""Seeded exterior silhouettes and rigid-joint animal animation packs."""
import math
import random

import bpy
from core import Part
from animals import quadruped, hen
from environment import donkey, saguaro, rock, dead_tree, scrub, grass, fence, wagon, signpost, windpump, tower
from decor import rod
from native import bake_vertices, inspect, mesh_objects, metric_uv, reset, write
from production import save


ANIMALS={
    "horse":"donkey","donkey":"donkey","hen":"hen","rooster":"hen","cow":"ranch_cow",
    "bull":"ranch_cow","dog":"ranch_dog","cat":"barn_cat","rabbit":"barn_cat","coyote":"ranch_dog",
}
COATS = {
    "horse":{"fur":"A06C42","fur_dark":"42291E","cream":"DEBE96"},
    "donkey":{"fur":"817760","fur_dark":"494440","cream":"DDD2BE"},
    "cow":{"fur":"9C694D","fur_dark":"493324","ceramic":"DDC9A6"},
    "bull":{"fur":"613B31","fur_dark":"39241E","ceramic":"D0AB91"},
    "cat":{"fur":"9B7552","fur_dark":"4D3326","ceramic":"E6D0AD"},
    "dog":{"fur":"A77B5E","fur_dark":"4E3023"},
    "rabbit":{"fur":"C1AA86","fur_dark":"76614B","ceramic":"E9DDC4"},
    "coyote":{"fur":"9D8566","fur_dark":"4B4033","cloth_red":"9D8566"},
    "rooster":{"cream":"A76842","white":"D8B688","comb":"A43729"},
}


def build_animal(kind, rng):
    underlying=ANIMALS[kind]
    if underlying=="donkey":
        root=donkey(rng,"wood_light","wood","ranch_donkey")
    elif underlying=="hen":
        root=hen(rng,"wood_light","wood",underlying)
    else:
        root=quadruped(rng,"wood_light","wood",underlying)
    if kind in {"horse","rabbit","coyote","rooster","bull"}:
        for obj in mesh_objects():
            for vert in obj.data.vertices:
                co=vert.co
                if kind=="horse":
                    if obj.name=="Head" and co.z>.33:
                        co.z=.33+(co.z-.33)*.46
                    if obj.name=="Body":
                        co.x*=1.13
                if kind=="rabbit":
                    if obj.name=="Head" and co.z>.06:
                        co.z=.06+(co.z-.06)*2.1
                    if obj.name=="Body":
                        co.y*=.86
                    if obj.name=="Tail":
                        co*=.34
                if kind=="coyote" and obj.name in {"Head","Tail"}:
                    co.y*=1.21
                if kind=="rooster":
                    if obj.name=="Body" and co.y<-.08:
                        co.z+=(-co.y-.08)*.42
                    if obj.name=="Head" and co.z>.145:
                        co.z=.145+(co.z-.145)*1.44
                if kind=="bull" and obj.name in {"Body","Head"}:
                    co.x*=1.16
    for obj in mesh_objects():
        metric_uv(obj)
    bake_vertices(mesh_objects(),COATS.get(kind,{}))
    for clip, frames, extent in [("idle",44,.061),("walk",28,.30),("run",18,.58),("rest",48,.11),("react",26,.28)]:
        for part in root.children:
            name=part.name
            if name=="Body" and clip not in {"rest","react"}:
                continue
            if not name.startswith(("Head","Tail","Wing","Leg","Body")):
                continue
            part.animation_data_create()
            phase=math.pi if name.endswith(("R","FL","BR")) else 0
            for i in range(0,frames+1,2):
                progress=i/frames
                v=math.sin(progress*math.tau+phase)
                if name.startswith("Leg") and clip in {"walk","run"}:
                    part.rotation_euler.x=v*extent
                elif name.startswith("Wing"):
                    part.rotation_euler.y=v*extent*(.75 if clip=="react" else .23)
                elif name=="Tail":
                    part.rotation_euler.z=v*extent*.58
                elif name=="Head":
                    part.rotation_euler.x=v*extent*.37-(math.sin(progress*math.pi)*.25 if clip=="rest" else 0)
                elif name=="Body":
                    part.rotation_euler.x=v*extent*.09
                part.keyframe_insert(data_path="rotation_euler",frame=i+1)
            action=part.animation_data.action
            action.name=f"{clip}_{name}"
            track=part.animation_data.nla_tracks.new()
            track.name=clip+("_loop" if clip!="react" else "")
            track.strips.new(clip,1,action)
            part.animation_data.action=None
            part.rotation_euler=(0,0,0)
    bpy.context.scene.frame_set(1)
    return dict(pivot="floor_center",placement="terrain_spawn",category="animal",collision=None,
                animations=["idle","react","rest","run","walk"],
                joints=[p.name for p in root.children],rig_type="rigid_joint_hierarchy")


def cliff(rng, level):
    p=Part("Cliff")
    n=8 if level else 13
    radius=[rng.uniform(.83,1.14) for _ in range(n)]
    from furniture import rings
    specs=[(0,3.8),(1.8,4.22),(3.8,3.88),(5.4,3.08),(5.61,2.68)] if not level else [(0,3.8),(2.3,4.22),(5.61,2.68)]
    rings(p,[[(radius[i]*r*math.cos(i*math.tau/n),radius[i]*r*.67*math.sin(i*math.tau/n),z)
              for i in range(n)] for z,r in specs], ["mountain","rock","sand","wood_pale"][:len(specs)-1])
    return p.build()


def tent(rng):
    p=Part("Tent")
    p.add("prism","cream",(0,0,0),(1,3.01,1),profile=[
        (-1.25,0),(0,1.89),(1.25,0),(1.17,0),(0,1.77),(-1.17,0)])
    for y in (-1.47,1.47):
        rod(p,"wood",(0,y,0),(0,y,1.87),.086)
    for x in (-1.25,1.25):
        rod(p,"leather",(0,1.48,1.82),(x,1.94,.027),.019,4)
    return p.build()


def rail_buff(rng):
    p=Part("RailBuffer")
    for x in (-.68,.68):
        rod(p,"wood_dark",(x,-.33,0),(x,.0,.93),.16,4)
        rod(p,"iron",(x,0,.089),(x,0,.96),.137,4)
    p.add("box","wood_light",(0,.024,.919),(1.80,.17,.22),bevel=.014)
    p.add("box","brick",(0,.126,.92),(1.53,.04,.12),bevel=-1)
    return p.build()

def change_outline(obj, name, sequence, rng):
    """Mesh-wide continuous deformation preserves joins while changing the visible profile."""
    if name not in ("saguaro","boulder","snag"):
        return
    sign = -1 if sequence == 1 else 1
    for vert in obj.data.vertices:
        x,y,z = vert.co
        if name=="boulder":
            # Low slab, upright cap, and asymmetric outcrop.
            height=(.72,1.31,1.04)[sequence]
            vert.co.x=x*(1.17 if sequence==0 else .87)+z*(.41 if sequence==2 else .04)
            vert.co.y=y*(.89 if sequence==1 else 1.08)
            vert.co.z=z*height
        elif name=="snag":
            vert.co.x=x*(.76+sequence*.19)+sign*z*z*.052
            vert.co.y=y+(z*.126 if sequence==2 else -.057*z*z)
            vert.co.z=z*(1.12 if sequence==0 else .91 if sequence==1 else 1.02)
        elif name=="saguaro":
            if sequence==1:
                vert.co.x=x*.68-z*z*.038
                vert.co.z=z*(1.04+max(0,x)*.2)
            elif sequence==2:
                vert.co.x=x*1.25+z*.051
                vert.co.z=z*(.86+min(0,x)*.23)


ENV={
    "saguaro":saguaro,"boulder":rock,"snag":dead_tree,"scrub":scrub,"grass":grass,
    "fence":fence,"wagon":wagon,"signpost":signpost,"windpump":windpump,"water_tower":tower,
}


def build(destination, seed):
    entries=[]
    for kind in ANIMALS:
        reset()
        for action in list(bpy.data.actions):
            bpy.data.actions.remove(action)
        data=build_animal(kind,random.Random(f"{kind}:{seed}"))
        entries.append(save(destination,"animal_"+kind,data,seed,animated="NLA_TRACKS"))
    for name in (*ENV,"cliff","cliff_lod1","tent","rail_buffer"):
        count=3 if name in {"saguaro","boulder","snag","scrub","grass"} else 1
        for seq in range(count):
            reset()
            rng=random.Random(f"{seed}:{name.removesuffix('_lod1')}:{seq}")
            identifier=f"terrain_{name}"+(f"_{seq+1}" if count>1 else "")
            if name in ENV:
                obj=ENV[name](rng,"wood_light","wood_dark",identifier)
            elif name.startswith("cliff"):
                obj=cliff(rng,name.endswith("_lod1"))
            else:
                obj=tent(rng) if name=="tent" else rail_buff(rng)
            change_outline(obj,name,seq,rng)
            metric_uv(obj)
            bake_vertices([obj])
            data=dict(pivot="floor_center",placement="terrain",category="environment",collision=None,
                      lod_of="terrain_cliff" if name.endswith("_lod1") else None)
            entries.append(save(destination,identifier,data,seed))
    write(destination/"manifest.json",entries)
