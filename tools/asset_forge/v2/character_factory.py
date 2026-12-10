"""Seeded, proportioned cast sharing the production rig and fourteen named actions."""
import math
import random

import bpy
from core import Part
from families import characters as rig
from furniture import octagon, rings
from native import bake_vertices, export, inspect, mesh_objects, metric_uv, photograph, reset, write

MORPHS = {
    "slim": (.338,.225,.31),
    "sturdy": (.412,.267,.36),
    "heavy": (.448,.314,.41),
    "athletic": (.447,.241,.31),
}
# Width, jaw width, cheek projection, nose projection, brow tilt, eye separation.
FACES = [
    (.322,.19,.266,.080,.11,.070),(.369,.222,.29,.098,-.14,.083),
    (.335,.218,.268,.069,.17,.073),(.349,.247,.292,.11,-.10,.081),
    (.359,.205,.28,.078,.22,.076),(.335,.243,.3,.103,-.24,.088),
    (.321,.220,.285,.134,.04,.074),(.368,.215,.302,.093,.26,.086),
    (.347,.255,.279,.076,-.12,.079),(.313,.185,.266,.072,.02,.067),
]
HAIR = ("parted","bob","braid","crop","swept","bun","curls","sideburns","long","quiff")
FACIAL = ("walrus","handlebar","goatee","chinstrap","muttonchops","full","pencil","fork")
HATS = ("cowboy","sheriff","bowler","straw","derby","top","miner","bonnet","cap","ranch","travel","flatcap")
TOPS = ("vest","duster","apron","double_breasted","overalls","suspender","cardigan","poncho",
        "tailcoat","blouse","rolled","high_collar")
PANTS = ("straight","bootcut","cuffed","chaps","work","patched","drawstring","skirt")
SHOES = ("riding","work","laced","formal","low","spats")
CAST = {
    "cowboy": ("athletic",0,"swept","walrus","cowboy","vest","chaps","riding","scarf"),
    "sheriff": ("sturdy",1,"sideburns","handlebar","sheriff","duster","bootcut","riding","star"),
    "bartender": ("slim",2,"parted","pencil","derby","apron","straight","formal","bow"),
    "merchant": ("heavy",3,"quiff","goatee","bowler","double_breasted","straight","spats","watch"),
    "miner": ("sturdy",4,"crop","full","miner","overalls","work","work","lamp"),
    "traveler": ("slim",5,"long","chinstrap","travel","poncho","cuffed","low","satchel"),
    "clerk": ("slim",6,"bob",None,"flatcap","high_collar","patched","laced","book"),
    "farmer": ("heavy",7,"braid","muttonchops","straw","suspender","drawstring","work","bandana"),
    "musician": ("athletic",8,"curls","fork","top","tailcoat","bootcut","formal","banjo"),
    "villager": ("sturdy",9,"bun",None,"bonnet","blouse","skirt","low","scarf"),
}
PALETTES = [
    ("A04E36","E1B78B","322941","523221","D79743"),("686B54","F0D8B1","47546B","352A22","B57736"),
    ("387468","ECD8BA","3B424B","514137","AB6432"),("8F623B","E6B876","3E484B","5D493C","725336"),
    ("485E75","BD7759","424A63","352D29","A37C39"),("8C4438","ECD19C","524239","3D2B26","D59155"),
    ("7B4967","F6E0BC","48516C","3B2D23","AB7C48"),("7A8A57","DDC391","48535A","49392F","C69B52"),
]
SKIN = ("DCA572","BD8159","A86A46","8E553C","E5B68E","C78C6C")


def loft(p, sections, materials):
    rings(p,[octagon(0,y,z,w,d,min(w,d)*.19) for z,y,w,d in sections],materials)


def face(arm, style):
    width,jaw,depth,nose,brow,eyes=FACES[style]
    p=Part("Head")
    loft(p,[(1.52,.026,jaw*.80,depth*.53),(1.57,.026,jaw,depth*.76),
            (1.66,.018,width,depth),(1.755,.006,width*.94,depth*.98),
            (1.824,-.009,width*.73,depth*.83),(1.868,-.012,width*.54,depth*.72)],["skin"]*5)
    for s in (-1,1):
        p.add("sphere","skin",(s*width*.465,.015,1.66),(.06,.069,.102),rot=(0,s*.18,0))
        p.add("sphere","eyes",(eyes*s,depth*.51+.018,1.714),(.058,.027,.059),sub=2)
        p.add("sphere","white",(eyes*s-.005,depth*.51+.031,1.728),(.011,.009,.012))
        p.add("prism","hair",(s*eyes,depth*.50+.012,1.769),(1,.027,1),rot=(0,s*brow,0),
              profile=[(-.036,-.007),(.034,-.012),(.041,.004),(.015,.016),(-.029,.017)])
    p.add("sphere","skin",(0,depth*.54+nose*.30,1.654),(.068+style%3*.008,nose,.08),sub=2)
    p.add("box","lips",(0,depth*.43+.028,1.589),(.071,.018,.016),rot=(0,.04*(style%3-1),0),bevel=.004)
    rig._skin(p,arm,"head")


def hair(arm, style):
    p=Part("Hair_"+style)
    if style in {"crop","quiff","swept","parted"}:
        a={"crop":.008,"quiff":.069,"swept":.045,"parted":.029}[style]
        loft(p,[(1.783,-.044,.283,.229),(1.842,-.026,.315,.256),
                (1.88+a,-.016,.26,.202),(1.91+a,-.037,.16,.12)],["hair"]*3)
    else:
        p.add("sphere","hair",(0,-.061,1.788),(.361,.287,.28),sub=2)
        hold=1.69 if style in {"curls","bun","sideburns"} else 1.567
        for sign in (-1,1):
            p.add("prism","hair",(sign*.139,-.043,hold),(1,.136,1),rot=(0,sign*.15,0),
                  profile=[(-.045,-.098),(.048,-.109),(.055,.105),(-.051,.146)])
        if style in ("braid","bun","long"):
            for i in range(1 if style=="bun" else 3):
                p.add("sphere","hair",(0,-.179-i*.018,1.77-i*.086),(.158,.122,.138))
    rig._skin(p,arm,"head")


def whiskers(arm, style):
    if not style:
        return
    p=Part("Facial_"+style)
    if style in {"walrus","handlebar","pencil"}:
        thick=.019 if style=="pencil" else .040
        for s in (-1,1):
            p.add("prism","beard",(s*.043,.188,1.616),(1,.04,1),
                  rot=(0,s*(.42 if style=="handlebar" else -.16),0),
                  profile=[(-.058,-thick/2),(.048,-thick*.45),(.057,thick*.35),(0,thick*.78),(-.041,thick*.57)])
    else:
        w={"goatee":.088,"chinstrap":.22,"muttonchops":.235,"full":.273,"fork":.17}[style]
        p.add("prism","beard",(0,.137,1.554),(1,.13,1),profile=[
            (-w/2,.055),(w/2,.055),(w*.41,-.037),(w*.19,-.068),(0,-.039 if style=="fork" else -.076),
            (-w*.19,-.068),(-w*.41,-.037)])
    rig._skin(p,arm,"head")


def hat(arm, style):
    p=Part("Hat_"+style)
    specs = {
        "cowboy": (.284,.152,.151,.055),"sheriff": (.299,.181,.14,.026),
        "bowler": (.220,.154,.161,.018),"straw": (.327,.153,.106,.022),
        "derby": (.216,.160,.115,.01),"top": (.221,.147,.297,.008),
        "miner": (.23,.171,.118,.016),"bonnet": (.202,.149,.124,.012),
        "cap": (.185,.168,.083,.0),"ranch": (.273,.145,.12,.068),
        "travel": (.252,.164,.129,.048),"flatcap": (.204,.184,.070,.0),
    }
    brim,crown,h,curl=specs[style]
    z=1.848
    def shape(v):
        v.z+=max(0,abs(v.x)-crown)*curl/max(.02,brim-crown)
        return v
    material="hay" if style=="straw" else "cream" if style=="bonnet" else "hat"
    p.add("lathe",material,loc=(0,0,z),size=(1,.87,1),profile=[(0,0),(brim*.97,0),(brim,.022),
          (crown,.036),(crown*.97,h*.72),(crown*.79,h*.98),(crown*.45,h),(0,h)],seg=10,deform=shape)
    if style in {"cap","flatcap","miner"}:
        p.add("box","leather",(0,.17,z+.01),(.261,.13,.025),bevel=.012)
    else:
        p.add("lathe","leather",loc=(0,0,z),size=(1,.87,1),profile=[(crown*.977,.044),(crown*1.022,.050),
              (crown*1.014,.078),(crown*.964,.079)],seg=10,cap=False)
    if style=="miner":
        p.add("cyl","brass",(0,.172,z+.086),(.091,.091,.045),rot=(math.pi/2,0,0),seg=8)
        p.add("cyl","lamp_glow",(0,.2,z+.086),(.059,.059,.025),rot=(math.pi/2,0,0),seg=8)
    rig._skin(p,arm,"head")


def clothes(arm,morph,top,trouser,shoe):
    width,depth,waist=MORPHS[morph]
    cuts={"vest":(1.055,0),"duster":(.93,.04),"apron":(1.015,.01),
          "double_breasted":(1.011,.052),"overalls":(1.037,.014),"suspender":(1.041,.006),
          "cardigan":(1.011,.034),"poncho":(.965,.110),"tailcoat":(.885,.027),
          "blouse":(1.035,.030),"rolled":(1.038,.017),"high_collar":(1.055,.019)}
    hem,extra=cuts[top]
    p=Part("Top_"+top)
    loft(p,[(hem,.011,waist+extra,depth*.88),(1.161,.015,max(waist,width*.83)+extra,depth),
            (1.32,.004,width+extra,depth*.96),(1.408,0,width+extra*.68,depth*.81),
            (1.465,0,width*.56,depth*.62)],["jacket" if extra>.022 else "shirt"]*4)
    for side in (-1,1):
        sx=side*width*.217
        if top in {"vest","duster","tailcoat","double_breasted","cardigan","high_collar"}:
            p.add("prism","vest",(sx,depth*.49,1.269),(1,.043,1),rot=(0,side*.19,0),
                  profile=[(-.059,-.145),(.064,-.127),(.058,.071),(.020,.150),(-.052,.10)])
        if top in {"overalls","suspender","apron"}:
            p.add("box","leather",(sx*.79,depth*.508,1.302),(.026,.023,.255),rot=(0,side*-.13,0),bevel=-1)
        if top=="double_breasted":
            for j in range(3):
                p.add("cyl","brass",(sx*.73,depth*.54,1.15+j*.071),(.019,.019,.013),
                      rot=(math.pi/2,0,0),seg=6)
    if top in {"apron","overalls","poncho"}:
        p.add("prism","vest",(0,depth*.50,1.10),(1,.031,1),
              profile=[(-width*.415,-.16),(width*.415,-.16),(width*.30,.20),(-width*.30,.20)])
    rig._skin(p,arm,"chest")
    legs={"straight":(.157,.13,.14),"bootcut":(.165,.144,.171),"cuffed":(.157,.136,.172),
          "chaps":(.182,.147,.149),"work":(.184,.172,.177),"patched":(.168,.155,.137),
          "drawstring":(.178,.151,.12),"skirt":(.171,.138,.131)}
    a,b,c=legs[trouser]
    toe,sole={"riding":(.273,.091),"work":(.268,.105),"laced":(.253,.087),"formal":(.269,.073),
              "low":(.228,.064),"spats":(.259,.083)}[shoe]
    for s,xx in (("l",.10),("r",-.10)):
        upper=Part("PantsUpper_"+s)
        rings(upper,[octagon(xx,0,z,w,d,.031) for z,w,d in [(.48,b,b*.92),(.64,a,a*1.06),(.92,a,a*1.11)]],["pants"]*2)
        if trouser=="patched":
            upper.add("box","leather",(xx,a*.55,.60),(.068,.022,.087),rot=(0,.11,0),bevel=.01)
        rig._skin(upper,arm,"leg_up_"+s)
        lower=Part("PantsLower_"+s)
        rings(lower,[octagon(xx,0,z,w,d,.022) for z,w,d in [(.092,c,c*.85),(.24,c,c*.93),(.43,b,b*.95),(.516,b,b*.92)]],
              ["boots" if shoe=="riding" else "pants","pants","pants"])
        if trouser=="cuffed":
            lower.add("cyl","shirt",(xx,0,.19),(c+.015,c+.004,.045),seg=8)
        rig._skin(lower,arm,"leg_lo_"+s)
        foot=Part("Shoe_"+s)
        rings(foot,[octagon(xx,.045,z,w,toe*f,.026) for z,w,f in
                    [(0,.143,.97),(.016,.158,1),(sole*.56,.153,.99),(sole,.134,.77)]],
              ["leather","boots","boots"])
        if shoe in ("laced","spats"):
            foot.add("box","cream",(xx,.088,sole*.97),(.073,.073,.015),rot=(.10,0,0),bevel=.004)
        rig._skin(foot,arm,"foot_"+s)
    if trouser=="skirt":
        p=Part("Skirt")
        loft(p,[(.52,0,.59,.396),(.70,0,.512,.377),(.89,0,.408,.321),(1.055,.004,.358,.275)],
             ["vest","vest","jacket"])
        rig._skin(p,arm,"hips")


def accessory(arm,style,depth):
    p=Part("Accessory_"+style)
    y=depth*.55+.027
    if style=="star":
        star=[((.044 if i%2==0 else .025)*math.cos(i*math.tau/10),
               (.044 if i%2==0 else .025)*math.sin(i*math.tau/10)) for i in range(10)]
        p.add("prism","gold",(.116,y,1.356),(1,.018,1),profile=star)
    elif style=="banjo":
        p.add("cyl","cream",(.083,y+.022,1.114),(.255,.255,.049),rot=(math.pi/2,0,0),seg=10)
        p.add("box","wood_dark",(-.11,y+.028,1.30),(.057,.061,.46),rot=(0,-.77,0),bevel=.011)
    elif style in {"scarf","bandana","bow"}:
        p.add("prism","accent",(0,y,1.402),(1,.036,1),
              profile=[(-.121,.035),(.121,.035),(.08,-.013),(.025,-.111),(-.044,-.086)])
    elif style in {"book","satchel","watch"}:
        size=(.07,.059,.077) if style=="watch" else (.134,.086,.173)
        p.add("box","leather",(.112,y,1.15),size,rot=(0,.19,0),bevel=.008)
    else:
        p.add("cyl","brass",(.105,y,1.22),(.08,.08,.063),rot=(math.pi/2,0,0),seg=7)
    rig._skin(p,arm,"chest")


def assemble(role, seed, overrides=None):
    rng=random.Random(f"{seed}:{role}")
    keys=("morph","face","hair","facial","hat","top","pants","shoes","accessory")
    chosen=dict(zip(keys,CAST[role]))
    chosen.update(overrides or {})
    arm=rig._armature()
    rig._limbs(arm)
    for obj in mesh_objects():
        if obj.name.startswith(("LegUp_","LegLo_","Foot_")):
            bpy.data.objects.remove(obj,do_unlink=True)
    face(arm,chosen["face"])
    hair(arm,chosen["hair"])
    whiskers(arm,chosen["facial"])
    hat(arm,chosen["hat"])
    clothes(arm,chosen["morph"],chosen["top"],chosen["pants"],chosen["shoes"])
    accessory(arm,chosen["accessory"],MORPHS[chosen["morph"]][1])
    rig._anims(arm)
    bpy.ops.object.select_all(action="DESELECT")
    objects=mesh_objects()
    surface_count=sum(len(obj.data.materials) for obj in objects)
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    mesh=bpy.context.object
    mesh.name="CharacterSkin"
    metric_uv(mesh)
    vest,shirt,pants,boots,accent=rng.choice(PALETTES)
    palette=dict(skin=rng.choice(SKIN),vest=vest,jacket=vest,shirt=shirt,sleeve=shirt,pants=pants,
                 boots=boots,hat=boots,hair=boots,beard=boots,accent=accent)
    bake_vertices([mesh],palette)
    return arm,chosen,palette,surface_count


def build(destination, seed):
    index=[]
    for role in CAST:
        reset()
        for action in list(bpy.data.actions):
            bpy.data.actions.remove(action)
        arm,selection,palette,uncollapsed=assemble(role,seed)
        bpy.context.view_layer.update()
        stats=inspect(mesh_objects())
        assert not any(stats[x] for x in ("zero_area","invalid_normals","unweighted","bad_weight")),stats
        assert stats["meshes"]==1 and stats["surfaces"]<=3 and stats["triangles"]<3000,stats
        assert len(bpy.data.actions)==14
        assert {bone.name for bone in arm.data.bones}==set(rig.BONES)
        name=f"cast_{role}"
        folder=destination/name
        export(name,folder,animated=True)
        photograph(folder,angles=("front","side","back","quarter"),vertex_colors=True)
        data=dict(id=name,category="characters",seed=seed,selection=selection,palette=palette,
                  uncollapsed_surfaces=uncollapsed,statistics=stats,pivot="rig_root",
                  bones=sorted(rig.BONES),animations=sorted(action.name.removesuffix("_loop") for action in bpy.data.actions),
                  path=f"{name}/{name}.glb",blender_source=f"{name}/{name}.blend",preview=f"{name}/quarter.png",
                  provenance="original_procedural",runtime_integration=False)
        index.append(data)
        print("V2_CHARACTER",name,stats["triangles"],stats["surfaces"],flush=True)
    write(destination/"manifest.json",index)
    write(destination/"wardrobe.json",dict(morphologies=list(MORPHS), faces=FACES, hair=HAIR,
           facial_hair=FACIAL,hats=HATS,tops=TOPS,pants=PANTS,shoes=SHOES,clothing_palettes=PALETTES))
