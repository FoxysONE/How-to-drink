"""Cast-iron pot-belly stoves (owner playtest 1: "redo the stove model").

stove (saloon furniture, sheriff, offices, store, station...) and barber_stove (barber shop, gunsmith):
four splayed cabriole legs, an ash-pit base with its little door, the round belly with nickel bands, a
hinged fire door with a glowing mica window, the cooking top with a domed collar and a flue pipe with
a damper and joint rings up to a ceiling plate. Front = +Y, origin on the floor at the centre.

The flue is its own object, "Pipe", whose origin is its foot: Interiors.put stretches it (scale y)
so it always meets the ceiling of the room it stands in.
"""
import math
from core import Part, asset, empty

PIPE_FOOT = 1.12   # top of the collar, where the flue starts
PIPE_Y = -0.03     # the flue leaves slightly behind the centre, like the real ones


def _belly(p, scuttle):
    for a in range(4):  # cabriole legs, splayed, with paw feet
        aa = a * math.tau / 4 + math.pi / 4
        cx, cy = math.cos(aa), math.sin(aa)
        p.loft("charcoal", [((cx * 0.19, cy * 0.19, 0.2), 0.035, 0.035), ((cx * 0.25, cy * 0.25, 0.1), 0.026, 0.026),
                            ((cx * 0.29, cy * 0.29, 0.03), 0.03, 0.03), ((cx * 0.3, cy * 0.3, 0.0), 0.034, 0.034)],
               seg=5, side=(-cy, cx, 0))
    # ash pit: a short drum on a flared plinth, with its door
    p.add("lathe", "charcoal", profile=[(0.0, 0.17), (0.25, 0.17), (0.27, 0.2), (0.24, 0.23), (0.24, 0.33), (0.0, 0.33)], seg=12)
    p.add("box", "iron", (0, 0.235, 0.27), (0.16, 0.03, 0.08))
    p.add("cyl", "brass", (0.05, 0.255, 0.27), (0.025, 0.025, 0.02), rot=(math.pi / 2, 0, 0), seg=6)
    # the belly: round firebox, widest in the middle, nickel bands top and bottom
    p.add("lathe", "charcoal", profile=[(0.0, 0.33), (0.21, 0.33), (0.28, 0.42), (0.315, 0.55), (0.31, 0.68),
                                        (0.27, 0.8), (0.2, 0.88), (0.0, 0.88)], seg=14)
    for z, r in ((0.35, 0.235), (0.86, 0.225)):
        p.add("cyl", "metal", (0, 0, z), (r * 2, r * 2, 0.035), seg=14)
    p.add("cyl", "metal", (0, 0, 0.6), (0.645, 0.645, 0.025), seg=14)  # band round the waist
    # fire door: hinged plate with a glowing mica window behind a little grate, latch and knob
    fy = 0.3
    p.add("box", "iron", (0, fy, 0.61), (0.24, 0.05, 0.22), rot=(0.1, 0, 0))
    p.add("box", "lamp_glow", (0, fy + 0.027, 0.615), (0.15, 0.012, 0.1), rot=(0.1, 0, 0), bevel=-1)
    for x in (-0.045, 0.0, 0.045):
        p.add("box", "charcoal", (x, fy + 0.036, 0.615), (0.014, 0.012, 0.12), rot=(0.1, 0, 0), bevel=-1)
    for z in (0.54, 0.68):  # hinges on the left
        p.add("cyl", "metal", (-0.125, fy - 0.005, z), (0.025, 0.025, 0.04), seg=6)
    p.add("box", "metal", (0.11, fy + 0.03, 0.6), (0.06, 0.02, 0.02), bevel=-1)
    p.add("sphere", "brass", (0.145, fy + 0.035, 0.6), (0.04, 0.04, 0.04), sub=1)
    # cooking top and the domed collar the flue leaves from
    p.add("lathe", "charcoal", profile=[(0.0, 0.88), (0.24, 0.88), (0.25, 0.92), (0.0, 0.92)], seg=14)
    p.add("lathe", "metal", profile=[(0.0, 0.92), (0.2, 0.92), (0.17, 0.98), (0.11, 1.03), (0.0, 1.04)], seg=12)
    p.add("lathe", "charcoal", profile=[(0.0, 1.0), (0.095, 1.0), (0.095, PIPE_FOOT), (0.0, PIPE_FOOT)], seg=10)
    for a in range(4):  # little ornament crown on the collar
        aa = a * math.tau / 4
        p.add("cone", "metal", (math.cos(aa) * 0.15, math.sin(aa) * 0.15, 0.98), (0.04, 0.04, 0.07), seg=4)
    if scuttle:  # coal scuttle and a poker beside it
        p.add("lathe", "iron", (0.42, 0.12, 0.0), profile=[(0.0, 0.0), (0.1, 0.0), (0.12, 0.16), (0.1, 0.2), (0.0, 0.2)], seg=8)
        p.add("lathe", "charcoal", (0.42, 0.12, 0.0), profile=[(0.0, 0.17), (0.095, 0.17), (0.0, 0.19)], seg=8)
        p.add("cyl", "iron", (0.5, 0.0, 0.34), (0.02, 0.02, 0.7), rot=(0, -0.3, 0), seg=4)  # leaning on the stove


def _pipe(name, top):
    """Flue from the collar to `top`: joint rings every 0.6 m, a damper with its handle, a ceiling plate."""
    p = Part("Pipe")
    h = top - PIPE_FOOT
    p.add("cyl", "charcoal", (0, PIPE_Y, PIPE_FOOT + h / 2), (0.17, 0.17, h), seg=10)
    z = PIPE_FOOT + 0.45
    while z < top - 0.3:
        p.add("cyl", "iron", (0, PIPE_Y, z), (0.185, 0.185, 0.03), seg=10)
        z += 0.6
    p.add("cyl", "iron", (0, PIPE_Y, PIPE_FOOT + 0.3), (0.18, 0.18, 0.02), seg=10)  # damper
    p.add("box", "metal", (0.12, PIPE_Y, PIPE_FOOT + 0.3), (0.08, 0.018, 0.018), bevel=-1)
    p.add("sphere", "brass", (0.165, PIPE_Y, PIPE_FOOT + 0.3), (0.03, 0.03, 0.03), sub=1)
    p.add("cyl", "iron", (0, PIPE_Y, top - 0.01), (0.34, 0.34, 0.02), seg=10)  # ceiling plate
    return p


def _stove(name, top, scuttle):
    root = empty(name)
    b = Part(name + "_body")
    _belly(b, scuttle)
    b.build(parent=root)
    _pipe(name, top).build(parent=root, origin=(0, PIPE_Y, PIPE_FOOT))


@asset(family="decor", budget=1800)
def stove():
    """Pot-belly stove 0.62 m wide; the flue ends at 3.2 m (stretched to the ceiling by Interiors.put)."""
    _stove("stove", 3.2, False)


@asset(family="decor", budget=1900)
def barber_stove():
    """Pot-belly stove with a coal scuttle and a poker; the flue ends at 2.7 m (stretched to the ceiling)."""
    _stove("barber_stove", 2.7, True)
