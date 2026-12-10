"""Original 4 m saloon kit, aligned to the current world module grid."""
import math
from core import Part
from furniture import octagon, rings, slab


def wood_run(p, bounds, materials):
    x0,x1,z0,z1=bounds
    count=max(1,int((x1-x0)/.34))
    step=(x1-x0)/count
    for i in range(count):
        p.add("box",materials[i%len(materials)],(x0+(i+.5)*step,0,(z0+z1)/2),
              (step-.003,.172,z1-z0),bevel=-1)


def wall(rng,wood,trim,kind):
    p=Part(kind)
    if kind=="kit_wall":
        panels=[(-2,2,0,4)]
    else:
        z0,z1=(0,2.52) if kind=="kit_doorway" else (1.10,2.56)
        panels=[(-2,-.77,0,4),(.77,2,0,4),(-.77,.77,z1,4)]
        if z0:
            panels.append((-.77,.77,0,z0))
        for x in (-.797,.797):
            p.add("box","wood_dark",(x,0,(z0+z1)/2+(.03 if z0==0 else 0)),(.119,.242,z1-z0+(.06 if z0==0 else .12)),bevel=.009)
        p.add("box",trim,(0,.015,z1+.022),(1.71,.258,.174),bevel=.011)
        if z0:
            p.add("box",trim,(0,.035,z0-.006),(1.81,.32,.12),bevel=.012)
    for bounds in panels:
        mats=[rng.choice([wood,wood,trim,"wood"]) for _ in range(5)]
        wood_run(p,bounds,mats)
    for x in (-1.953,1.953):
        p.add("box","wood_dark",(x,0,2),(.09,.205,4),bevel=.007)
    p.add("box",trim,(0,0,3.911),(3.999,.214,.174),bevel=.008)
    return p.build()


def porch(rng,wood,trim,kind):
    p=Part(kind)
    for i in range(8):
        y=-.718+i*.202
        p.add("box",wood if i%4 else trim,(0,y,.263),(3.98,.197,.09),bevel=.008)
    for y in (-.69,.67):
        p.add("box","wood_dark",(0,y,.17),(3.98,.095,.15),bevel=.008)
    for x in (-1.83,-.65,.65,1.83):
        for y in (-.67,.67):
            p.add("box",trim,(x,y,.123),(.133,.128,.246),bevel=.01)
    return p.build()


def steps(rng,wood,trim,kind):
    p=Part(kind)
    for i in range(4):
        h=.145*(i+1)
        p.add("box",wood if i%2 else trim,(0,.50-i*.285,h/2),(1.45,.295,h),bevel=.008)
    for x in (-.71,.71):
        p.add("prism","wood_dark",(x,.04,.025),(1,.08,1),rot=(0,0,math.pi/2),
              profile=[(-.60,0),(.63,0),(.61,.14),(-.58,.565)])
    return p.build()


def railing(rng,wood,trim,kind):
    p=Part(kind)
    for x in (-.95,.95):
        rings(p,[octagon(x,0,z,w,w,.022) for z,w in [(0,.102),(.84,.102),(.96,.151),(1.02,.108)]],[trim]*3)
    for x in (-.72,-.48,-.24,0,.24,.48,.72):
        rings(p,[octagon(x,0,z,w,w,.009) for z,w in [(.15,.06),(.43,.045),(.77,.08),(.90,.061)]],[wood]*3)
    for z in (.115,.892):
        p.add("box",trim,(0,0,z),(1.89,.116,.093),bevel=.012)
    return p.build()


def roof(rng,wood,trim,kind):
    p=Part(kind)
    for i in range(8):
        y=-1.751+i*.5
        p.add("prism",rng.choice(("brick","wood","wood_dark")),(0,y,0),(1,.5,1),
              profile=[(-2,0),(0,1.28),(2,0),(1.875,0),(0,1.184),(-1.875,0)])
    for x,sign in [(-1,-1),(1,1)]:
        p.add("box",trim,(x,0,.632),(2.38,.093,.091),rot=(0,sign*.565,0))
    return p.build()


def beam(rng,wood,trim,kind):
    p=Part(kind)
    rings(p,[octagon(0,0,z,w,d,.031) for z,w,d in [(0,.326,.298),(.07,.326,.298),(.105,.282,.242),
                 (.27,.213,.206),(3.55,.235,.22),(3.78,.314,.265),(4.0,.314,.265)]],
          [trim,trim,wood,wood,wood,trim])
    return p.build()


def floor_tile(rng,wood,trim,kind):
    p=Part(kind)
    for i in range(10):
        x=-1.8+i*.4
        seam=rng.uniform(-1.0,1.0)
        for a,b in [(-2,seam),(seam,2)]:
            p.add("box",rng.choice((wood,wood,trim,"wood")),(x,(a+b)/2,.049),(.394,b-a-.004,.098),bevel=-1)
    return p.build()


def door(rng,wood,trim,kind):
    p=Part(kind)
    p.add("box","wood_dark",(.726,0,1.20),(1.452,.094,2.4),bevel=.013)
    for z in (.64,1.66):
        p.add("prism",wood,(.726,.055,z),(1,.027,1),profile=[
            (-.54,-.411),(.54,-.411),(.54,.273),(.38,.424),(-.38,.424),(-.54,.273)])
        p.add("prism",trim,(.726,.074,z),(1,.022,1),profile=[
            (-.40,-.295),(.40,-.295),(.40,.201),(.29,.314),(-.29,.314),(-.40,.201)])
    for z in (.29,2.10):
        p.add("box","iron",(.092,.066,z),(.173,.062,.089),bevel=.008)
    p.add("lathe","brass",loc=(1.295,.045,1.02),rot=(-math.pi/2,0,0),
          profile=[(0,0),(.029,0),(.032,.026),(.054,.039),(.047,.063),(0,.067)],seg=8)
    return p.build()


def divider(rng,wood,trim,kind):
    p=Part(kind)
    slab(p,2.05,.26,.097,0,trim,cut=.042)
    slab(p,2.05,.26,.075,1.28,wood,cut=.043)
    wood_run(p,(-.97,.97,.060,1.31),[wood,trim,wood])
    for x in (-.974,.974):
        p.add("box","wood_dark",(x,0,.662),(.102,.24,1.27),bevel=.012)
    return p.build()


def facade(rng,wood,trim,kind):
    p=Part(kind)
    wood_run(p,(-2,2,3.98,5.55),[wood,wood,trim])
    for x in (-1.9,1.9):
        p.add("box","wood_dark",(x,0,4.78),(.143,.22,1.58),bevel=.012)
    p.add("prism",trim,(0,.015,5.45),(1,.25,1),profile=[
        (-2,-.05),(2,-.05),(1.93,.16),(.91,.18),(.51,.42),(-.51,.42),(-.91,.18),(-1.93,.16)])
    p.add("box","wood_dark",(0,.133,4.78),(2.81,.11,.73),bevel=.022)
    p.add("box","wood", (0,.195,4.78),(2.64,.034,.59),bevel=.01)
    p.add("box",trim,(0,.03,4.0),(3.999,.35,.11),bevel=.013)
    return p.build()


MODELS={}
for name, maker, budget, box in [
    ("kit_wall",wall,580,((0,0,2),(4,.20,4))),
    ("kit_doorway",wall,620,None),("kit_windowbay",wall,650,None),
    ("kit_porch",porch,820,((0,0,.265),(3.98,1.63,.09))),
    ("kit_steps",steps,330,None),("kit_railing",railing,880,((0,0,.51),(2.0,.14,1.02))),
    ("kit_roof",roof,260,None),("kit_beam",beam,130,((0,0,2),(.34,.30,4))),
    ("kit_floor",floor_tile,250,((0,0,.049),(4,4,.098))),
    ("kit_door_leaf",door,340,((.726,0,1.2),(1.452,.096,2.4))),
    ("kit_divider",divider,410,((0,0,.68),(2.05,.26,1.36))),
    ("kit_facade_crown",facade,440,((0,0,4.77),(4,.20,1.55))),
]:
    MODELS[name]=(maker,budget,box)

COMPOUND = {
    "kit_doorway": [((-1.385,0,2),(1.23,.20,4)),((1.385,0,2),(1.23,.20,4)),((0,0,3.26),(1.54,.20,1.48))],
    "kit_windowbay": [((-1.385,0,2),(1.23,.20,4)),((1.385,0,2),(1.23,.20,4)),
                      ((0,0,3.28),(1.54,.20,1.44)),((0,0,.55),(1.54,.20,1.10))],
    "kit_steps": [((0,.50-i*.285,.145*(i+1)/2),(1.45,.295,.145*(i+1))) for i in range(4)],
}

PIVOTS = {"kit_roof": "eave_center", "kit_door_leaf":"left_hinge", "kit_facade_crown":"wall_module_base"}
