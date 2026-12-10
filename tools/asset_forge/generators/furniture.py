"""Original saloon silhouettes, all facing Blender +Y."""
import math

import bmesh
from core import Part


def octagon(x, y, z, width, depth, cut):
    w, d = width / 2, depth / 2
    return [(x+a,y+b,z) for a,b in [(-w+cut,-d),(w-cut,-d),(w,-d+cut),(w,d-cut),
                                    (w-cut,d),(-w+cut,d),(-w,d-cut),(-w,-d+cut)]]


def rings(part, shapes, materials, cap=True):
    vertices = [[part.bm.verts.new(point) for point in shape] for shape in shapes]

    def face(points, material):
        if material not in part.mats:
            part.mats.append(material)
        polygon = part.bm.faces.new(points)
        polygon.material_index = part.mats.index(material)
        return polygon

    faces = [face(list(reversed(vertices[0])), materials[0])] if cap else []
    for lower, upper, material in zip(vertices, vertices[1:], materials):
        for i in range(len(lower)):
            j = (i + 1) % len(lower)
            faces.append(face([lower[i], lower[j], upper[j], upper[i]], material))
    if cap:
        faces.append(face(vertices[-1], materials[-1]))
    bmesh.ops.recalc_face_normals(part.bm, faces=faces)


def slab(p, w, d, h, z, wood, y=0, cut=.065):
    rings(p, [octagon(0,y,z+h*t,w-inset,d-inset,cut)
              for t,inset in [(0,.028),(.3,0),(.78,0),(1,.036)]], ["wood_dark",wood,wood])


def leg(p, x, y, height, width, lean, material):
    rings(p, [octagon(x*(1+lean*(1-t)),y*(1+lean*(1-t)),height*t,width*r,width*r,width*r*.2)
              for t,r in [(0,.67),(.105,.91),(.33,.75),(.82,1.15),(1,1)]], [material]*4)


def bolt(p,x,y,z,r=.013):
    p.add("cyl","brass",(x,y,z),(r*2,r*2,.013),rot=(math.pi/2,0,0),seg=6)


def plate(p, x, y, z, width, height, depth, material):
    w, h = width/2, height/2
    p.add("prism", material, (x,y,z), (1,depth,1),
          profile=[(-w,-h),(w,-h),(w,h*.64),(w*.66,h),(-w*.66,h),(-w,h*.64)])


def counter(name, rng, wood, trim, width=3.08):
    p = Part(name)
    slab(p,width,.86,.14,.96,wood,y=.025)
    slab(p,width-.12,.68,.14,0,"wood_dark",cut=.045)
    p.add("box","wood_dark",(0,0,.53),(width-.19,.60,.85))
    count=3 if width>1 else 1
    spacing=(width-.18)/count
    for i in range(count):
        x=(i-(count-1)/2)*spacing
        plate(p,x,.315,.57,spacing*.86,.62,.06,wood)
        plate(p,x,.349,.57,spacing*.62,.44,.026,trim)
        bolt(p,x,.37,.756,.018)
    p.add("cyl","brass",(0,.44,.20),(.054,.054,width-.08),rot=(0,math.pi/2,0))
    for x in (-width*.39,width*.39):
        p.add("box","brass",(x,.372,.20),(.05,.155,.042))
    p.add("box",trim,(0,-.335,.68),(width-.27,.13,.05))
    return p.build()


def round_table(rng, wood, trim):
    p=Part("table_round")
    p.add("lathe",wood,profile=[(0,.66),(.475,.66),(.52,.695),(.52,.726),(.488,.75),(0,.75)],seg=12)
    p.add("lathe","wood_dark",profile=[(.15,.025),(.18,.055),(.14,.112),(.09,.15),(.078,.38),
                                       (.14,.59),(.185,.646),(.17,.695)],seg=8)
    for i in range(4):
        angle=i*math.tau/4
        p.add("prism",trim,(.16*math.cos(angle),.16*math.sin(angle),0),(1,.135,1),rot=(0,0,angle),
              profile=[(-.09,0),(.21,0),(.23,.059),(.13,.118),(-.08,.177)])
    p.add("lathe",trim,profile=[(.08,.23),(.10,.255),(.10,.286),(.08,.312)],seg=8)
    return p.build()


def square_table(rng, wood, trim):
    p=Part("table_square")
    slab(p,1.1,1.1,.104,.68,wood,cut=.14)
    for x in (-.39,.39):
        for y in (-.39,.39):
            leg(p,x,y,.706,.111,.14,"wood_dark")
    for sign in (-1,1):
        p.add("prism",trim,(0,sign*.40,.649),(1,.055,1),
              profile=[(-.4,-.075),(-.23,-.034),(.23,-.034),(.4,-.075),(.4,.045),(-.4,.045)])
        p.add("box","wood_dark",(sign*.4,0,.653),(.06,.84,.092))
    return p.build()


def chair(rng, wood, trim):
    p=Part("chair_saloon")
    slab(p,.48,.43,.079,.418,wood,y=.014)
    for x in (-.16,.16):
        for y in (-.111,.131):
            leg(p,x,y,.443,.082,.22,"wood_dark")
        rings(p,[octagon(x,y,z,w,d,.012) for z,y,w,d in
                 [(.446,-.12,.078,.078),(.67,-.167,.06,.062),(.99,-.209,.091,.065)]],
              ["wood_dark",wood])
    p.add("prism",wood,(0,-.210,.899),(1,.062,1),
          profile=[(-.236,-.02),(-.21,.074),(-.09,.114),(.07,.121),(.21,.076),(.236,-.02),(0,-.061)])
    p.add("prism",trim,(0,-.183,.7),(1,.042,1),
          profile=[(-.087,-.222),(.087,-.222),(.052,-.026),(.088,.17),(.025,.194),(-.081,.17),(-.052,-.037)])
    for x in (-.174,.174):
        bolt(p,x,-.172,.932,.012)
    return p.build()


def stool(rng, wood, trim):
    p=Part("stool_bar")
    p.add("lathe",wood,profile=[(0,.739),(.159,.739),(.199,.774),(.199,.803),(.172,.826),(0,.826)],seg=10)
    p.add("lathe",trim,profile=[(0,.817),(.154,.817),(.168,.828),(.143,.847),(0,.847)],seg=10)
    for i in range(3):
        angle=i*math.tau/3+math.pi/2
        leg(p,.103*math.cos(angle),.103*math.sin(angle),.77,.065,.57,"wood_dark")
    p.add("lathe","brass",profile=[(.151,.262),(.151,.289),(.124,.289),(.124,.262),(.151,.262)],seg=8,cap=False)
    return p.build()


def barrel(rng, wood, trim):
    p=Part("barrel_v2")
    n=12
    radial=[rng.uniform(.98,1.025) for _ in range(n)]
    def ring(z,r):
        return [(r*radial[i]*math.cos(i*math.tau/n),r*radial[i]*math.sin(i*math.tau/n),z) for i in range(n)]
    rings(p,[ring(z,r) for z,r in [(0,.273),(.042,.295),(.24,.338),(.49,.35),(.72,.33),(.91,.282),(.95,.263)]],
          ["wood_dark",wood,wood,wood,wood,trim])
    for z, profile in [(.14,[.319,.331,.342,.337]),(.755,[.326,.337,.318,.302])]:
        rings(p,[ring(z+offset,r) for offset,r in zip((0,.014,.066,.08),profile)],["iron"]*3,cap=False)
        bolt(p,.085,profile[1]*.964,z+.037,.012)
    for x in (-.124,-.041,.041,.124):
        p.add("box","wood_dark",(x,0,.9506),(.006,.485-abs(x)*.5,.0011),bevel=-1)
    return p.build()


def crate(rng, wood, trim):
    p=Part("crate_v2")
    p.add("box",trim,(0,0,.056),(.68,.60,.112))
    for sx in (-1,1):
        for sy in (-1,1):
            leg(p,sx*.311,sy*.285,.72,.091,0,trim)
    for sy in (-1,1):
        for z in (.17,.345,.52):
            p.add("box",wood,(0,sy*.297,z),(.671,.06,.134),bevel=-1)
        p.add("box",trim,(0,sy*.31,.632),(.684,.065,.086),bevel=.008)
        for x in (-.267,.267):
            bolt(p,x,sy*.347,.627)
    for sx in (-1,1):
        for z in (.17,.345,.52):
            p.add("box",wood,(sx*.316,0,z),(.061,.586,.133),bevel=-1)
    return p.build()


def bookcase(rng, wood, trim):
    p=Part("bookcase")
    p.add("box","wood_dark",(0,-.154,1.02),(1.11,.07,1.86))
    slab(p,1.25,.4,.115,0,wood,cut=.05)
    slab(p,1.25,.4,.091,1.906,wood,cut=.05)
    for x in (-.563,.563):
        p.add("prism",wood,(x,0,.98),(1,.33,1),
              profile=[(-.041,-.91),(.041,-.91),(.053,.37),(.061,.88),(-.062,.88)])
    for z in (.17,.62,1.06,1.49):
        p.add("box",trim,(0,.001,z),(1.12,.355,.052),bevel=.006)
        x=-.49
        for i in range(9):
            w=rng.uniform(.048,.102)
            height=rng.uniform(.16,.33)
            p.add("box",rng.choice(("brick","sage","wood_dark","ochre","cream")),
                  (x+w/2,.031,z+.025+height/2),(w,.18,height),bevel=-1)
            x+=w+.017
    return p.build()


MODELS = {
    "bar_counter": (counter, 950, ((0,0,.55),(3.04,.74,1.10))),
    "bar_counter_end": (counter, 500, ((0,0,.55),(.71,.74,1.10))),
    "table_round": (round_table, 450, ((0,0,.70),(1.04,1.04,.10))),
    "table_square": (square_table, 700, ((0,0,.72),(1.1,1.1,.11))),
    "chair_saloon": (chair, 560, ((0,0,.46),(.48,.43,.09))),
    "stool_bar": (stool, 450, ((0,0,.79),(.40,.39,.11))),
    "barrel_v2": (barrel, 400, ((0,0,.47),(.67,.67,.94))),
    "crate_v2": (crate, 790, ((0,0,.36),(.73,.69,.72))),
    "bookcase": (bookcase, 1000, ((0,0,1.0),(1.25,.4,2.0))),
}
