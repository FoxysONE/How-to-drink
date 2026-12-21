"""Procedural sound effects + an original piano loop for HOW TO SALOON.
Pure standard library. Run: python tools/audio/generate_sfx.py assets/audio
All sounds are synthesized here, so they are original and license-free (see ASSET_LICENSES.md).
"""
import math, os, random, struct, sys, wave

SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(42)


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    gain = 0.9 / peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * gain)) * 32767)) for s in samples))
    print("WROTE", name, round(len(samples) / SR, 2), "s")


def env(i, n, attack=0.005, decay=None):
    t = i / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    d = math.exp(-t / decay) if decay else 1.0 - i / n
    return a * d


def lowpass(xs, k):
    y, out = 0.0, []
    for x in xs:
        y += k * (x - y)
        out.append(y)
    return out


def step(seed):
    r = random.Random(seed)
    n = int(SR * 0.16)
    noise = lowpass([r.uniform(-1, 1) for _ in range(n)], 0.25)
    f = r.uniform(85, 110)
    return [(noise[i] * 0.6 + 0.8 * math.sin(2 * math.pi * f * i / SR)) * env(i, n, 0.002, 0.03) for i in range(n)]


def creak():
    """A wooden door swinging: soft hinge squeak over a dull knock, then a lighter knock as it swings back.
    Owner playtest 2026-12-13: the old saw-wave creak was harsh, so this one is mostly wood, little squeak."""
    r = random.Random(7)
    n = int(SR * 0.6)
    out = [0.0] * n

    def knock(at, amp):
        start = int(SR * at)
        for i in range(int(SR * 0.12)):
            if start + i >= n:
                break
            t = i / SR
            body = math.sin(2 * math.pi * 105 * t) + 0.45 * math.sin(2 * math.pi * 230 * t)
            out[start + i] += amp * body * math.exp(-t / 0.035) + amp * 0.5 * r.uniform(-1, 1) * math.exp(-t / 0.006)

    knock(0.0, 1.0)
    knock(0.38, 0.45)
    ph = 0.0
    for i in range(int(SR * 0.05), int(SR * 0.3)): # hinge: stick-slip pulses, quiet
        t = i / SR
        f = 820 + 260 * math.sin(t * 18)
        ph += 2 * math.pi * f / SR
        grip = 0.5 + 0.5 * math.sin(2 * math.pi * 31 * t)
        out[i] += 0.12 * math.sin(ph) * grip * math.sin(math.pi * (t - 0.05) / 0.25)
    return lowpass(out, 0.45)


def tone(freqs, dur, decay, harmonics=(1, 0.5, 0.25)):
    n = int(SR * dur)
    return [sum(a * math.sin(2 * math.pi * f * (k + 1) * i / SR) for f in freqs for k, a in enumerate(harmonics))
            * env(i, n, 0.002, decay) for i in range(n)]


def coin():
    a = tone([1568], 0.12, 0.05)
    b = tone([2093], 0.45, 0.15)
    return a + b


def clink():
    return [s + 0.3 * rnd.uniform(-1, 1) * env(i, 1, 0.001, 0.01) for i, s in enumerate(tone([2637, 3520], 0.35, 0.08, (1, 0.3)))]


def click():
    return tone([880], 0.06, 0.015, (1,))


def grumble():
    n = int(SR * 0.6)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        f = 110 + 25 * math.sin(t * 22) - 40 * t
        ph += 2 * math.pi * f / SR
        out.append((math.sin(ph) + 0.5 * math.sin(2 * ph) + 0.3 * rnd.uniform(-1, 1)) * math.sin(math.pi * i / n))
    return lowpass(out, 0.2)


def whoosh():
    n = int(SR * 0.4)
    return lowpass([rnd.uniform(-1, 1) * math.sin(math.pi * i / n) ** 2 for i in range(n)], 0.08)


def loop_noise(dur, k, mod_hz, depth):
    n = int(SR * dur)
    base = lowpass([rnd.uniform(-1, 1) for _ in range(n)], k)
    # modulation uses whole cycles so the loop is seamless
    cycles = max(1, round(mod_hz * dur))
    out = [s * (1 - depth + depth * (0.5 + 0.5 * math.sin(2 * math.pi * cycles * i / n))) for i, s in enumerate(base)]
    fade = int(SR * 0.05)
    for i in range(fade):  # crossfade tail into head
        a = i / fade
        out[i] = out[i] * a + out[n - fade + i] * (1 - a)
    return out[: n - fade]


def crowd():
    out = loop_noise(8.0, 0.06, 0.5, 0.4)
    n = len(out)
    for _ in range(40):  # murmured syllables
        start = rnd.randrange(0, n - SR // 2)
        f = rnd.uniform(140, 260)
        ln = rnd.randint(SR // 12, SR // 5)
        for i in range(ln):
            out[start + i] += 0.25 * math.sin(2 * math.pi * f * i / SR) * math.sin(math.pi * i / ln) * (0.6 + 0.4 * math.sin(i / 40))
    return lowpass(out, 0.3)


NIGHT_CHORDS = [(45, [60, 64, 69]), (45, [60, 64, 69]), (41, [60, 65, 69]), (41, [57, 60, 65]),
                (40, [59, 64, 68]), (40, [59, 64, 68]), (45, [60, 64, 69]), (40, [59, 62, 68])]
NIGHT_MELODY = [72, 0, 69, 0, 67, 0, 64, 0, 65, 0, 69, 0, 72, 0, 69, 0,
                71, 0, 68, 0, 64, 0, 68, 0, 69, 0, 72, 0, 69, 0, 64, 0]


def piano_loop(bpm=112, chords=None, melody=None, bass_vol=0.5, mel_vol=0.35):
    """Original 8-bar ragtime-flavoured loop: stride bass + simple melody (C major); night variant = slow A minor."""
    beats = 32
    beat = 60 / bpm
    n = int(SR * beat * beats)
    out = [0.0] * n
    hz = lambda m: 440 * 2 ** ((m - 69) / 12)
    chords = chords or [(48, [64, 67, 72]), (48, [64, 67, 72]), (53, [65, 69, 72]), (53, [65, 69, 72]),
              (43, [62, 65, 71]), (43, [62, 67, 71]), (48, [64, 67, 72]), (43, [62, 65, 71])]
    melody = melody or [76, 79, 81, 79, 76, 74, 72, 74, 77, 81, 84, 81, 77, 76, 74, 72,
              74, 77, 79, 77, 74, 71, 74, 79, 76, 79, 84, 79, 76, 74, 72, 71]

    def note(start_beat, midi, dur, vol):
        s = int(start_beat * beat * SR)
        ln = int(dur * beat * SR)
        f = hz(midi)
        for i in range(ln):
            if s + i >= n:
                break
            e = env(i, ln, 0.003, 0.35 * dur)
            out[s + i] += vol * e * (math.sin(2 * math.pi * f * i / SR) + 0.4 * math.sin(4 * math.pi * f * i / SR)
                                     + 0.15 * math.sin(6 * math.pi * f * i / SR))

    for bar, (bass, chord) in enumerate(chords):
        b0 = bar * 4
        note(b0, bass, 1, bass_vol)
        note(b0 + 2, bass + 7, 1, bass_vol * 0.9)
        for c in chord:
            note(b0 + 1, c, 0.9, 0.22)
            note(b0 + 3, c, 0.9, 0.22)
        for k in range(4):
            m = melody[bar * 4 + k]
            if m:
                note(b0 + k, m, 0.95 if bpm > 100 else 1.8, mel_vol)
    return out


def jingle():
    """Short original success arpeggio (C major) used for level-ups."""
    out = [0.0] * int(SR * 1.1)
    for i, m in enumerate([72, 76, 79, 84]):
        f = 440 * 2 ** ((m - 69) / 12)
        s0 = int(i * 0.11 * SR)
        ln = int((0.9 - i * 0.1) * SR)
        for k in range(ln):
            if s0 + k < len(out):
                out[s0 + k] += 0.3 * env(k, ln, 0.004, 0.3) * (math.sin(2 * math.pi * f * k / SR) + 0.3 * math.sin(4 * math.pi * f * k / SR))
    return out


write("step_1", step(1))
write("step_2", step(2))
write("step_3", step(3))
write("door_creak", creak())
write("coin", coin())
write("serve", clink())
write("ui_click", click())
write("grumble", grumble())
write("whoosh", whoosh())
write("crowd_loop", crowd())
write("wind_loop", loop_noise(8.0, 0.02, 0.25, 0.7))
write("piano_loop", piano_loop())
write("piano_night", piano_loop(78, NIGHT_CHORDS, NIGHT_MELODY, 0.42, 0.3))
write("success", jingle())


def hoof(seed, hard=True):
    """One hoof clop: a hollow wooden knock (two resonances) over a short gritty thump."""
    r = random.Random(seed)
    n = int(SR * 0.14)
    noise = lowpass([r.uniform(-1, 1) for _ in range(n)], 0.35 if hard else 0.12)
    f1, f2 = r.uniform(380, 460), r.uniform(900, 1100)
    out = []
    for i in range(n):
        t = i / SR
        knock = (math.sin(2 * math.pi * f1 * t) * 0.7 + math.sin(2 * math.pi * f2 * t) * 0.3) * math.exp(-t / 0.018)
        out.append((knock * (1.0 if hard else 0.35) + noise[i] * 0.5) * env(i, n, 0.001, 0.035))
    return out


def snort(seed):
    """Horse snort: a breathy noise burst through a fluttering lip filter, then a low rumble tail."""
    r = random.Random(seed)
    n = int(SR * 0.75)
    raw = [r.uniform(-1, 1) for _ in range(n)]
    out, y = [], 0.0
    for i in range(n):
        t = i / SR
        k = 0.08 + 0.06 * (0.5 + 0.5 * math.sin(2 * math.pi * 28 * t))  # lip flutter
        y += k * (raw[i] - y)
        rumble = math.sin(2 * math.pi * (70 + 20 * math.sin(2 * math.pi * 3 * t)) * t) * 0.3
        out.append((y * 1.4 + rumble * min(1.0, t * 4)) * env(i, n, 0.02, 0.25))
    return out


# horse (horse.gd): clops on hard ground, softer on sand, and a snort on mount / dismount
for k in range(1, 4):
    write("hoof_%d" % k, hoof(400 + k))
    write("hoof_sand_%d" % k, hoof(410 + k, hard=False))
write("horse_snort", snort(420))


def broom_swish(seed):
    """A broom stroke on planks: a breathy swish whose filter opens then closes, over the dry crackle of straw."""
    r = random.Random(seed)
    n = int(SR * 0.42)
    out, lo, hi_prev = [], 0.0, 0.0
    for i in range(n):
        t = i / n
        x = r.uniform(-1, 1)
        k = 0.05 + 0.3 * math.sin(math.pi * t) ** 2  # the swish brightens mid-stroke
        lo += k * (x - lo)
        hi = x - hi_prev  # crude high-pass: the straw ticks
        hi_prev = x
        tick = hi * (0.35 if r.random() < 0.18 else 0.05)
        out.append((lo * 1.6 + tick) * math.sin(math.pi * t) ** 1.5)
    return out


def broom_thwack(seed):
    """The broom landing on a troublemaker: a soft papery whack of straw with a short hollow knock of the handle."""
    r = random.Random(seed)
    n = int(SR * 0.3)
    noise = lowpass([r.uniform(-1, 1) for _ in range(n)], 0.3)
    out = []
    for i in range(n):
        t = i / SR
        knock = math.sin(2 * math.pi * 210 * t) * math.exp(-t / 0.03) * 0.6
        out.append(noise[i] * math.exp(-t / 0.06) + knock)
    return out


# the broom (scripts/player/broom.gd): three stroke variants and the whack on a troublemaker
for k in range(1, 4):
    write("broom_swish_%d" % k, broom_swish(500 + k))
write("broom_thwack", broom_thwack(510))


def snake_rattle(seed):
    """Rattlesnake warning (scripts/world/snake.gd): a fast dry buzz of hollow keratin clicks, about
    55 a second, swelling and fading, each click a short bright noise tick with a little hollow ring."""
    r = random.Random(seed)
    n = int(SR * 1.4)
    out = [0.0] * n
    t = 0.0
    while t < 1.35:
        start = int(SR * t)
        amp = math.sin(math.pi * min(1.0, t / 1.35)) ** 0.6 * r.uniform(0.7, 1.0)
        for i in range(int(SR * 0.012)):
            if start + i >= n:
                break
            tt = i / SR
            click = r.uniform(-1, 1) * math.exp(-tt / 0.0025) + 0.4 * math.sin(2 * math.pi * 3100 * tt) * math.exp(-tt / 0.004)
            out[start + i] += click * amp
        t += 1.0 / r.uniform(50, 60)
    return out


def snake_hiss(seed):
    """A snake's hiss: breathy high noise, quick attack, long fade."""
    r = random.Random(seed)
    n = int(SR * 0.9)
    lo, prev, out = 0.0, 0.0, []
    for i in range(n):
        x = r.uniform(-1, 1)
        hi = x - prev
        prev = x
        lo += 0.5 * (hi - lo)
        t = i / SR
        out.append(lo * min(1.0, t / 0.05) * math.exp(-t / 0.45))
    return out


# desert snakes (scripts/world/snake.gd): the rattle when they coil, the hiss of the others and the strike
write("snake_rattle", snake_rattle(620))
write("snake_hiss", snake_hiss(621))

# talk babble voices, footsteps per surface, building ambiences, desert calls (tools/audio/sfx_world.py)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfx_world  # noqa: E402
sfx_world.run(OUT)
