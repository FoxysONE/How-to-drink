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
    n = int(SR * 0.7)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        f = 180 + 140 * math.sin(t * 7) + 60 * t
        ph += 2 * math.pi * f / SR
        saw = (ph / math.pi) % 2 - 1
        grit = 1.0 if (i // 90) % 3 else 0.3
        out.append(saw * grit * math.sin(math.pi * i / n) * 0.7)
    return lowpass(out, 0.3)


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


def piano_loop():
    """Original 8-bar ragtime-flavoured loop: stride bass + simple melody (C major)."""
    bpm, beats = 112, 32
    beat = 60 / bpm
    n = int(SR * beat * beats)
    out = [0.0] * n
    hz = lambda m: 440 * 2 ** ((m - 69) / 12)
    chords = [(48, [64, 67, 72]), (48, [64, 67, 72]), (53, [65, 69, 72]), (53, [65, 69, 72]),
              (43, [62, 65, 71]), (43, [62, 67, 71]), (48, [64, 67, 72]), (43, [62, 65, 71])]
    melody = [76, 79, 81, 79, 76, 74, 72, 74, 77, 81, 84, 81, 77, 76, 74, 72,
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
        note(b0, bass, 1, 0.5)
        note(b0 + 2, bass + 7, 1, 0.45)
        for c in chord:
            note(b0 + 1, c, 0.9, 0.22)
            note(b0 + 3, c, 0.9, 0.22)
        for k in range(4):
            note(b0 + k, melody[bar * 4 + k], 0.95, 0.35)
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
