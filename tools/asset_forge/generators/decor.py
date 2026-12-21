"""Original saloon casework, lighting and decoration."""
import math
from mathutils import Vector

from core import Part, empty
from furniture import bolt, octagon, plate, rings, slab


def rod(p, material, a, b, diameter, sides=6):
    a, b = Vector(a), Vector(b)
    axis = b-a
    p.add("cyl", material, (a+b)/2, (diameter,diameter,axis.length),
          rot=axis.to_track_quat("Z","Y").to_euler(),seg=sides)


def bench(rng, wood, trim):
    p=Part("bench")
    slab(p,1.8,.42,.092,.408,wood,y=.027,cut=.055)
    for x in (-.67,.67):
        rings(p,[octagon(x,y,z,w,d,.018) for y,z,w,d in
                 [(.025,0,.19,.31),(.025,.088,.21,.33),(.015,.45,.16,.28)]],["iron",trim])
        rings(p,[octagon(x,y,z,.075,.075,.014) for y,z in
                 [(-.115,.43),(-.137,.69),(-.186,.97)]], ["wood_dark",trim])
    p.add("prism",wood,(0,-.17,.84),(1,.061,1),profile=[
        (-.88,-.14),(.88,-.14),(.86,.111),(.56,.135),(.4,.108),(-.4,.108),(-.56,.135),(-.86,.111)])
    for x in (-.67,.67):
        bolt(p,x,-.133,.868,.015)
    return p.build()


def back_bar(rng,wood,trim):
    p=Part("back_bar")
    slab(p,3.10,.44,.10,0,trim,y=.21,cut=.06)
    p.add("box","wood_dark",(0,.215,.53),(3.02,.405,.88))
    slab(p,3.11,.56,.11,.88,wood,y=.25,cut=.045)
    p.add("box","wood_dark",(0,.042,1.99),(3.06,.08,2.1))
    for x in (-1.43,-.68,.68,1.43):
        p.add("box",trim,(x,.164,2.016),(.102,.24,2.05),bevel=.014)
    for side in (-1,1):
        for z in (1.36,1.78,2.20,2.62):
            p.add("box",wood,(side*1.058,.173,z),(.68,.283,.059),bevel=.012)
    plate(p,0,.102,2.05,1.31,1.66,.08,wood)
    plate(p,0,.150,2.05,1.17,1.47,.026,"water")
    for x in (-1.05,0,1.05):
        plate(p,x,.432,.486,.87,.57,.047,wood)
        bolt(p,x,.467,.635,.024)
    slab(p,3.11,.43,.12,3.00,wood,y=.19,cut=.06)
    p.add("prism",trim,(0,.13,3.1),(1,.20,1),profile=[
        (-1.16,0),(1.16,0),(.86,.105),(.57,.105),(.31,.27),(-.31,.27),(-.57,.105),(-.86,.105)])
    return p.build()


def wardrobe(rng,wood,trim):
    p=Part("wardrobe")
    slab(p,1.06,.60,.115,0,trim,cut=.047)
    p.add("box","wood_dark",(0,-.035,.989),(.97,.51,1.84),bevel=.022)
    slab(p,1.08,.615,.12,1.86,wood,cut=.05)
    plate(p,0,.234,1.959,.86,.216,.073,trim)
    for side in (-1,1):
        x=side*.241
        plate(p,x,.235,1.006,.465,1.66,.082,wood)
        plate(p,x,.286,1.03,.319,1.34,.025,trim)
        bolt(p,side*.081,.309,.989,.023)
    return p.build()


def chandelier(rng,wood,trim):
    p=Part("chandelier")
    p.add("lathe","iron",(0,0,-.87),profile=[(.48,-.043),(.51,-.029),(.543,.022),(.53,.047),
               (.478,.047),(.457,.006),(.48,-.043)],seg=12,cap=False)
    rod(p,"iron",(0,0,-.29),(0,0,0),.032)
    for i in range(6):
        angle=i*math.tau/6
        x,y=.49*math.cos(angle),.49*math.sin(angle)
        rod(p,wood,(0,0,-.86),(x,y,-.87),.049,4)
        if i%2==0:
            rod(p,"iron",(0,0,-.25),(x,y,-.847),.017,4)
        p.add("lathe","brass",(x,y,0),profile=[(0,-.83),(.061,-.83),(.062,-.807),
              (.039,-.784),(.035,-.746),(0,-.746)],seg=6)
        p.add("lathe","cream",(x,y,0),profile=[(0,-.765),(.029,-.765),(.027,-.665),(0,-.665)],seg=6)
        p.add("sphere","lamp_glow",(x,y,-.647),(.036,.030,.064))
    return p.build()


def wall_lamp(rng,wood,trim):
    p=Part("wall_lamp")
    plate(p,0,.018,0,.14,.235,.036,trim)
    rod(p,"iron",(0,.032,-.078),(0,.151,-.087),.029)
    rod(p,"iron",(0,.144,-.088),(0,.22,-.064),.029)
    p.add("lathe","brass",(0,.212,0),profile=[(0,-.092),(.043,-.092),(.068,-.057),
           (.058,-.026),(.029,-.01),(0,-.01)],seg=8)
    p.add("lathe","glass_clear",(0,.212,0),profile=[(.029,-.01),(.052,.031),(.043,.082),
           (.026,.132),(.032,.183)],seg=8,cap=False)
    p.add("sphere","lamp_glow",(0,.215,.033),(.035,.035,.086))
    return p.build()


def piano(rng,wood,trim):
    p=Part("piano")
    slab(p,1.48,.46,.115,0,trim,y=-.124,cut=.04)
    p.add("prism","wood_dark",(0,-.115,.75),(1,.43,1),
          profile=[(-.735,-.65),(.735,-.65),(.735,.50),(.64,.62),(-.64,.62),(-.735,.50)])
    slab(p,1.56,.51,.074,1.371,wood,y=-.105,cut=.05)
    slab(p,1.55,.34,.086,.649,trim,y=.169,cut=.05)
    for x in (-.666,.666):
        rings(p,[octagon(x,y,z,w,d,.016) for y,z,w,d in [
            (.227,0,.073,.075),(.227,.09,.092,.083),(.214,.39,.066,.079),(.208,.676,.109,.115)]], [trim]*3)
    for i in range(19):
        x=(i-9)*.067
        p.add("box","cream",(x,.194,.745),(.064,.229,.026),bevel=-1)
        if i%7 not in (2,6) and i<18:
            p.add("box","charcoal",(x+.033,.145,.768),(.035,.132,.022),bevel=-1)
    plate(p,0,.116,1.092,1.27,.418,.051,wood)
    plate(p,0,.148,1.089,1.08,.286,.025,trim)
    p.add("box","paper",(0,.180,1.087),(.28,.023,.20),rot=(-.22,0,0),bevel=-1)
    return p.build()


def stove(rng,wood,trim):
    p=Part("stove")
    p.add("lathe","iron",profile=[(0,.14),(.16,.14),(.232,.19),(.249,.31),(.234,.47),
          (.190,.60),(.135,.62),(.087,.73),(.059,.76),(0,.76)],seg=10)
    p.add("lathe","charcoal",profile=[(0,.72),(.062,.72),(.062,3.19),(.072,3.19),(.072,3.2),(0,3.2)],seg=8)
    for i in range(3):
        angle=i*math.tau/3+math.pi/6
        x,y=math.cos(angle),math.sin(angle)
        rod(p,"iron",(x*.245,y*.245,.033),(x*.127,y*.127,.248),.067,4)
        p.add("box","iron",(x*.242,y*.242,.024),(.085,.085,.048),bevel=-1)
    plate(p,0,.237,.369,.231,.24,.055,"charcoal")
    for x in (-.091,.091):
        bolt(p,x,.274,.39,.017)
    p.add("box","brass",(0,.27,.325),(.093,.025,.02),bevel=-1)
    return p.build()


def clock(rng,wood,trim):
    root=empty("wall_clock")
    p=Part("Case")
    plate(p,0,.055,.048,.383,1.0,.11,wood)
    plate(p,0,.122,-.205,.287,.41,.026,"wood_dark")
    p.add("cyl","brass",(0,.126,.24),(.305,.305,.04),rot=(math.pi/2,0,0),seg=12)
    p.add("cyl","cream",(0,.15,.24),(.265,.265,.022),rot=(math.pi/2,0,0),seg=12)
    for i in range(12):
        angle=i*math.tau/12
        p.add("box","charcoal",(.108*math.sin(angle),.164,.24+.108*math.cos(angle)),
              (.007,.005,.015),rot=(0,angle,0),bevel=-1)
    for a,l in [(.42,.091),(-.9,.064)]:
        p.add("box","charcoal",(math.sin(a)*l/2,.172,.24+math.cos(a)*l/2),
              (.012,.008,l),rot=(0,a,0),bevel=-1)
    p.build(parent=root)
    pendulum=Part("Pendulum")
    pendulum.add("box","brass",(0,.149,-.135),(.012,.012,.28),bevel=-1)
    pendulum.add("cyl","brass",(0,.15,-.279),(.084,.084,.019),rot=(math.pi/2,0,0),seg=10)
    pendulum.build(parent=root,origin=(0,0,.02))
    return root


def frame(rng,wood,trim):
    p=Part("picture_frame")
    # Open mitred surround leaves the centre available for the game painting.
    outer=octagon(0,0,0,1.08,.78,.043)
    inner=octagon(0,0,0,.94,.642,.028)
    def profile(shape, depth):
        return [(x,depth,z) for x,z,_ in shape]
    sections=[profile(outer,0),profile(outer,.031),profile(inner,.04),profile(inner,.005),profile(outer,0)]
    rings(p,sections,["wood_dark","brass",trim,"wood_dark"],cap=False)
    return p.build()


def rug(rng,wood,trim):
    p=Part("rug")
    slab(p,3.,2.,.012,0,"brick",cut=.078)
    for x in (-1.286,1.286):
        p.add("box","ochre",(x,0,.0122),(.038,1.65,.002),bevel=-1)
    for y in (-.807,.807):
        p.add("box","ochre",(0,y,.0121),(2.53,.036,.002),bevel=-1)
    for i in range(-2,3):
        p.add("box","cream",(i*.38,0,.0124),(.17,.17,.002),rot=(0,0,math.pi/4),bevel=-1)
    for x in (-1.18,1.18):
        for i in range(-3,4):
            p.add("box","wood_pale",(x,i*.2,.0124),(.075,.019,.002),rot=(0,0,.68),bevel=-1)
    return p.build()


def lantern(rng,wood,trim):
    p=Part("lantern")
    p.add("lathe","iron",profile=[(0,0),(.077,0),(.096,.028),(.082,.071),(0,.071)],seg=6)
    p.add("lathe","glass_clear",profile=[(.055,.058),(.077,.102),(.071,.207),(.058,.239)],seg=6,cap=False)
    p.add("lathe","iron",profile=[(.061,.233),(.084,.237),(.091,.254),(.044,.30),(.023,.321),(0,.321)],seg=6)
    p.add("lathe","brass",profile=[(.017,.308),(.038,.331),(.04,.373),(.024,.394),
                                     (.012,.379),(.02,.368),(.019,.343),(.017,.308)],seg=8,cap=False)
    for i in range(6):
        a=i*math.tau/6
        rod(p,"iron",(.073*math.cos(a),.073*math.sin(a),.047),
            (.076*math.cos(a),.076*math.sin(a),.248),.014,4)
    p.add("sphere","lamp_glow",(0,0,.115),(.053,.053,.092))
    return p.build()


def display_case(rng,wood,trim):
    p=Part("display_case")
    slab(p,1.29,.53,.115,0,trim,cut=.046)
    p.add("box","wood_dark",(0,-.013,.42),(1.17,.449,.62))
    slab(p,1.27,.53,.082,.688,wood,cut=.045)
    slab(p,1.26,.51,.07,1.28,wood,cut=.045)
    for x in (-.564,.564):
        for y in (-.198,.193):
            p.add("box",trim,(x,y,1.027),(.062,.066,.562),bevel=.008)
        p.add("box","glass_clear",(x,0,1.022),(.02,.372,.507),bevel=-1)
    p.add("box","glass_clear",(0,.191,1.022),(1.07,.02,.507),bevel=-1)
    p.add("box","wood_dark",(0,-.175,1.016),(1.07,.029,.499),bevel=-1)
    for x in (-.34,0,.34):
        plate(p,x,.233,.35,.29,.45,.046,wood)
        bolt(p,x,.272,.446,.013)
    return p.build()


MODELS = {
    "bench": (bench,420,((0,0,.45),(1.8,.42,.09))),
    "back_bar": (back_bar,1150,((0,.24,1.55),(3.11,.48,3.10))),
    "wardrobe": (wardrobe,470,((0,0,1.03),(1.08,.615,2.06))),
    "chandelier": (chandelier,940,None),
    "wall_lamp": (wall_lamp,450,None),
    "piano": (piano,780,((0,-.06,.72),(1.55,.65,1.44))),
    "stove": (stove,430,((0,0,.37),(.54,.54,.74))),
    "wall_clock": (clock,520,None),
    "picture_frame": (frame,100,None),
    "rug": (rug,390,None),
    "lantern": (lantern,620,None),
    "display_case": (display_case,690,((0,0,.67),(1.29,.53,1.34))),
}
PIVOTS = {
    "chandelier": "ceiling_hook",
    "wall_lamp": "wall_back_at_center",
    "wall_clock": "wall_back_at_center",
    "picture_frame": "wall_back_at_center",
}
