"""Desert staging props with understated shapes and weathered tones."""
import math
from core import Part, empty
from decor import rod
from furniture import octagon, rings
from mathutils import Vector


def saguaro(rng,wood,trim,kind):
    p=Part(kind)
    p.add("lathe","cactus",profile=[(0,0),(.161,0),(.173,.15),(.153,1.7),(.137,2.37),
                                                           (.108,2.49),(.046,2.54),(0,2.55)],seg=8)
    for side in (-1,1):
        h=rng.uniform(.78,1.21)
        x=.49*side
        rod(p,"sage",(.13*side,0,h),(x,0,h+.075),.211,7)
        p.add("lathe","cactus",(x,0,0),profile=[(0,h),(.084,h),(.111,h+.088),(.093,h+.62),
                                              (.07,h+.74),(0,h+.77)],seg=7)
    return p.build()


def rock(rng,wood,trim,kind):
    p=Part(kind)
    specs=[(0,.88,.63,"mountain"),(.118,1.08,.72,"rock"),(.40,.81,.62,"rock"),(.49,.53,.42,"wood_pale")]
    rings(p,[octagon(z*.20,-z*.11,z+(.0 if i==0 else rng.uniform(-.016,.016)),w,d,.136)
             for i,(z,w,d,mat) in enumerate(specs)],[mat for z,w,d,mat in specs[1:]])
    return p.build()


def dead_tree(rng,wood,trim,kind):
    p=Part(kind)
    sections=[(0,0,0,.46,.39),(.09,0,.45,.28,.26),(.13,.04,1.17,.23,.21),(.31,.03,1.93,.16,.17),(.41,.013,2.61,.045,.06)]
    rings(p,[octagon(x,y,z,w,d,min(.044,w*.22)) for x,y,z,w,d in sections],["wood_dark",wood,wood,trim])
    for a,b,c in [
        ((.23,.023,1.38),(-.31,-.06,1.65),(-.64,-.09,2.14)),
        ((.29,.033,1.80),(.66,.068,2.05),(.71,.079,2.40)),
        ((.09,.025,.79),(-.43,.17,1.10),(-.59,.21,1.17)),
    ]:
        rod(p,wood,a,b,.141)
        rod(p,trim,b,c,.089)
    return p.build()


def fence(rng,wood,trim,kind):
    p=Part(kind)
    for i,x in enumerate((-.90,.9)):
        rings(p,[octagon(x,0,z,w,d,.021) for z,w,d in [(0,.17,.17),(.098,.154,.156),
              (1.01-i*.056,.158,.144),(1.126-i*.049,.101,.108)]],["wood_dark",wood,trim])
    rod(p,wood,(-.90,0,.699),(.9,.019,.813),.14,4)
    rod(p,trim,(-.90,.032,.347),(.90,-.017,.424),.122,4)
    return p.build()


def signpost(rng,wood,trim,kind):
    p=Part(kind)
    rings(p,[octagon(z*.03,0,z,w,w,.019) for z,w in [(0,.19),(.17,.18),(1.43,.124),(2.13,.104)]],[trim,wood,wood])
    for z,side,material in [(1.81,1,wood),(1.48,-1,trim)]:
        p.add("prism",material,(side*.19,.074,z),(1,.061,1),rot=(0,.06,0),
              profile=[(side*-.37,-.093),(side*.24,-.093),(side*.37,0),
                       (side*.24,.102),(side*-.37,.102)])
    return p.build()


def tower(rng,wood,trim,kind):
    p=Part(kind)
    for side in (-1,1):
        for end in (-1,1):
            rod(p,wood,(side*1.48,end*1.48,.13),(side*.92,end*.92,4.90),.30,4)
            rod(p,trim,(side*1.42,end*1.42,.96),(-side*1.0,end*1.0,4.45),.165,4)
            if not kind.endswith("_lod1"):
                rod(p,trim,(side*1.42,end*1.42,.96),(side*1.0,-end*1.0,4.45),.165,4)
            p.add("box","rock",(side*1.48,end*1.48,.15),(.46,.46,.30),bevel=-1)
    segments = 8 if kind.endswith("_lod1") else 12
    p.add("lathe",wood,profile=[(0,4.60),(1.61,4.60),(1.72,4.82),(1.72,7.88),
                                 (1.60,8.03),(0,8.03)],seg=segments)
    for z in (4.92,7.52):
        p.add("lathe","iron",profile=[(1.71,z),(1.77,z+.024),(1.77,z+.169),(1.71,z+.197)],seg=segments,cap=False)
    p.add("lathe",trim,profile=[(0,7.94),(1.76,7.94),(1.79,8.10),(1.21,8.42),
                                 (.33,8.86),(.26,9.0),(0,9.0)],seg=segments)
    return p.build()


def scrub(rng,wood,trim,kind):
    p=Part(kind)
    for i in range(7):
        a=i*math.tau/7+rng.uniform(-.3,.3)
        r=rng.uniform(.09,.27)
        p.add("sphere",rng.choice(("sage","leaf","dry")),(r*math.cos(a),r*math.sin(a),.17+r*.66),
              (.35,.32,.34),rot=(0,rng.uniform(-1,1),a))
    p.add("sphere","sage",(0,0,.18),(.52,.46,.36),sub=1)
    return p.build()


def grass(rng,wood,trim,kind):
    p=Part(kind)
    for i in range(9):
        a=i*math.tau/9+rng.uniform(-.24,.24)
        radius=rng.uniform(.0,.11)
        h=rng.uniform(.24,.51)
        p.add("prism",rng.choice(("dry","hay","wood_pale")),(radius*math.cos(a),radius*math.sin(a),0),
              (1,.009,1),rot=(0,0,a),profile=[(-.015,0),(.023,0),(.082,h*.49),(.13,h),(.069,h*.54)])
    return p.build()


def windpump(rng,wood,trim,kind):
    p=Part(kind)
    for sx in (-1,1):
        for sy in (-1,1):
            rod(p,"iron",(sx*1.03,sy*.86,.062),(sx*.39,sy*.39,5.66),.17,4)
            p.add("box","rock",(sx*1.03,sy*.86,.087),(.31,.31,.174),bevel=-1)
        for z,r in [(.70,.91),(2.42,.73),(4.30,.53),(5.15,.45)]:
            rod(p,wood,(-r,sx*r*.88,z),(r,sx*r*.88,z),.091,4)
            rod(p,wood,(sx*r,-r*.88,z),(sx*r,r*.88,z),.091,4)
        rod(p,"iron",(sx*.93,-.87,1.10),(sx*.47,.42,4.90),.075,4)
    rod(p,"iron",(0,0,5.47),(0,0,6.31),.161)
    rod(p,"iron",(0,-.29,6.32),(0,.58,6.32),.153)
    for i in range(10):
        angle=i*math.tau/10
        p.add("prism","iron",(0,.55,6.32),(1,.032,1),rot=(0,angle,0),
              profile=[(.22,-.046),(1.44,-.16),(1.57,.087),(.49,.118)])
    p.add("cyl","brass",(0,.595,6.32),(.28,.28,.119),rot=(math.pi/2,0,0),seg=8)
    p.add("prism","wood_pale",(0,-.53,6.34),(1,.05,1),rot=(0,0,math.pi/2),
          profile=[(-.32,-.14),(.42,-.22),(.64,.02),(.52,.31),(-.32,.18)])
    return p.build()


def wagon(rng,wood,trim,kind):
    p=Part(kind)
    for x in (-.69,-.345,0,.345,.69):
        p.add("box",wood,(x,-.06,.76),(.339,2.28,.116),bevel=.01)
    for x in (-.812,.812):
        p.add("prism",trim,(x,-.06,1.0),(1,.09,1),rot=(0,0,math.pi/2),
              profile=[(-1.13,-.184),(1.13,-.184),(1.11,.039),(.85,.244),(-.95,.244),(-1.13,.14)])
        rod(p,wood,(x*.59,.60,.71),(x*.59,2.31,.83),.086,4)
    axle_height = .531
    for y in (-.86,.75):
        rod(p,"iron",(-1.03,y,axle_height),(1.03,y,axle_height),.104,4)
        for side in (-1,1):
            x=side*.959
            p.add("lathe","wood_dark",(x,y,axle_height),rot=(0,math.pi/2,0),profile=[
                (.461,-.041),(.515,-.041),(.531,-.015),(.529,.047),(.466,.047),(.461,-.041)],seg=10,cap=False)
            for i in range(5):
                a=i*math.tau/5
                t=(x,y+.475*math.sin(a),axle_height+.475*math.cos(a))
                rod(p,wood,(x,y,axle_height),t,.047,4)
            rod(p,trim,(x-.072,y,axle_height),(x+.072,y,axle_height),.133,6)
    return p.build()


def donkey(rng,wood,trim,kind):
    root=empty(kind)
    body=Part("Body")
    body.add("lathe","fur",loc=(0,0,.81),rot=(-math.pi/2,0,0),size=(.76,1,1),
             profile=[(0,-.62),(.239,-.562),(.30,-.31),(.292,.20),(.241,.48),(0,.55)],seg=8)
    body.add("lathe","fur",loc=(0,.36,.83),rot=(-.41,0,0),size=(.83,1,1),
             profile=[(.155,0),(.22,.135),(.174,.29),(.121,.502),(0,.55)],seg=8)
    body.build(parent=root)
    head=Part("Head")
    head.add("lathe","fur",loc=(0,.55,1.30),rot=(-1.95,0,0),size=(.87,1,1),
             profile=[(0,-.16),(.108,-.14),(.166,-.05),(.153,.12),(.121,.235),(0,.267)],seg=8)
    head.add("lathe","cream",loc=(0,.76,1.218),rot=(-1.98,0,0),size=(.9,1,1),
             profile=[(0,-.065),(.123,-.033),(.13,.009),(.094,.071),(0,.079)],seg=8)
    for side in (-1,1):
        x=side*.095
        rings(head,[octagon(x*t,.498,z,w,d,.009) for t,z,w,d in
                    [(1,1.397,.088,.081),(1.31,1.60,.073,.06),(1.53,1.743,.031,.028)]],["fur","fur_dark"])
        head.add("sphere","eyes",(side*.13,.617,1.339),(.044,.045,.059))
    head.build(parent=root,origin=(0,.43,1.21))
    tail=Part("Tail")
    rod(tail,"fur_dark",(0,-.482,.961),(.045,-.66,.606),.047)
    tail.add("sphere","fur_dark",(.045,-.657,.582),(.096,.081,.19))
    tail.build(parent=root,origin=(0,-.482,.961))
    for label,sign in [("L",-1),("R",1)]:
        for index,y in [("F",.31),("B",-.408)]:
            x=sign*.132
            foot=Part("Leg"+index+label)
            rings(foot,[octagon(x,y+dy,z,w,w,.014) for dy,z,w in
                        [(.023,0,.107),(.013,.083,.101),(-.035,.316,.075),(.0,.673,.136)]],
                  ["charcoal","fur","fur"])
            foot.build(parent=root,origin=(x,y,.629))
    return root


MODELS={}
for name,maker,budget,box in [
    ("desert_saguaro",saguaro,340,None),("desert_rock",rock,68,None),
    ("desert_snag",dead_tree,220,None),("ranch_fence",fence,170,((0,0,.52),(1.96,.21,1.04))),
    ("trail_signpost",signpost,105,None),("ranch_water_tower",tower,610,None),
    ("desert_scrub",scrub,190,None),("dry_grass_clump",grass,170,None),
    ("ranch_windpump",windpump,640,None),("ranch_wagon",wagon,1040,None),
    ("ranch_water_tower_lod1",tower,460,None),("ranch_donkey",donkey,780,None),
]:
    MODELS[name]=(maker,budget,box)
