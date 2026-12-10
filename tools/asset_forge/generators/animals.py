"""Original jointed animal silhouettes for staging, on the same local axes as Animal."""
import math

from core import Part, empty
from decor import rod
from furniture import octagon, rings


def joint_leg(root,name,x,y,h,foot,upper,knee):
    limb=Part(name)
    rings(limb,[octagon(x,y+dy,z,w,w,w*.24) for dy,z,w in [
        (foot*.11,0,foot),(.013,h*.16,foot), (knee,h*.56,upper*.69), (0,h,upper)]],
        ["fur_dark","fur","fur"])
    limb.build(parent=root,origin=(x,y,h*.9))


def quadruped(rng, wood, trim, kind):
    spec={
        "ranch_dog": dict(length=.79, radius=.17, belly=.42, skull=.139, width=.19, coat="fur", muzzle="fur_dark"),
        "barn_cat": dict(length=.50, radius=.106, belly=.232, skull=.101, width=.144, coat="fur", muzzle="ceramic"),
        "ranch_cow": dict(length=1.61, radius=.389, belly=1.04, skull=.259, width=.430, coat="fur", muzzle="ceramic"),
    }[kind]
    L,R,B,H,W=[spec[k] for k in ("length","radius","belly","skull","width")]
    body=Part("Body")
    root=empty(kind)
    body.add("lathe", spec["coat"],loc=(0,0,B),rot=(-math.pi/2,0,0),size=(.94,1,1),
             profile=[(0,-L*.49),(R*.74,-L*.45),(R,-L*.24),(R*.95,L*.15),
                      (R*.87,L*.38),(R*.59,L*.47),(0,L*.50)],seg=8)
    body.add("sphere","fur",(0,L*.37,B+H*.17),(R*1.6,L*.30,H*2.15),sub=1)
    if kind=="ranch_dog":
        body.add("lathe","cloth_red",loc=(0,L*.45,B+H*.20),rot=(-1.27,0,0),
                 profile=[(R*.66,-.018),(R*.78,-.01),(R*.78,.014),(R*.66,.019)],seg=8,cap=False)
    if kind=="ranch_cow":
        body.add("sphere","cream",(0,L*.20,B-R*.64),(R*1.14,R*1.02,R*.69),sub=1)
    body.build(parent=root)
    y=L*.65
    z=B+H*(.74 if kind=="barn_cat" else .48)
    head=Part("Head")
    head.add("lathe",spec["coat"],loc=(0,y,z),rot=(-1.69,0,0),size=(W/(H*1.62),1,1),
             profile=[(0,-H*.90),(H*.65,-H*.69),(H*.81,0),(H*.63,H*.48),(H*.46,H*.99),(0,H*1.09)],seg=8)
    muzzle_width = W*(.80 if kind=="ranch_cow" else .57 if kind=="barn_cat" else .67)
    muzzle_forward = .66 if kind=="barn_cat" else .97
    head.add("sphere",spec["muzzle"],(0,y+H*muzzle_forward,z-H*.24),
             (muzzle_width,H*.78,H*.67),sub=1)
    for side in (-1,1):
        sx=side*W*.338
        eye_pos=(side*W*.388,y+H*.34,z+H*.25)
        head.add("sphere","eyes",eye_pos,(W*.17,H*.22,H*.29),sub=1)
        if kind=="ranch_cow":
            rod(head,"cream",(side*W*.39,y-H*.31,z+H*.54),
                (side*W*1.14,y-H*.43,z+H*.76),H*.21,6)
            rod(head,"cream",(side*W*1.13,y-H*.43,z+H*.74),
                (side*W*1.47,y-H*.37,z+H*1.08),H*.106,5)
            head.add("sphere","fur_dark",(side*W*.55,y-H*.02,z+H*.49),(W*.45,H*.56,H*.21))
        else:
            ear_y=y-H*.33
            ear_h=H*(1.12 if kind=="ranch_dog" else .85)
            rings(head,[octagon(sx*t,ear_y-H*.18*(t-1),z+H*.41+dz,w,d,min(w,d)*.24)
                        for t,dz,w,d in [(1,0,W*.35,H*.43),(1.2,ear_h*.7,W*.25,H*.23),
                                          (1.34,ear_h,W*.075,H*.11)]],["fur","fur_dark"])
    head.build(parent=root,origin=(0,L*.46,B+H*.2))
    tail=Part("Tail")
    if kind=="barn_cat":
        rod(tail,"fur_dark",(0,-L*.43,B+H*.13),(.008,-L*.64,B+H*.66),H*.25)
        rod(tail,"fur_dark",(.008,-L*.64,B+H*.65),(.024,-L*.65,B+H*1.72),H*.22)
        rod(tail,"fur_dark",(.024,-L*.65,B+H*1.72),(.035,-L*.53,B+H*2.36),H*.19)
    else:
        end_z=B+(-H*.71 if kind=="ranch_cow" else H*.19)
        rod(tail,"fur_dark",(0,-L*.42,B+H*.18),(.012,-L*.63,B+H*.35),H*.22)
        rod(tail,"fur_dark",(.012,-L*.63,B+H*.35),(.032,-L*.74,end_z),H*.16)
    tail.build(parent=root,origin=(0,-L*.42,B+H*.18))
    for label,sign in [("L",-1),("R",1)]:
        for index,py in [("F",L*.303),("B",-L*.329)]:
            joint_leg(root,"Leg"+index+label,sign*R*.55,py,B-R*.35,
                      R*(.39 if kind=="barn_cat" else .54),R*(.61 if kind=="barn_cat" else .80),
                      -R*.35 if index=="B" else R*.10)
    return root


def hen(rng,wood,trim,kind):
    p=Part("Body")
    root=empty(kind)
    p.add("lathe","cream",(.0,0,.226),rot=(-1.46,0,0),size=(.88,.97,1),
          profile=[(0,-.159),(.061,-.14),(.112,-.083),(.122,.032),(.098,.123),(0,.155)],seg=8)
    for x in (-.039,0,.039):
        p.add("prism","white",(x,-.115,.247),(1,.024,1),rot=(0,.08*x/.039,math.pi/2),
              profile=[(-.09,-.027),(.023,-.032),(.015,.028),(-.11,.102),(-.123,.067)])
    p.build(parent=root)
    head=Part("Head")
    head.add("lathe","white",loc=(0,.089,0),profile=[(.059,.234),(.058,.271),(.057,.318),
             (.067,.367),(.048,.402),(0,.411)],seg=8)
    head.add("cone","beak",(0,.159,.362),(.044,.045,.089),rot=(-math.pi/2,0,0),seg=5)
    head.add("prism","comb",(0,.104,.416),(1,.022,1),rot=(0,0,math.pi/2),
             profile=[(-.048,-.019),(.043,-.021),(.038,.023),(.014,.039),(-.005,.014),(-.024,.027)])
    for side in (-1,1):
        head.add("sphere","eyes",(side*.052,.121,.378),(.019,.017,.021))
    head.build(parent=root,origin=(0,.075,.271))
    for label, side in (("L",-1),("R",1)):
        wing=Part("Wing"+label)
        wing.add("sphere","white",(side*.101,-.035,.233),(.062,.202,.125),rot=(.35,0,0),sub=1)
        wing.build(parent=root,origin=(side*.098,.029,.253))
        foot=Part("Leg"+label)
        x=side*.044
        rod(foot,"beak",(x,0,.020),(x,-.003,.154),.022,5)
        for out in (-.019,.019):
            rod(foot,"beak",(x,0,.022),(x+out,.047,.01),.017,4)
        foot.build(parent=root,origin=(x,-.003,.143))
    return root


MODELS = {name:(quadruped,820,None) for name in ("ranch_dog","barn_cat","ranch_cow")}
MODELS["barn_hen"]=(hen,640,None)
PIVOTS = {}
JOINTS = {
    **{n:["Body","Head","Tail","LegFL","LegFR","LegBL","LegBR"] for n in MODELS if n!="barn_hen"},
    "barn_hen":["Body","Head","WingL","WingR","LegL","LegR"],
}
