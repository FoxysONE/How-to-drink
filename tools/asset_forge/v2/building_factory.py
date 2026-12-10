"""Building shells with real wall openings, occupied interiors and disjoint fittings."""
import math

import bpy
import bmesh
from mathutils import Vector
from core import Part, empty
from native import bake_vertices, inspect, mesh_objects, metric_uv
from architecture import door
from furniture import slab

# Door threshold height, width, body depth and full height preserve the existing town's visual zoning.
BUILDINGS = {
    "saloon": (12.8,16.0,7.1,2,"wood_light","wood_dark", "Saloon"),
    "general_store": (8.93,7.38,5.19,1,"sage","wood", "General Store"),
    "bank": (7.05,6.68,9.24,2,"wood_pale","brick", "Bank"),
    "hotel": (7.94,7.23,9.65,2,"brick","wood_pale", "Hotel"),
    "sheriff": (6.75,6.14,5.50,1,"wood_light","wood_dark", "Sheriff"),
    "post_office": (7.02,7.17,4.67,1,"sand","wood_dark", "Post Office"),
    "undertaker": (6.75,6.51,4.55,1,"wood","wood_dark", "Undertaker"),
    "stable": (10.4,7.09,5.43,1,"wood_light","wood_dark", "Stables"),
    "station": (13.88,7.09,3.83,1,"wood_pale","brick", "Station"),
    "church": (5.20,13.32,11.23,1,"cream","wood_dark", "Church"),
}


def shell(role):
    width,depth,height,floors,wall_mat,trim,label=BUILDINGS[role]
    p=Part("Structure")
    roof=Part("Roof")
    root=empty("Building_"+role)
    yfront=depth/2
    floor=.22 if role!="church" else .62
    toe=floor+.02
    wall_height = (6.62 if role=="church" else height-(2.1 if role in {"hotel","saloon","bank"} else 1.0))
    upper = floor+2.98
    thickness=.18
    door_width=2.14 if role in {"saloon","stable","station"} else 1.47
    half=door_width/2
    collisions=[]
    openings=[]

    def box(part,material,center,size,solid=True,bevel=-1):
        if min(size)<=0:
            raise ValueError(f"{role}: nonpositive box")
        part.add("box",material,center,size,bevel=bevel)
        if solid:
            collisions.append({"center_m":[center[0],center[2],-center[1]],"size_m":[size[i] for i in (0,2,1)]})

    def sidewall(part,material,axis,at,start,end,z1,z2):
        center=((start+end)/2,at,(z1+z2)/2) if axis=="x" else (at,(start+end)/2,(z1+z2)/2)
        dimensions=(end-start,thickness,z2-z1) if axis=="x" else (thickness,end-start,z2-z1)
        box(part,material,center,dimensions)

    def partition(axis,at,start,end,holes):
        cuts = sorted({start,end,*(point for a,b,_,_ in holes for point in (a,b))})
        for a,b in zip(cuts,cuts[1:]):
            midpoint = (a+b)/2
            clear = sorted((lo,hi) for x1,x2,lo,hi in holes if x1<midpoint<x2)
            bottom = toe
            for lo,hi in clear:
                if lo>bottom:
                    sidewall(p,wall_mat,axis,at,a,b,bottom,lo)
                bottom=max(bottom,hi)
            if bottom<wall_height:
                sidewall(p,wall_mat,axis,at,a,b,bottom,wall_height)

    def window(axis,at,a,b,z1,z2,index):
        window=Part(f"Window{index:02}")
        center=(a+b)/2
        w=b-a
        h=z2-z1
        rotated = axis!="x"
        def window_box(material,x,y,z,dx,dy,dz):
            if rotated:
                window.add("box",material,(at+y,x,z),(dy,dx,dz),bevel=-1)
            else:
                window.add("box",material,(x,at+y,z),(dx,dy,dz),bevel=-1)
        for x in (a+.031,b-.031):
            window_box(trim,x,0,(z1+z2)/2,.063,.215,h)
        for z in (z1+.031,z2-.031):
            window_box(trim,center,0,z,w-.129,.22,.063)
        window_box("glass_clear",center,0,(z1+z2)/2,w-.13,.023,h-.13)
        window_box(trim,center,.008,(z1+z2)/2,.055,.05,h-.13)
        window_box(trim,center,.009,(z1+z2)/2,w-.13,.054,.04)
        window.build(parent=root)
        openings.append({"kind":"window","axis":axis,"offset":at,"range":[a,b],"height":[z1,z2]})

    box(p,"wood", (0,0,floor/2),(width,depth,floor))
    box(p,"wood_light",(0,-yfront-.72,floor/2),(width,1.44,floor))
    steps=3 if floor>.4 else 2
    for i in range(steps):
        h=floor*(i+1)/steps
        box(p,trim,(0,-yfront-1.44-.23*(steps-i-.5),h/2),(door_width+.38,.231,h),bevel=.004)
    front_holes=[(-half,half,toe,toe+2.23)]
    aperture=.78 if width<7 else 1.10
    centers=[-width*.306,width*.306]
    for index,x in enumerate(centers):
        a,b=x-aperture/2,x+aperture/2
        low,high=toe+.89,toe+(2.43 if role=="church" else 1.86)
        front_holes.append((a,b,low,high))
        window("x",-yfront+thickness/2,a,b,low,high,index)
    if floors==2:
        for index,x in enumerate([*centers,0],6):
            a,b=x-aperture/2,x+aperture/2
            low,high=upper+.92,upper+1.96
            front_holes.append((a,b,low,high))
            window("x",-yfront+thickness/2,a,b,low,high,index)
    partition("x",-yfront+thickness/2,-width/2,width/2,front_holes)
    partition("x",yfront-thickness/2,-width/2,width/2,[])
    for side in (-1,1):
        side_holes=[(-1.65,-.67,toe+1.01,toe+2.07),(.75,1.73,toe+1.01,toe+2.07)]
        for index,(a,b,lo,hi) in enumerate(side_holes):
            window("y",side*(width/2-thickness/2),a,b,lo,hi,2+(0 if side==-1 else 2)+index)
        partition("y",side*(width/2-thickness/2),-yfront+thickness,yfront-thickness,side_holes)

    opening = empty("EntranceHinge",loc=(-half,-yfront+.075,toe),parent=root)
    leaf=Part("EntranceLeaf")
    leaf.add("box","wood_dark",(door_width/2,0,1.08),(door_width-.078,.092,2.14),bevel=.015)
    for z in (.62,1.58):
        leaf.add("box",trim,(door_width/2,-.052,z),(door_width*.81,.017,.737),bevel=.013)
    leaf.add("sphere","brass",(door_width-.146,-.075,.99),(.066,.06,.066))
    hinge_point=(-half,-yfront+.075,toe)
    bmesh.ops.translate(leaf.bm,vec=Vector(hinge_point),verts=leaf.bm.verts)
    leaf.build(parent=opening,origin=hinge_point)
    openings.append({"kind":"door","axis":"x","offset":-yfront,"range":[-half,half],"height":[toe,toe+2.23]})
    for x in (-half-.043,half+.043):
        box(p,trim,(x,-yfront-.04,toe+1.12),(.094,.23,2.24),False,.009)
    box(p,trim,(0,-yfront-.066,toe+2.25),(door_width+.24,.25,.13),False,.016)

    # Real internal partitions remain open along the navigation aisle.
    if role in {"stable","hotel","general_store","bank","post_office","sheriff","undertaker"}:
        sidewall(p,trim,"x",depth*.19,-width/2+.18,-width*.145,toe,toe+2.34)
        sidewall(p,trim,"x",depth*.19,width*.145,width/2-.18,toe,toe+2.34)
    if floors==2:
        # Keep the right-hand stairwell open in the loft floor. The ramp is a separate collision proposal.
        stair_width=min(1.19,width*.235)
        x0=width/2-stair_width-.24
        box(p,"wood",(x0/2-width/4,.001,upper), (x0+width/2,depth-.34,.17))
        for i in range(13):
            h=(upper-floor)*((i+1)/13)
            box(p,trim,(x0+stair_width/2,-depth*.30+i*depth*.60/13,floor+h/2),
                (stair_width,depth*.60/13+.012,h),bevel=.006)
        roof.add("box",trim,(0,0,wall_height-.18),(width-.32,depth-.32,.095),bevel=-1)

    # Break the large exterior planes into structural bays that read across the street.
    waist = toe+(.49 if role=="church" else .42)
    for x in (-width*.46,width*.46):
        box(p,trim,(x,-yfront-.012,(toe+wall_height)/2),(.156,.20,wall_height-toe),False,.012)
    for sign in (-1,1):
        for y in (-yfront*.91,-yfront*.37,yfront*.37,yfront*.91):
            box(p,trim,(sign*(width/2-.006),y,(toe+wall_height)/2),(.149,.132,wall_height-toe),False,.009)
        for z in [waist,wall_height-.17] + ([upper] if floors==2 else []):
            box(p,trim,(sign*width/2,0,z),(.11,depth-.20,.102),False,.012)
    for x in (-1,1):
        span = width*.49-half-.15
        box(p,trim,(x*(half+.12+span/2),-yfront-.028,waist),(span,.13,.106),False,.009)
    for z in [wall_height-.15]+([upper-.15] if floors==2 else []):
        box(p,trim,(0,-yfront-.021,z),(width,.15,.13),False,.015)
    for i in range(-2,3):
        x=i*width*.159
        box(p,"wood_light",(x,yfront*.24,floor+.003),(width*.151,depth*.34,.006),False)
    for sign in (-1,1):
        box(p,trim,(sign*(width/2-.31),depth*.24,toe+.42),(.18,depth*.78,.10),False,.011)
    if role=="stable":
        for x in (-width*.24,width*.24):
            for y in (depth*.22,depth*.43):
                box(p,trim,(x,y,toe+.50),(.119,.143,1.0),False,.011)
            box(p,"wood",(x,depth*.31,toe+.43),(.103,depth*.245,.58),False,.01)
    if role=="church":
        for x in (-width*.22,width*.22):
            for y in (-2.19,-1.37,-.55,.27,1.09,1.91):
                box(p,"wood_dark",(x,y,toe+.35),(width*.325,.31,.112),False,.011)
                box(p,trim,(x,y+.16,toe+.53),(width*.323,.082,.39),False,.011)
    for x in (-width*.451,width*.451):
        box(p,trim,(x,-yfront-1.16,floor+1.55),(.198,.19,3.1),False,.013)
    p.add("prism",trim,(0,-yfront-.75,floor+3.09),(1,1.48,1),
          profile=[(-width*.51,-.09),(width*.51,-.09),(width*.51,.014),(0,.21),(-width*.51,.014)])
    box(p,trim,(0,-yfront-.143,wall_height-.36),(width*.75,.245,.35),False,.024)
    board=Part("SignBoard")
    board.add("box","wood_dark",(0,-yfront-.268,wall_height-.36),(width*.57,.098,.3),bevel=.015)
    board.build(parent=root)

    if role in {"hotel","saloon"}:
        balcony_z=upper-.15
        box(p,trim,(0,-yfront-.67,balcony_z),(width*.92,1.30,.16),False,.014)
        for i in range(13):
            x=(i-6)*width*.068
            box(p,trim,(x,-yfront-1.22,balcony_z+.43),(.062,.08,.91),False,.008)
        box(p,"wood_dark",(0,-yfront-1.23,balcony_z+.89),(width*.92,.129,.071),False,.012)
    elif role=="bank":
        for x in (-width*.36,-width*.212,width*.212,width*.36):
            p.add("lathe","cream",(x,-yfront-.33,0),profile=[(0,floor),(.131,floor),(.145,floor+.15),
                  (.105,floor+.24),(.090,floor+2.87),(.146,floor+3.03),(0,floor+3.04)],seg=8)
        p.add("prism","cream",(0,-yfront-.20,floor+3.04),(1,.28,1),
              profile=[(-width*.45,-.04),(width*.45,-.04),(width*.38,.15),(0,.75),(-width*.38,.15)])
    elif role in {"stable","station"}:
        for x in (-width*.32,width*.32):
            box(p,trim,(x,-yfront-1.06,floor+1.47),(.19,.19,2.94),False,.011)
        box(p,"wood_dark",(0,-yfront-1.06,floor+2.86),(width*.93,.27,.189),False,.014)
    elif role in {"sheriff","undertaker","post_office","general_store"}:
        caps={"sheriff":(.26,.57),"undertaker":(.36,.43),
              "post_office":(.12,.32),"general_store":(.51,.68)}
        plateau,bump=caps[role]
        p.add("prism",trim,(0,-yfront-.12,wall_height),(1,.27,1),profile=[
            (-width*.5,-.17),(width*.5,-.17),(width*.5,.11),(width*plateau*.78,.23),
            (width*plateau*.64,bump),(-width*plateau*.64,bump),(-width*plateau*.78,.23),(-width*.5,.11)])

    ridge = (2.12 if role=="church" else height-wall_height)
    # Solid roof band and gable infill sit above the walkable shell.
    roof.add("prism",trim,(0,0,wall_height),(1,depth+.285,1),
             profile=[(-width*.53,-.075),(0,ridge),(width*.53,-.075),(width*.51,-.12),
                      (0,ridge-.096),(-width*.51,-.12)])
    for y in (-yfront+.08,yfront-.08):
        roof.add("prism",wall_mat,(0,y,wall_height),(1,.155,1),profile=[
            (-width*.5,0),(width*.5,0),(0,ridge-.10)])
    if role=="church":
        box(roof,"cream",(0,-2.61,8.85),(1.34,1.29,1.95),False,.022)
        box(roof,"wood_dark",(0,-3.262,9.12),(.54,.048,.57),False,.012)
        roof.add("lathe","iron",(0,-2.61,9.78),profile=[(0,0),(.87,0),(.478,.53),(.18,1.19),(0,1.39)],seg=8)
        box(roof,"wood_dark",(0,-2.61,11.06),(.075,.075,.52),False)
        box(roof,"wood_dark",(0,-2.61,11.115),(.32,.08,.063),False)
    roof.build(parent=root)
    p.build(parent=root)
    # The sketch was laid out toward -Y; normalize the model and collision contract.
    root.rotation_euler.z=math.pi
    for part in collisions:
        part["center_m"][0]*=-1
        part["center_m"][2]*=-1
    for hole in openings:
        hole["offset"]*=-1
        hole["range"]=[-hole["range"][1],-hole["range"][0]]
    for obj in mesh_objects():
        metric_uv(obj)
    bpy.context.view_layer.update()
    original=inspect(mesh_objects())
    bake_vertices(mesh_objects())
    return dict(pivot="floor_center",placement="building",floor_height_m=floor,
                footprint_m=[width,depth+1.44],original_name=role,label=label,
                door_node=opening.name,window_nodes=[f"Window{i:02}" for i in range(9 if floors==2 else 6)],
                openings=openings,collision={"type":"compound","parts":collisions},
                walk_test={"street":[0,toe+.95,-yfront-2.5],"inside":[0,toe+.95,0],"blocked":[half+.42,toe+.95,0]},
                source_surfaces=original["surfaces"],storeys=floors,
                upper_stair_note="Explicit steps and open floor; integration can substitute a nav ramp" if floors==2 else None)
