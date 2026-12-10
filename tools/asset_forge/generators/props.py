"""Small first-person props. Dimensions remain in metres."""
import math
from core import Part
from furniture import octagon, rings, slab


def vessel(rng, wood, trim, kind):
    p=Part(kind)
    profiles={
        "service_pint": ([(0,0),(.033,0),(.035,.011),(.045,.15),(.041,.15),(.031,.013),(0,.013)],"glass_clear"),
        "service_mug": ([(0,0),(.050,0),(.053,.028),(.052,.105),(.046,.106),(.044,.014),(0,.014)],"ceramic"),
        "service_pitcher": ([(0,0),(.078,0),(.105,.078),(.091,.173),(.063,.222),
                              (.065,.244),(.057,.244),(.053,.215),(.077,.16),(.087,.077),(.066,.018),(0,.018)],"ceramic"),
        "service_plate": ([(0,0),(.081,0),(.101,.008),(.132,.029),(.133,.038),
                            (.123,.039),(.091,.02),(0,.020)],"cream"),
        "service_tray": ([(0,0),(.168,0),(.229,.011),(.239,.033),(.226,.038),
                           (.216,.024),(.162,.013),(0,.013)],wood),
    }
    profile, material=profiles[kind]
    def lip(v):
        if kind=="service_pitcher" and v.y>.033 and v.z>.173:
            factor=(v.z-.173)/.071 * (v.y-.033)/.032
            v.y+=.028*factor
            v.z+=.013*factor
        return v
    p.add("lathe",material,profile=profile,seg=10,deform=lip)
    if kind in ("service_mug","service_pitcher"):
        h=.105 if kind=="service_mug" else .195
        r=.051 if kind=="service_mug" else .096
        path=[(r*.88,.87*h),(r*1.35,.86*h),(r*1.57,.69*h),
              (r*1.54,.48*h),(r*1.24,.31*h),(r*.85,.35*h)]
        p.add("prism",material,(0,0,0),(1,.028 if kind=="service_mug" else .044,1),
              rot=(0,0,math.pi/2),profile=path+[(x-.007,z+.007) for x,z in reversed(path)])
    return p.build()


def book(rng,wood,trim,kind):
    p=Part(kind)
    width,depth=(.155,.218) if kind=="ledger_book" else (.11,.154)
    p.add("box","paper",(0,.004,.024),(width-.012,depth-.012,.034),bevel=.004)
    for z in (.004,.043):
        p.add("box","leather",(0,0,z),(width,depth,.008),bevel=.003)
    p.add("box","leather",(-width/2+.004,0,.025),(.011,depth,.047),bevel=.004)
    coord=[(-.3,-.25),(-.28,.25),(.25,.25),(.25,-.25)]
    for x,y in (coord if kind == "ledger_book" else coord[::2]):
        p.add("box","brass",(width*x,depth*y,.047),(.017,.018,.002),rot=(0,0,.15*x),bevel=-1)
    if kind=="ledger_book":
        p.add("box","paper",(.005,.021,.047),(.052,.043,.003),bevel=-1)
    return p.build()


def key(rng,wood,trim,kind):
    p=Part(kind)
    p.add("lathe","brass",(0,-.044,0),profile=[(.024,0),(.031,.002),(.032,.009),
            (.025,.013),(.017,.011),(.016,.004),(.024,0)],seg=8,cap=False)
    p.add("prism","brass",(0,.035,.0065),(1,.013,1),rot=(math.pi/2,0,0),
          profile=[(-.009,-.058),(.009,-.058),(.009,.014),(.018,.014),(.018,.027),(.028,.027),(.028,.055),(-.009,.055)])
    return p.build()


def coin(rng,wood,trim,kind):
    p=Part(kind)
    p.add("lathe","brass",profile=[(0,0),(.017,0),(.019,.0016),(.019,.0047),(.017,.006),(0,.006)],seg=12)
    p.add("lathe","ochre",profile=[(.013,.0057),(.015,.0057),(.0155,.0067),
                                 (.013,.0067),(.013,.0057)],seg=12,cap=False)
    p.add("prism","gold",(0,0,.0068),(1,.0015,1),rot=(math.pi/2,0,0),
          profile=[(-.007,-.002),(-.002,-.002),(0,-.008),(.002,-.002),(.007,-.002),
                   (.004,.002),(.005,.006),(0,.003),(-.005,.006),(-.004,.002)])
    return p.build()


def purse(rng,wood,trim,kind):
    p=Part(kind)
    p.add("lathe","leather",size=(1,.76,1),profile=[(0,0),(.036,0),(.066,.016),(.073,.048),
          (.062,.079),(.025,.107),(.043,.124),(.029,.132),(0,.113)],seg=8)
    p.add("lathe","dry",size=(1,.77,1),profile=[(.024,.10),(.033,.102),(.035,.11),
         (.026,.114),(.023,.107),(.024,.10)],seg=8,cap=False)
    p.add("box","leather",(.03,.022,.092),(.044,.009,.011),rot=(0,.37,.31),bevel=-1)
    return p.build()


def parcel(rng,wood,trim,kind):
    p=Part(kind)
    slab(p,.40,.278,.17,0,"paper",cut=.024)
    for x in (-.11,.106):
        p.add("box","dry",(x,0,.086),(.012,.281,.173),bevel=-1)
    p.add("box","dry",(0,0,.087),(.408,.013,.175),bevel=-1)
    p.add("box","brick",(.118,.058,.176),(.065,.038,.004),rot=(0,0,.17),bevel=-1)
    return p.build()


def tool(rng,wood,trim,kind):
    p=Part(kind)
    p.add("lathe",wood,(0,0,.021),rot=(-math.pi/2,0,0),profile=[(0,-.16),(.019,-.16),
           (.021,-.131),(.014,.079),(.019,.124),(0,.125)],seg=8)
    p.add("prism","iron",(0,.099,.026),(1,.052,1),rot=(math.pi/2,0,0),
          profile=[(-.096,-.021),(.106,-.025),(.111,.025),(.092,.044),(-.013,.044),
                   (-.063,.017),(-.095,.012)])
    return p.build()


def token(rng,wood,trim,kind):
    p=Part(kind)
    p.add("lathe","iron",profile=[(0,0),(.029,0),(.032,.004),(.030,.008),(0,.008)],seg=10)
    p.add("prism","brass",(0,0,.0085),(1,.002,1),rot=(math.pi/2,0,0),
          profile=[(-.018,0),(-.010,-.014),(0,-.008),(.010,-.014),(.018,0),(0,.017)])
    return p.build()


MODELS={}
for name, maker, budget in [
    ("service_pint",vessel,145),("service_mug",vessel,210),("service_pitcher",vessel,335),
    ("service_plate",vessel,180),("service_tray",vessel,150),("ledger_book",book,240),
    ("pocket_book",book,220),("brass_key",key,165),("trade_coin",coin,250),("coin_purse",purse,220),
    ("wrapped_parcel",parcel,160),("workshop_hammer",tool,130),("collectible_token",token,125),
]:
    MODELS[name]=(maker,budget,None)
PIVOTS={"workshop_hammer":"center_grip"}
