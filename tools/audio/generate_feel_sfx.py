"""Game-feel sounds (lot 26): contact taps by material, tool select sounds, prop reactions.
Pure standard library, synthesized here (license-free). Separate from generate_sfx.py so rerunning it never touches
the other (some owner-imported) sounds. Run: python tools/audio/generate_feel_sfx.py assets/audio

  tap_wood_1..3, tap_metal_1..2, tap_glass_1..2, tap_dirt_1..2  contact of a thrown / set-down item by surface
  splinter                                                       a wooden item finally breaking
  select_hand, select_tray, select_broom, select_lasso          hotbar: one recognisable sound per tool
  wood_clatter, scrape, barrel_rumble                            chairs knocked over, crates and barrels pushed
  piano_note (C4, pitched in Godot), lantern_click               the saloon piano, lamps switched on / off
  slap_1..3, body_fall, ko_tweet                                 the owner's slap, a knocked-out fall, the stars
  match_strike, smoke_inhale, smoke_exhale, smoke_cough          a cigar or a cigarette (Smoking)
  hiccup                                                         the drunk owner (DrunkView)
  cpr_breath, wake_gasp                                          dead drunk: mouth-to-mouth, coming round (Blackout)
  thunder, hellfire, devil_sting, pact_seal                      Mr. Brimstone's night (Brimstone)
Extra arguments after the folder write only those sounds: python tools/audio/generate_feel_sfx.py assets/audio slap_1
"""
import math, os, random, struct, sys, wave

SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
ONLY = set(sys.argv[2:])
rnd = random.Random(2626)
TAU = 2 * math.pi


def write(name, samples):
    if ONLY and name not in ONLY:
        return
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * 0.9 / peak)) * 32767)) for s in samples))
    print("WROTE", name, round(len(samples) / SR, 2), "s")


def lowpass(xs, k):
    y, out = 0.0, []
    for x in xs:
        y += k * (x - y)
        out.append(y)
    return out


def noise(n, k=1.0):
    xs = [rnd.uniform(-1, 1) for _ in range(n)]
    return lowpass(xs, k) if k < 1.0 else xs


def modes(dur, partials, attack=0.002):
    """Sum of decaying sine modes: [(freq, amp, decay_s)]."""
    n = int(SR * dur)
    out = [0.0] * n
    for f, a, d in partials:
        ph = rnd.uniform(0, TAU)
        for i in range(n):
            t = i / SR
            out[i] += a * math.sin(TAU * f * t + ph) * math.exp(-t / d) * min(1.0, t / attack)
    return out


def mix(*tracks, at=None):
    n = max(len(t) + (at[k] if at else 0) for k, t in enumerate(tracks))
    out = [0.0] * n
    for k, t in enumerate(tracks):
        o = at[k] if at else 0
        for i, s in enumerate(t):
            out[o + i] += s
    return out


def click(n=200, k=0.6, amp=1.0):
    xs = noise(n, k)
    return [amp * x * math.exp(-i / (n / 5)) for i, x in enumerate(xs)]


def tap_wood(seed):
    rnd.seed(100 + seed)
    f = rnd.uniform(190, 260)
    body = modes(0.22, [(f, 1.0, 0.035), (f * 2.3, 0.6, 0.02), (f * 4.1, 0.25, 0.01)])
    return mix(body, click(260, 0.5, 0.8))


def tap_metal(seed):
    rnd.seed(200 + seed)
    f = rnd.uniform(480, 620)
    ring = modes(0.7, [(f, 0.8, 0.18), (f * 2.76, 0.6, 0.12), (f * 5.4, 0.35, 0.07), (f * 8.9, 0.2, 0.04)])
    return mix(ring, click(180, 0.8, 0.7))


def tap_glass(seed):
    rnd.seed(300 + seed)
    f = rnd.uniform(2100, 2600)
    ring = modes(0.45, [(f, 0.7, 0.09), (f * 1.58, 0.5, 0.06), (f * 2.35, 0.3, 0.04)])
    return mix(ring, click(90, 0.9, 0.5))


def tap_dirt(seed):
    rnd.seed(400 + seed)
    n = int(SR * 0.25)
    thump = [math.sin(TAU * 70 * i / SR) * math.exp(-i / (SR * 0.04)) for i in range(n)]
    grit = [x * math.exp(-i / (SR * 0.05)) * 0.5 for i, x in enumerate(noise(n, 0.25))]
    return mix(thump, grit)


def splinter():
    rnd.seed(500)
    crack = [x * math.exp(-i / (SR * 0.03)) for i, x in enumerate(noise(int(SR * 0.2), 0.9))]
    out = mix(crack, tap_wood(7))
    for k in range(6):  # bits of wood skittering
        rnd.seed(510 + k)
        out = mix(out, [s * 0.4 for s in tap_wood(20 + k)], at=[0, int(SR * (0.08 + k * 0.06 + rnd.uniform(0, 0.03)))])
    return out


def select_hand():
    """Empty hand: a soft leather glove pat (two muffled slaps)."""
    rnd.seed(600)
    def pat(n):
        return [x * math.exp(-i / (SR * 0.012)) for i, x in enumerate(noise(n, 0.3))]
    return mix(pat(int(SR * 0.08)), [s * 0.6 for s in pat(int(SR * 0.08))], at=[0, int(SR * 0.07)])


def select_tray():
    """The tray: a tin wobble and two glasses touching."""
    rnd.seed(610)
    tin = modes(0.5, [(310, 0.7, 0.1), (310 * 2.9, 0.4, 0.06), (1210, 0.25, 0.05)])
    wob = [s * (0.6 + 0.4 * math.sin(TAU * 11 * i / SR)) for i, s in enumerate(tin)]
    return mix(wob, [s * 0.5 for s in tap_glass(1)], [s * 0.35 for s in tap_glass(2)], at=[0, int(SR * 0.05), int(SR * 0.12)])


def select_broom():
    """The broom: a quick straw rustle and the handle knocking the hand."""
    rnd.seed(620)
    n = int(SR * 0.28)
    rust = noise(n, 0.7)
    out = []
    for i, x in enumerate(rust):
        t = i / SR
        crackle = 1.0 if rnd.random() < 0.08 else 0.35
        out.append(x * crackle * math.sin(math.pi * min(1.0, t / 0.28)) * 0.7)
    return mix(out, [s * 0.5 for s in tap_wood(3)], at=[0, int(SR * 0.16)])


def select_lasso():
    """The lasso: a rope creak (stretched fibres) and a light slap of the coil."""
    rnd.seed(630)
    n = int(SR * 0.32)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = 90 + 40 * math.sin(TAU * 3 * t)
        ph += TAU * f / SR
        saw = (ph / math.pi) % 2 - 1
        out.append(saw * 0.25 * math.sin(math.pi * min(1.0, t / 0.2)) if t < 0.2 else 0.0)
    out = lowpass(out, 0.3)
    slap = [x * math.exp(-i / (SR * 0.01)) for i, x in enumerate(noise(int(SR * 0.06), 0.5))]
    return mix(out, slap, at=[0, int(SR * 0.2)])


def wood_clatter():
    """A chair going over: a heavy knock, then the legs rattling to a stop."""
    out = [s * 1.0 for s in tap_wood(11)]
    t = 0.12
    for k in range(7):
        rnd.seed(700 + k)
        out = mix(out, [s * (0.75 ** (k + 1)) for s in tap_wood(30 + k)], at=[0, int(SR * t)])
        t += 0.11 * (0.8 ** k)
    return out


def scrape():
    """Wood dragged on planks: grainy filtered noise with a juddering stick-slip."""
    rnd.seed(800)
    n = int(SR * 0.5)
    xs = noise(n, 0.18)
    out = []
    for i, x in enumerate(xs):
        t = i / SR
        judder = 0.55 + 0.45 * math.sin(TAU * 23 * t) ** 2
        out.append(x * judder * math.sin(math.pi * t / 0.5))
    return out


def barrel_rumble():
    """A barrel rocking and rolling: low hollow knocks over a rumble."""
    rnd.seed(900)
    n = int(SR * 0.7)
    rum = [x * math.sin(math.pi * i / n) for i, x in enumerate(noise(n, 0.05))]
    knocks = modes(0.7, [(118, 0.6, 0.12), (240, 0.3, 0.06)])
    return mix([s * 2.5 for s in rum], knocks, [s * 0.6 for s in tap_wood(5)], at=[0, 0, int(SR * 0.35)])


def piano_note():
    """One honky-tonk piano note, C4: two slightly detuned strings, a bright attack, a long fade."""
    rnd.seed(1000)
    f = 261.63
    n = int(SR * 1.3)
    out = []
    for i in range(n):
        t = i / SR
        s = 0.0
        for det in (0.996, 1.004):
            for h, a in ((1, 1.0), (2, 0.5), (3, 0.3), (4, 0.15), (5, 0.08)):
                s += a * math.sin(TAU * f * det * h * t) * math.exp(-t * (1.2 + h * 0.9))
        out.append(s * min(1.0, t / 0.003))
    return mix(out, click(120, 0.9, 0.3))


def lantern_click():
    """A lamp key turned: a small metal click, then the soft whoomp of the wick."""
    rnd.seed(1100)
    tick = modes(0.12, [(2900, 0.5, 0.015), (4700, 0.3, 0.01)])
    n = int(SR * 0.3)
    whoomp = [x * math.sin(math.pi * i / n) * 0.6 for i, x in enumerate(noise(n, 0.06))]
    return mix(tick, [s * 3.0 for s in whoomp], at=[0, int(SR * 0.05)])


def slap(seed):
    """An open hand on a cheek: a sharp bright crack of skin (highpassed noise, a few ms) over a short fleshy thump."""
    rnd.seed(1300 + seed)
    n = int(SR * 0.09)
    raw = noise(n)
    low = lowpass(raw, 0.25)
    crack = [(x - l) * math.exp(-i / (SR * (0.006 + seed * 0.0015))) for i, (x, l) in enumerate(zip(raw, low))]
    thump = modes(0.12, [(140 + seed * 18, 0.7, 0.03), (310 + seed * 25, 0.35, 0.018)], attack=0.001)
    tail = [x * 0.25 * math.exp(-i / (SR * 0.03)) for i, x in enumerate(noise(int(SR * 0.1), 0.35))]
    return mix([c * 2.2 for c in crack], thump, tail, at=[0, 0, int(SR * 0.004)])


def body_fall():
    """A body hitting the planks flat: a deep boom, the boards' knock and a rattle of the floor settling."""
    rnd.seed(1400)
    boom = modes(0.5, [(62, 1.0, 0.14), (95, 0.6, 0.09), (180, 0.3, 0.05)], attack=0.004)
    knock = [s * 0.6 for s in tap_wood(7)]
    rattle = [x * 0.18 * math.exp(-i / (SR * 0.12)) for i, x in enumerate(noise(int(SR * 0.4), 0.2))]
    return mix(boom, knock, rattle, at=[0, 0, int(SR * 0.03)])


def ko_tweet():
    """Cartoon dizziness: three quick rising whistles, like little birds round the head."""
    rnd.seed(1500)
    out = []
    for k in range(3):
        n = int(SR * 0.16)
        f0 = 1900 + k * 220
        ph = 0.0
        chirp = []
        for i in range(n):
            t = i / n
            f = f0 + 900 * t + 120 * math.sin(TAU * 28 * t)
            ph += TAU * f / SR
            chirp.append(math.sin(ph) * math.sin(math.pi * t) * 0.5)
        out = mix(out, chirp, at=[0, int(SR * 0.13 * k)])
    return out


def match_strike():
    """A match struck on a boot: a rough scratch, the flare's whoosh, a soft crackle."""
    rnd.seed(1600)
    n = int(SR * 0.12)
    scratch = [x * (0.6 + 0.4 * math.sin(i / n * 40)) * math.exp(-i / (SR * 0.05)) for i, x in enumerate(noise(n, 0.7))]
    m = int(SR * 0.5)
    flare = [x * min(1.0, i / (SR * 0.02)) * math.exp(-i / (SR * 0.18)) * 0.8 for i, x in enumerate(noise(m, 0.12))]
    crackle = [0.0] * int(SR * 0.6)
    for _ in range(14):
        at = rnd.randrange(int(SR * 0.08), len(crackle) - 200)
        for i, c in enumerate(click(120, 0.8, rnd.uniform(0.15, 0.4))):
            crackle[at + i] += c
    return mix(scratch, flare, crackle, at=[0, int(SR * 0.08), int(SR * 0.1)])


def smoke_inhale():
    """Drawing on a cigar: a soft rising breath and the tobacco crackling."""
    rnd.seed(1700)
    n = int(SR * 0.55)
    breath = [x * math.sin(math.pi * i / n) ** 1.5 * (0.5 + 0.5 * i / n) for i, x in enumerate(noise(n, 0.08))]
    crackle = [0.0] * n
    for _ in range(18):
        at = rnd.randrange(0, n - 150)
        for i, c in enumerate(click(90, 0.9, rnd.uniform(0.05, 0.2))):
            crackle[at + i] += c
    return mix([b * 2.5 for b in breath], crackle)


def smoke_exhale():
    """Blowing the smoke out: a long airy falling breath."""
    rnd.seed(1800)
    n = int(SR * 0.9)
    return [x * min(1.0, i / (SR * 0.05)) * math.exp(-i / (SR * 0.35)) * 2.5 for i, x in enumerate(noise(n, 0.05))]


def smoke_cough():
    """A greenhorn's cough: three hacking bursts, voiced and rough."""
    rnd.seed(1900)
    out = []
    for k, (f, d) in enumerate(((170, 0.16), (150, 0.13), (140, 0.18))):
        n = int(SR * d)
        burst = []
        ph = 0.0
        nz = noise(n, 0.4)
        for i in range(n):
            t = i / n
            ph += TAU * f * (1.0 - 0.2 * t) / SR
            voice = (math.sin(ph) + 0.5 * math.sin(2 * ph) + 0.3 * math.sin(3 * ph)) * 0.35
            env = min(1.0, i / (SR * 0.006)) * math.exp(-t * 3.0)
            burst.append((voice + nz[i] * 1.4) * env)
        out = mix(out, burst, at=[0, int(SR * (0.0, 0.2, 0.38)[k])])
    return out


def hiccup():
    """A drunk hiccup: a sharp throat click and a short squeaky voiced 'hic' sliding up."""
    rnd.seed(2000)
    n = int(SR * 0.16)
    ph = 0.0
    out = []
    for i in range(n):
        t = i / n
        ph += TAU * (330 + 260 * t) / SR
        env = min(1.0, i / (SR * 0.004)) * math.exp(-t * 5.0)
        out.append((math.sin(ph) + 0.35 * math.sin(2 * ph)) * env * 0.6)
    return mix(click(160, 0.8, 0.9), out, at=[0, int(SR * 0.006)])


def cpr_breath():
    """Mouth-to-mouth: two long blown breaths, a soft puff of cheeks at each start."""
    rnd.seed(2100)
    out = []
    for k in range(2):
        n = int(SR * 0.55)
        b = [x * math.sin(math.pi * i / n) ** 0.8 * 2.2 for i, x in enumerate(noise(n, 0.06))]
        out = mix(out, click(200, 0.5, 0.4), b, at=[0, int(SR * 0.75 * k), int(SR * (0.75 * k + 0.01))])
    return out


def wake_gasp():
    """Coming round: a sharp rising gasp of air, voiced at the end."""
    rnd.seed(2200)
    n = int(SR * 0.42)
    ph = 0.0
    out = []
    nz = noise(n, 0.1)
    for i in range(n):
        t = i / n
        ph += TAU * (180 + 220 * t) / SR
        env = min(1.0, i / (SR * 0.03)) * (1.0 - t) ** 0.6
        voice = math.sin(ph) * 0.25 * t * t
        out.append((nz[i] * 2.4 + voice) * env)
    return out


def _over(out, xs, at):
    """Adds xs into out from sample `at`, growing out as needed."""
    if len(out) < at + len(xs):
        out += [0.0] * (at + len(xs) - len(out))
    for i, x in enumerate(xs):
        out[at + i] += x
    return out


def thunder():
    """A storm right overhead: a bright crack, then a long rolling rumble that swells and dies away."""
    rnd.seed(2300)
    n = int(SR * 3.2)
    crack = [x * math.exp(-i / (SR * 0.05)) * 1.4 for i, x in enumerate(noise(int(SR * 0.3), 0.5))]
    rumble = noise(n, 0.012)
    out = []
    for i, x in enumerate(rumble):
        t = i / SR
        swell = 1.0 + 0.6 * math.sin(TAU * 1.3 * t) * math.sin(TAU * 0.35 * t)
        out.append(x * 6.0 * min(1.0, t / 0.12) * math.exp(-t / 1.1) * swell)
    return _over(out, crack, 0)


def hellfire():
    """A drink catching fire: a deep whoomp of flame rising, then the crackle of it burning."""
    rnd.seed(2400)
    n = int(SR * 1.3)
    out = []
    body = noise(n, 0.08)
    for i, x in enumerate(body):
        t = i / SR
        env = min(1.0, t / 0.08) * math.exp(-max(0.0, t - 0.08) / 0.45)
        out.append(x * 2.6 * env + math.sin(TAU * (60 + 40 * t) * t) * 0.5 * env)
    for k in range(18):
        at = int(SR * (0.15 + rnd.random() * 1.05))
        pop = [rnd.uniform(-1, 1) * math.exp(-j / 30.0) * 0.5 for j in range(220)]
        out = _over(out, pop, at)
    return out


def devil_sting():
    """The stranger walks in: a low dissonant organ chord (a tritone over a drone) swelling and fading."""
    rnd.seed(2500)
    n = int(SR * 3.0)
    out = []
    freqs = [(55.0, 1.0), (77.78, 0.7), (110.0, 0.5), (155.56, 0.35), (116.54, 0.3)]
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.6) * math.exp(-max(0.0, t - 1.2) / 0.7)
        trem = 1.0 + 0.25 * math.sin(TAU * 5.5 * t)
        v = 0.0
        for f, a in freqs:
            v += a * (math.sin(TAU * f * t) + 0.3 * math.sin(TAU * 2 * f * t) + 0.12 * math.sin(TAU * 3 * f * t))
        out.append(v * env * trem)
    return out


def pact_seal():
    """The pact signed: a quill scratching a signature, then a deep boom and a hiss of embers."""
    rnd.seed(2600)
    out = []
    pos = 0
    for k in range(5):
        n = int(SR * (0.08 + rnd.random() * 0.1))
        stroke = [x * math.sin(math.pi * i / n) * 0.8 for i, x in enumerate(noise(n, 0.7))]
        out = _over(out, stroke, pos)
        pos += n + int(SR * 0.03)
    pos += int(SR * 0.15)
    boom = []
    for i in range(int(SR * 1.6)):
        t = i / SR
        boom.append(math.sin(TAU * (48 - 14 * t) * t) * 2.0 * math.exp(-t / 0.5))
    out = _over(out, boom, pos)
    hiss = [x * 0.6 * math.exp(-i / (SR * 0.5)) for i, x in enumerate(noise(int(SR * 1.2), 0.5))]
    return _over(out, hiss, pos + int(SR * 0.1))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i in range(3):
        write("tap_wood_%d" % (i + 1), tap_wood(i))
    for i in range(2):
        write("tap_metal_%d" % (i + 1), tap_metal(i))
        write("tap_glass_%d" % (i + 1), tap_glass(i))
        write("tap_dirt_%d" % (i + 1), tap_dirt(i))
    write("splinter", splinter())
    write("select_hand", select_hand())
    write("select_tray", select_tray())
    write("select_broom", select_broom())
    write("select_lasso", select_lasso())
    write("wood_clatter", wood_clatter())
    write("scrape", scrape())
    write("barrel_rumble", barrel_rumble())
    write("piano_note", piano_note())
    write("lantern_click", lantern_click())
    for i in range(3):
        write("slap_%d" % (i + 1), slap(i))
    write("body_fall", body_fall())
    write("ko_tweet", ko_tweet())
    write("match_strike", match_strike())
    write("smoke_inhale", smoke_inhale())
    write("smoke_exhale", smoke_exhale())
    write("smoke_cough", smoke_cough())
    write("hiccup", hiccup())
    write("cpr_breath", cpr_breath())
    write("wake_gasp", wake_gasp())
    write("thunder", thunder())
    write("hellfire", hellfire())
    write("devil_sting", devil_sting())
    write("pact_seal", pact_seal())
