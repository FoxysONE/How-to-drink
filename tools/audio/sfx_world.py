"""Talk babble voices, footsteps per surface, building ambiences and desert calls (stdlib only).

Run by tools/audio/generate_sfx.py (its last lines) with the output folder; can also run alone:
    python tools/audio/sfx_world.py assets/audio

- voice_<v>_<1..4>: one babbled syllable per file (Animal-Crossing-like, western and absurd). TalkView plays one
  every few letters at the speaker's head, pitch-shifted per person. Voices (TalkView.VOICE_BY_ARCH):
  gruff (sheriff, cowboy, miner...), posh (banker, merchant, hotelier), chirpy (barber, clerks, shopkeeper),
  drawl (travelers, commoners), wheeze (undertaker, preacher).
- step_stone_N (cellar, mine), step_carpet_N (hotel rooms): Surface.footstep in scripts/audio/surface.gd.
- amb_*_loop: seamless room loops for AmbienceZones (scripts/audio/ambience_zones.gd).
- crow_caw (desert day), coyote_howl (desert night): AmbienceZones one-shots.
"""
import math, os, random, struct, sys, wave

SR = 22050


def write(out, name, samples, peak_to=0.9):
    peak = max(1e-6, max(abs(s) for s in samples))
    gain = peak_to / peak
    with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * gain)) * 32767)) for s in samples))
    print("WROTE", name, round(len(samples) / SR, 2), "s")


def lowpass(xs, k):
    y, out = 0.0, []
    for x in xs:
        y += k * (x - y)
        out.append(y)
    return out


def resonator(xs, f, bw):
    """Two-pole band resonance (formant / ringing body)."""
    r = math.exp(-math.pi * bw / SR)
    a1, a2 = 2 * r * math.cos(2 * math.pi * f / SR), r * r
    g = 1 - r
    y1 = y2 = 0.0
    out = []
    for x in xs:
        y = g * x + a1 * y1 - a2 * y2
        y2, y1 = y1, y
        out.append(y)
    return out


def mix_into(dst, src, at, gain=1.0):
    """Adds src into dst at sample `at`, wrapping around (seamless loops)."""
    n = len(dst)
    for i, s in enumerate(src):
        dst[(at + i) % n] += s * gain


def seamless_noise(r, n, k):
    """Low-passed noise of exactly n samples whose end flows into its start."""
    fade = int(SR * 0.1)
    raw = lowpass([r.uniform(-1, 1) for _ in range(n + fade)], k)
    out = raw[:n]
    for i in range(fade):
        a = i / fade
        out[i] = out[i] * a + raw[n + i] * (1 - a)
    return out


# ------------------------------------------------------------------ voices
VOWELS = {"a": (750, 1200), "e": (500, 1800), "i": (320, 2200), "o": (460, 850), "u": (340, 760)}
VOICES = {
    # f0 Hz, syllable length s, pitch glide (fraction over the syllable), rasp (noise riding the pulse),
    # breath (plain noise), nasal (extra narrow resonance), vibrato depth, vowels it likes
    "gruff": dict(f0=98, dur=(0.11, 0.14), glide=-0.12, rasp=0.45, breath=0.05, nasal=0.0, vib=0.02, vowels="aou"),
    "posh": dict(f0=168, dur=(0.09, 0.12), glide=0.18, rasp=0.0, breath=0.03, nasal=0.6, vib=0.01, vowels="eio"),
    "chirpy": dict(f0=245, dur=(0.065, 0.09), glide=0.22, rasp=0.0, breath=0.02, nasal=0.15, vib=0.0, vowels="aei"),
    "drawl": dict(f0=128, dur=(0.15, 0.19), glide=-0.22, rasp=0.12, breath=0.04, nasal=0.2, vib=0.06, vowels="aeo"),
    "wheeze": dict(f0=118, dur=(0.13, 0.17), glide=-0.08, rasp=0.1, breath=0.55, nasal=0.0, vib=0.04, vowels="ou"),
}


def syllable(voice, seed):
    v = VOICES[voice]
    r = random.Random(seed)
    n = int(SR * r.uniform(*v["dur"]))
    f0 = v["f0"] * r.uniform(0.94, 1.08)
    glide = v["glide"] * r.choice([1, 1, -0.5])
    ph, src = 0.0, []
    for i in range(n):
        t = i / n
        f = f0 * (1 + glide * t) * (1 + v["vib"] * math.sin(2 * math.pi * 6.0 * i / SR))
        ph = (ph + f / SR) % 1.0
        pulse = 2 * ph - 1  # sawtooth glottal source
        noise = r.uniform(-1, 1)
        src.append(pulse * (1 - v["breath"]) + noise * (v["breath"] + v["rasp"] * (1 - ph)))
    f1, f2 = VOWELS[r.choice(v["vowels"])]
    out = [a * 1.0 + b * 0.6 for a, b in zip(resonator(src, f1, 90), resonator(src, f2, 140))]
    if v["nasal"]:
        nas = resonator(src, 2600, 60)
        out = [o + v["nasal"] * x for o, x in zip(out, nas)]
    if r.random() < 0.5:  # a consonant tick at the onset (t / k / s)
        burst = int(SR * 0.012)
        for i in range(burst):
            out[i] += r.uniform(-1, 1) * 0.5 * (1 - i / burst)
    att, rel = int(SR * 0.008), int(SR * 0.03)
    return [s * min(1.0, i / att) * min(1.0, (n - i) / rel) for i, s in enumerate(out)]


# ------------------------------------------------------------------ footsteps
def step_stone(seed):
    """A boot on stone flags or packed rock: a hard click, a short thud and a dry little echo."""
    r = random.Random(seed)
    n = int(SR * 0.22)
    click = resonator([r.uniform(-1, 1) if i < 90 else 0.0 for i in range(n)], r.uniform(1900, 2600), 300)
    thud_f = r.uniform(75, 95)
    out = []
    for i in range(n):
        t = i / SR
        out.append(click[i] * 3.0 + 0.6 * math.sin(2 * math.pi * thud_f * t) * math.exp(-t / 0.025)
                   + r.uniform(-1, 1) * 0.12 * math.exp(-t / 0.02))
    d = int(SR * 0.055)
    for i in range(n - 1, d - 1, -1):  # cave slap-back
        out[i] += out[i - d] * 0.28
    return out


def step_carpet(seed):
    """A boot on a rug: a soft muffled thump, no click."""
    r = random.Random(seed)
    n = int(SR * 0.14)
    noise = lowpass(lowpass([r.uniform(-1, 1) for _ in range(n)], 0.08), 0.2)
    f = r.uniform(55, 70)
    return [(noise[i] * 1.6 + 0.7 * math.sin(2 * math.pi * f * i / SR)) * min(1.0, i / 60) * math.exp(-i / SR / 0.035)
            for i in range(n)]


# ------------------------------------------------------------------ room loops
def clock_loop():
    """Bank / hotel: a slow wall clock (tick-tock, one a second) over a hushed room."""
    r = random.Random(701)
    n = SR * 6
    out = [s * 0.05 for s in seamless_noise(r, n, 0.02)]
    for k in range(6):
        hi = 3300 if k % 2 == 0 else 2400
        burst = [r.uniform(-1, 1) * math.exp(-i / 25) for i in range(400)]
        tick = resonator(burst, hi, 220)
        tick = [a + b for a, b in zip(tick, resonator(burst, hi * 0.37, 120))]
        mix_into(out, tick, k * SR, 1.6)
    return out


def drips(seed, secs, count, rumble, pick=False):
    """Cellar / mine: water drips with a stone echo over a deep rumble; the mine adds a far pick tink."""
    r = random.Random(seed)
    n = int(SR * secs)
    out = [s * rumble for s in seamless_noise(r, n, 0.006)]
    for _ in range(count):
        m = int(SR * 0.12)
        f0, f1 = r.uniform(700, 1100), r.uniform(1400, 2200)
        ph, drop = 0.0, []
        for i in range(m):
            t = i / m
            ph += (f0 + (f1 - f0) * min(1.0, t * 4)) / SR
            drop.append(math.sin(2 * math.pi * ph) * math.exp(-i / SR / 0.025))
        at = r.randrange(n)
        g = r.uniform(0.25, 0.6)
        mix_into(out, drop, at, g)
        mix_into(out, drop, at + int(SR * 0.09), g * 0.3)
        mix_into(out, drop, at + int(SR * 0.21), g * 0.12)
    if pick:
        for _ in range(3):
            tink = resonator([r.uniform(-1, 1) * math.exp(-i / 30) for i in range(int(SR * 0.4))], r.uniform(2800, 3400), 40)
            mix_into(out, lowpass(tink, 0.35), r.randrange(n), 1.2)
    return out


def church_loop():
    """Church: still air, a faint low hum of the empty nave and a draught whistling in a high window."""
    r = random.Random(711)
    n = SR * 8
    air = seamless_noise(r, n, 0.015)
    out = []
    for i in range(n):
        t = i / SR
        swell = 0.5 + 0.5 * math.sin(2 * math.pi * t / 8.0)  # whole cycles in 8 s: seamless
        hum = 0.05 * math.sin(2 * math.pi * 110 * t) + 0.035 * math.sin(2 * math.pi * 165 * t) * swell
        whistle = 0.012 * math.sin(2 * math.pi * 1250 * t + 3 * math.sin(2 * math.pi * 0.5 * t)) * (1 - swell)
        out.append(air[i] * 0.12 + hum + whistle)
    return out


def barber_loop():
    """Barber: scissors snipping now and then (snip-snip-snip) and a razor strop, over a quiet shop."""
    r = random.Random(721)
    n = SR * 8
    out = [s * 0.05 for s in seamless_noise(r, n, 0.02)]

    def snip():
        burst = [r.uniform(-1, 1) * math.exp(-i / 18) for i in range(500)]
        a = resonator(burst, r.uniform(4200, 5200), 300)
        b = resonator(burst, 1800, 200)
        return [x * 2 + y for x, y in zip(a, b)]

    for start in (0.4, 3.1, 5.6):
        for k in range(r.randint(2, 4)):
            mix_into(out, snip(), int(SR * (start + k * 0.17)), 1.0)
    strop = int(SR * 0.35)
    for k in range(2):
        s = lowpass([r.uniform(-1, 1) * math.sin(math.pi * i / strop) for i in range(strop)], 0.25)
        mix_into(out, s, int(SR * (1.8 + k * 0.4)), 0.5)
    return out


# ------------------------------------------------------------------ desert calls
def crow_caw():
    """Two harsh caws, a little ridiculous."""
    r = random.Random(731)
    out = []
    for k in range(2):
        n = int(SR * 0.26)
        ph, src = 0.0, []
        for i in range(n):
            t = i / n
            ph = (ph + (720 - 260 * t) / SR) % 1.0
            src.append((2 * ph - 1) + r.uniform(-1, 1) * 0.5)
        caw = [a + b * 0.7 for a, b in zip(resonator(src, 1300, 250), resonator(src, 2400, 300))]
        out += [s * math.sin(math.pi * i / n) ** 0.5 for i, s in enumerate(caw)]
        out += [0.0] * int(SR * 0.12)
    return out


def coyote_howl():
    """A far coyote: a rising, wavering howl and two yips."""
    n = int(SR * 2.2)
    ph, out = 0.0, []
    for i in range(n):
        t = i / n
        f = 520 + 420 * math.sin(math.pi * min(1.0, t * 1.3)) + 14 * math.sin(2 * math.pi * 5.5 * i / SR)
        ph += f / SR
        out.append((math.sin(2 * math.pi * ph) + 0.25 * math.sin(4 * math.pi * ph)) * math.sin(math.pi * t) ** 0.7)
    for k in range(2):
        m = int(SR * 0.12)
        ph = 0.0
        out += [0.0] * int(SR * 0.1)
        for i in range(m):
            ph += (900 - 300 * i / m) / SR
            out.append(0.8 * math.sin(2 * math.pi * ph) * math.sin(math.pi * i / m))
    return lowpass(out, 0.5)


def run(out):
    os.makedirs(out, exist_ok=True)
    for vi, voice in enumerate(VOICES):
        for k in range(1, 5):
            write(out, "voice_%s_%d" % (voice, k), syllable(voice, 800 + vi * 10 + k))
    for k in range(1, 4):
        write(out, "step_stone_%d" % k, step_stone(760 + k))
        write(out, "step_carpet_%d" % k, step_carpet(770 + k))
    write(out, "amb_clock_loop", clock_loop(), 0.5)
    write(out, "amb_cellar_loop", drips(741, 8.0, 7, 0.10), 0.6)
    write(out, "amb_mine_loop", drips(742, 10.0, 12, 0.18, pick=True), 0.7)
    write(out, "amb_church_loop", church_loop(), 0.5)
    write(out, "amb_barber_loop", barber_loop(), 0.6)
    write(out, "crow_caw", crow_caw())
    write(out, "coyote_howl", coyote_howl())


if __name__ == "__main__":
    run(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
