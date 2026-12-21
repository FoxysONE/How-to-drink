"""Character face pilot using the shipped rig, outfit names and pose clips."""
import bpy

from core import Part
from families import characters
from furniture import octagon, rings


def townsfolk(rng, wood, trim, kind):
    characters.townsfolk()
    arm = next(obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE")
    for name in ("Head", "Nose_Round", "Nose_Long", "Nose_Big"):
        bpy.data.objects.remove(bpy.data.objects[name],do_unlink=True)

    face = Part("Head")
    rings(face,[octagon(0,y,z,w,d,cut) for y,z,w,d,cut in [
        (.025,1.505,.139,.129,.026),(.018,1.552,.220,.211,.041),
        (.011,1.651,.332,.300,.060),(.006,1.761,.328,.290,.058),
        (-.009,1.823,.247,.245,.054),(-.012,1.867,.171,.194,.038)
    ]],["skin"]*5)
    for side in (-1,1):
        face.add("sphere","skin",(side*.156,.020,1.653),(.055,.078,.099),rot=(0,side*.19,0))
        face.add("sphere","eyes",(side*.071,.155,1.715),(.054,.027,.059),sub=2)
        face.add("sphere","white",(side*.068,.167,1.727),(.013,.012,.014))
        face.add("prism","hair",(side*.075,.151,1.765),(1,.024,1),rot=(0,side*-.13,0),
                 profile=[(-.038,-.007),(.034,-.012),(.040,.004),(.012,.017),(-.029,.014)])
    face.add("prism","lips",(0,.137,1.578),(1,.016,1),
             profile=[(-.042,.002),(.041,.004),(.026,-.013),(-.023,-.015)])
    characters._skin(face,arm,"head")
    for name,width,projection,height in [("Round",.083,.076,.073),("Long",.070,.093,.092),("Big",.114,.105,.093)]:
        nose=Part("Nose_"+name)
        nose.add("sphere","skin",(0,.165+projection*.30,1.644),(width,projection,height),sub=2)
        characters._skin(nose,arm,"head")
    return arm


MODELS={"townsfolk":(townsfolk,5000,None)}
PIVOTS={"townsfolk":"rig_root"}
