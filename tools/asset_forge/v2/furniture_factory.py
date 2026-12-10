"""Construction catalogue recipes. Styles encode structural differences before any finish."""
import math

from core import Part
from furniture import bolt, octagon, rings, slab, leg
from decor import rod

# id, family, silhouette, width, depth, height, finish accent
RECIPES = [
    ("bar_counter_short","counter","panel",1.58,.81,1.10,"wood_pale"),
    ("bar_counter_curve","counter","curve",2.03,1.04,1.10,"brick"),
    ("bar_counter_gate","counter","open",1.25,.78,1.09,"wood"),
    ("cash_counter","counter","display",1.28,.70,1.05,"sage"),
    ("trestle_table","table","trestle",1.68,.78,.76,"wood_pale"),
    ("drop_leaf_table","table","leaf",1.12,.92,.75,"wood"),
    ("poker_table_felt","table","pedestal",1.30,1.10,.77,"felt"),
    ("coffee_table","table","shelf",1.02,.58,.48,"wood_pale"),
    ("console_table","table","console",.98,.38,.85,"ochre"),
    ("writing_table","table","desk",1.20,.63,.79,"wood"),
    ("armchair","seat","arms",.69,.62,1.04,"brick"),
    ("ladder_chair","seat","ladder",.50,.53,1.08,"wood"),
    ("spindle_chair","seat","spindle",.51,.49,1.04,"wood_pale"),
    ("crossback_chair","seat","cross",.51,.51,1.09,"ochre"),
    ("rocking_chair","seat","rocker",.65,.90,1.10,"wood"),
    ("three_leg_stool","seat","swivel",.43,.44,.69,"brick"),
    ("milk_stool","seat","low",.38,.35,.37,"sage"),
    ("step_stool","seat","treads",.50,.51,.51,"wood_pale"),
    ("pew_bench","seat","pew",1.56,.54,.91,"wood_pale"),
    ("booth_bench","seat","booth",1.29,.62,1.14,"brick"),
    ("backless_bench","seat","bare",1.48,.46,.48,"wood"),
    ("corner_booth","seat","corner",1.38,.86,1.07,"brick"),
    ("hanging_shelf","storage","wall_shelf",.97,.27,.39,"wood_pale"),
    ("bottle_shelving","storage","rack",1.12,.40,1.59,"ochre"),
    ("step_shelf","storage","tiers",1.32,.56,1.34,"sage"),
    ("locker_cabinet","storage","locker",.87,.45,1.79,"wood_pale"),
    ("china_cabinet","storage","glass",1.08,.44,1.87,"sage"),
    ("apothecary_cabinet","storage","drawers",1.15,.42,1.26,"ochre"),
    ("service_hutch","storage","hutch",1.22,.55,2.0,"wood"),
    ("corner_bookcase","storage","diagonal",.76,.70,1.74,"wood_pale"),
    ("display_pedestal","storage","pedestal",.50,.50,1.27,"brick"),
    ("storage_chest","storage","chest",1.04,.59,.65,"wood"),
    ("wall_mirror_oval","wall","oval",.76,.105,1.02,"brass"),
    ("wall_mirror_arched","wall","arch",.85,.108,.83,"brass"),
    ("notice_board","wall","board",.85,.075,.68,"paper"),
    ("saloon_sign_shield","wall","shield",.94,.12,.76,"wood_pale"),
    ("wall_clock_sunburst","wall","sun",.47,.12,.47,"brass"),
    ("potted_succulent","ornament","succulent",.37,.35,.49,"ceramic"),
    ("floor_planter","ornament","planter",.54,.48,.74,"brick"),
    ("oval_rug","ornament","oval_rug",1.98,1.20,.016,"sage"),
    ("workshop_crate","ornament","crate",.50,.46,.49,"wood"),
    ("water_barrel_tap","ornament","cask",.53,.59,.77,"wood"),
    ("reading_lamp","ornament","lamp",.32,.31,.50,"brass"),
]


def box(p, mat, pos, size, bevel=.008):
    p.add("box",mat,pos,size,bevel=bevel)


def v2_table(p, mode,w,d,h,accent):
    if mode=="pedestal":
        p.add("lathe","wood",size=(1,d/w,1),profile=[(0,h-.106),(w*.48,h-.106),(w*.5,h-.066),
             (w*.5,h-.022),(w*.466,h),(0,h)],seg=10)
        p.add("lathe",accent,size=(1,d/w,1),profile=[(0,h+.001),(w*.429,h+.001),(w*.462,h-.009),(0,h-.01)],seg=10)
        p.add("lathe","wood_dark",profile=[(0,0),(.29,0),(.31,.048),(.24,.118),(.094,.161),
              (.092,h-.15),(.18,h-.091),(0,h-.091)],seg=8)
        return
    slab(p,w,d,.076,h-.076,"wood_light",cut=.071)
    if mode=="trestle":
        for x in (-w*.32,w*.32):
            rod(p,"wood_dark",(x,-d*.39,.042),(x,d*.39,.042),.121,4)
            rod(p,"wood",(x,-d*.26,.08),(x,d*.19,h-.064),.124,4)
            rod(p,"wood",(x,d*.26,.08),(x,-d*.19,h-.064),.124,4)
        box(p,accent,(0,0,h*.36),(w*.76,.089,.092))
    else:
        for x in (-w*.37,w*.37):
            for y in (-d*.35,d*.35):
                leg(p,x,y,h-.051,.083,.15,"wood_dark")
        if mode=="shelf":
            slab(p,w*.81,d*.68,.043,.145,accent,cut=.043)
        if mode in {"console","desk"}:
            box(p,"wood",(0,0,h-.135),(w*.86,d*.72,.137))
            box(p,accent,(0,d*.366,h-.139),(w*.51,.039,.08))
            bolt(p,0,d*.394,h-.14,.019)
        if mode=="leaf":
            for y in (-1,1):
                box(p,accent,(0,y*d*.49,h-.088),(w*.76,.023,.082))
                for x in (-w*.29,w*.29):
                    bolt(p,x,y*d*.51,h-.075)


def counter(p,mode,w,d,h,accent):
    slab(p,w,d,.117,h-.117,"wood_light",cut=.13 if mode=="curve" else .053)
    if mode=="open":
        for x in (-w*.383,w*.383):
            leg(p,x,0,h-.082,.21,.07,"wood_dark")
        box(p,accent,(0,-d*.31,h*.75),(w*.81,.095,.16))
        return
    slab(p,w*.96,d*.89,.119,0,"wood_dark",cut=.10)
    if mode=="curve":
        loft=[octagon(0,0,z,w*s,d*s,min(w,d)*.33) for z,s in [(0.081,.84),(.22,.925),(.83,.94),(h-.094,.93)]]
        rings(p,loft,["wood",accent,"wood"])
    else:
        box(p,"wood_dark",(0,0,h*.53),(w*.89,d*.77,h*.85))
        for x in (-w*.26,w*.26):
            box(p,accent,(x,d*.397,h*.53),(w*.36,.071,h*.57),bevel=.024)
            bolt(p,x,d*.449,h*.61,.017)
    if mode=="display":
        box(p,"glass_clear",(0,d*.18,h+.25),(w*.82,.032,.42),bevel=-1)
        for x in (-w*.39,w*.39):
            rod(p,"wood_dark",(x,d*.176,h-.01),(x,d*.176,h+.47),.049,4)


def seat(p,mode,w,d,h,accent):
    if mode=="treads":
        for i in range(2):
            s=(i+1)*h/2
            box(p,accent,(0,d*(.25-i*.49),s/2),(w*.88,d*.48,s))
        return
    seat_z=h-.075 if mode in {"swivel","low","bare"} else (.46 if mode not in {"booth","corner","pew"} else .488)
    slab(p,w,d*.78,.082,seat_z-.077,accent,y=d*.08,cut=.05)
    if mode in {"swivel","low"}:
        for i in range(3):
            a=i*math.tau/3 + math.pi/2
            leg(p,w*.266*math.cos(a),d*.263*math.sin(a),seat_z,.085,.29,"wood_dark")
        if mode=="swivel":
            p.add("lathe","brass",loc=(0,0,.235),profile=[(0,0),(.126,0),(.13,.027),(0,.03)],seg=8)
        return
    if mode in {"booth","corner","pew"}:
        slab(p,w*.97,d*.69,.144,0,"wood_dark",y=.023,cut=.06)
        box(p,"wood",(0,.013,.235),(w*.93,d*.61,.373))
    else:
        for x in (-w*.36,w*.36):
            for y in (-d*.28,d*.30):
                leg(p,x,y,seat_z-.04,.085,.08,"wood_dark")
    if mode=="bare":
        return
    for x in (-w*.39,w*.39):
        rod(p,"wood_dark",(x,-d*.275,seat_z-.025),(x,-d*.372,h-.063),.071)
    y=-d*.35
    if mode in {"booth","corner","pew"}:
        box(p,accent,(0,y,(h+seat_z)/2),(w*.97,.134,h-seat_z),bevel=.027)
        if mode in {"corner","pew"}:
            box(p,"wood",(-w*.466,d*.031,seat_z+.132),(.114,d*.78,.31),bevel=.026)
    elif mode=="cross":
        for side in (-1,1):
            rod(p,accent,(side*w*.34,y,seat_z+.058),(-side*w*.35,y,h-.09),.043,4)
    elif mode=="spindle":
        for n in range(-2,3):
            rod(p,accent,(n*w*.131,y+.022,seat_z-.03),(n*w*.143,y-.018,h-.063),.035)
    else:
        for z in (h-.093,h-.27) if mode in {"ladder","rocker"} else (h-.148,):
            box(p,accent,(0,y,z),(w*.84,.054,.096))
    box(p,"wood_dark",(0,y,h-.046),(w*.92,.082,.084),bevel=.018)
    if mode in {"arms","rocker"}:
        for x in (-w*.42,w*.42):
            rod(p,"wood",(x,d*.37,seat_z-.019),(x,d*.32,seat_z+.25),.049,4)
            box(p,accent,(x,.014,seat_z+.241),(.077,d*.70,.06),bevel=.012)
    if mode=="rocker":
        for x in (-w*.358,w*.358):
            p.add("prism","wood",(x,0,0),(1,.073,1),rot=(0,0,math.pi/2),profile=[
                (-d*.5,.087),(-d*.31,.034),(0,0),(d*.32,.033),(d*.50,.086),
                (d*.50,.126),(d*.29,.08),(0,.051),(-d*.30,.076),(-d*.50,.126)])


def storage(p,mode,w,d,h,accent):
    if mode=="wall_shelf":
        slab(p,w,d,.065,.247,accent,y=d*.49,cut=.039)
        for x in (-w*.34,w*.34):
            p.add("prism","wood_dark",(x,d*.082,.205),(1,.043,1),rot=(0,0,math.pi/2),
                  profile=[(-.009,-.15),(.028,-.149),(.171,.068),(.02,.068)])
        return
    if mode=="pedestal":
        for z in (.018,h-.096):
            slab(p,w,d,.077,z,accent,cut=.079)
        p.add("lathe","wood_dark",profile=[(0,0),(.169,0),(.162,.16),(.103,.34),(.112,h-.16),(.153,h-.08),(0,h-.08)],seg=8)
        return
    slab(p,w,d,.093,0,"wood_dark",cut=.054)
    slab(p,w,d,.087,h-.087,accent,cut=.052)
    if mode in {"drawers","chest","locker"}:
        box(p,"wood",(0,0,h*.494),(w*.89,d*.86,h*.85))
        n=4 if mode=="drawers" else 2 if mode=="locker" else 1
        for i in range(n):
            x=(i-(n-1)/2)*w*.421 if mode=="locker" else 0
            z=.49*h if mode!="drawers" else (.21+.185*i)*h
            box(p,accent,(x,d*.449,z),(w*(.368 if mode=="locker" else .78),.059,
                                       h*(.76 if mode=="locker" else .141 if mode=="drawers" else .55)))
            bolt(p,x,d*.50,z,.021)
        return
    for x in (-w*.439,w*.439):
        box(p,"wood",(x,0,h*.49),(.067,d*.87,h*.845))
    box(p,"wood_dark",(0,-d*.402,h*.51),(w*.854,.059,h*.836))
    for j in range(1,4):
        z=h*j*.226
        span=w*(.89-.115*j) if mode=="tiers" else w*.876
        slab(p,span,d*.86,.039,z,accent,cut=.022 if mode=="diagonal" else .012)
        if mode in {"rack","hutch","diagonal"}:
            for i in range(4):
                x=(i-1.5)*w*.165
                p.add("lathe",("glass","glass_amber","ceramic")[i%3],(x,d*.11,z+.036),profile=[
                    (0,0),(.04,0),(.044,.109),(.02,.154),(.017,.19),(0,.19)],seg=6)
    if mode=="glass":
        box(p,"glass_clear",(0,d*.407,h*.55),(w*.82,.028,h*.69),bevel=-1)
        box(p,accent,(0,d*.436,h*.55),(.051,.049,h*.71))


def wall(p,mode,w,d,h,accent):
    if mode in {"oval","sun"}:
        p.add("lathe",accent,(0,d*.41,0),rot=(-math.pi/2,0,0),size=(w,h,1),
              profile=[(0,-d*.38),(.455,-d*.38),(.5,0),(.476,d*.32),(0,d*.32)],seg=14)
        p.add("cyl","water" if mode=="oval" else "cream",(0,d*.78,0),
              (w*.78,h*.78,.023),rot=(math.pi/2,0,0),seg=12)
        if mode=="sun":
            for angle in (.4,1.45):
                box(p,"charcoal",(0,d*.96,0),(.017,.021,h*.34))
                # Both hands share one center but differ in direction.
                p.bm.verts.ensure_lookup_table()
                for vert in list(p.bm.verts)[-8:]:
                    x,z=vert.co.x,vert.co.z
                    vert.co.x=x*math.cos(angle)+z*math.sin(angle)
                    vert.co.z=-x*math.sin(angle)+z*math.cos(angle)
        return
    if mode in {"arch","shield"}:
        outline=[(-w*.49,-h*.46),(w*.49,-h*.46),(w*.49,h*.17),(w*.29,h*.39),
                 (0,h*.5),(-w*.29,h*.39),(-w*.49,h*.17)]
        p.add("prism",accent,(0,d*.28,0),(1,d*.56,1),profile=outline)
        p.add("prism","water" if mode=="arch" else "wood_dark",(0,d*.622,0),(1,d*.14,1),
              profile=[(x*.81,z*.81) for x,z in outline])
    else:
        box(p,"wood_dark",(0,d*.32,0),(w,d*.64,h),bevel=.019)
        box(p,accent,(0,d*.654,0),(w*.81,d*.16,h*.77))


def ornament(p,mode,w,d,h,accent):
    if mode=="oval_rug":
        p.add("lathe",accent,size=(w,d,1),profile=[(0,0),(.50,0),(.5,h*.43),(.49,h*.66),(0,h*.66)],seg=14)
        p.add("lathe","ochre",size=(w,d,1),profile=[(.428,h*.60),(.459,h*.60),(.46,h*.79),(.429,h*.79)],seg=14,cap=False)
    elif mode in {"succulent","planter"}:
        p.add("lathe",accent,size=(w,d,1),profile=[(0,0),(.28,0),(.32,.08),(.44,h*.52),(.46,h*.56),(.38,h*.61),(0,h*.57)],seg=8)
        for i in range(5 if mode=="succulent" else 8):
            a=i*math.tau/5
            p.add("sphere","sage" if i%2 else "cactus",(w*.19*math.cos(a),d*.18*math.sin(a),h*.697),
                  (w*.25,d*.26,h*(.42+.04*(i%3))),rot=(0,.46,a))
    elif mode=="crate":
        slab(p,w,d,.073,0,accent,cut=.04)
        for x in (-w*.42,w*.42):
            for y in (-d*.42,d*.42):
                box(p,"wood_dark",(x,y,h*.51),(.061,.061,h*.98))
        for z in (h*.25,h*.52,h*.80):
            for y in (-d*.445,d*.445):
                box(p,"wood_light",(0,y,z),(w*.91,.039,h*.185),bevel=-1)
            for x in (-w*.444,w*.444):
                box(p,"wood",(x,0,z),(.041,d*.87,h*.185),bevel=-1)
    elif mode=="cask":
        p.add("lathe","wood",size=(1,d/w,1),profile=[(0,0),(w*.37,0),(w*.425,.055),
             (w*.5,h*.48),(w*.438,h-.045),(w*.33,h),(0,h)],seg=10)
        rod(p,"brass",(0,d*.41,h*.32),(0,d*.61,h*.32),.036)
        rod(p,"brass",(0,d*.61,h*.32),(0,d*.61,h*.215),.035)
    else:
        p.add("lathe","brass",profile=[(0,0),(.093,0),(.10,.033),(.044,.089),(.029,.143),
              (.03,h*.65),(.059,h*.66),(0,h*.66)],seg=8)
        p.add("lathe","cream",profile=[(.141,h*.6),(.142,h*.647),(.067,h),(.057,h),
              (.137,h*.647),(.137,h*.6)],seg=10,cap=False)
        p.add("sphere","lamp_glow",(0,0,h*.69),(.062,.062,.088))
    return p


def model(recipe):
    name,family,mode,w,d,h,accent=recipe
    p=Part(name)
    {"counter":counter,"table":v2_table,"seat":seat,"storage":storage,"wall":wall,
     "ornament":ornament}[family](p,mode,w,d,h,accent)
    obj=p.build()
    wall_mounted=family=="wall" or mode=="wall_shelf"
    solid=not wall_mounted and mode!="oval_rug"
    metadata=dict(pivot="wall_back" if wall_mounted else "floor_center",
                  placement="wall" if wall_mounted else "floor",wall_compatible=wall_mounted,
                  solid=solid,footprint_m=[w,d],category="furniture",design_family=family,
                  interaction_points=[] if family not in {"counter","table"} else [
                      {"name":"surface_center", "position_m":[0,h,0]}],
                  collision={"type":"box","center_m":[0,h/2,0],"size_m":[w,h,d]} if solid else None)
    return obj,metadata
