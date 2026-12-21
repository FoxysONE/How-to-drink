"""Original background music for HOW TO DRINK, synthesized: plucked guitar (Karplus-Strong), upright bass, harmonica,
fiddle, piano, a little percussion. Pure standard library.
Run: python tools/audio/generate_music.py assets/audio
Pieces: music_street_day, music_street_evening (the street, played once then silence), music_danger (raids, robberies,
the tornado; loops), music_fair (the Centennial; loops), piano_rag (a second tune for the saloon piano; loops).
Everything is composed and rendered here: project-owned (ASSET_LICENSES.md).
"""
import math, os, random, struct, sys, wave

SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def write(name, xs, loop, gain=0.85):
    if not loop:  # a soft end for a piece that is not looped
        n = int(1.5 * SR)
        for i in range(n):
            xs[-1 - i] *= i / n
    peak = max(1e-6, max(abs(x) for x in xs))
    mean = sum(xs) / len(xs)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, math.tanh(1.15 * (x - mean) / peak) * gain)) * 32767)) for x in xs))
    rms = math.sqrt(sum((x / peak) ** 2 for x in xs) / len(xs))
    print("WROTE", name, round(len(xs) / SR, 1), "s, rms", round(rms, 3))


class Song:
    """Beats in, samples out. A note that runs past the end wraps to the start, so loops have no seam."""
    def __init__(self, bpm, beats, loop, seed, swing=0.0):
        self.beat = 60 / bpm
        self.n = int(beats * self.beat * SR)
        self.out = [0.0] * self.n
        self.loop, self.swing = loop, swing
        self.r = random.Random(seed)
        self.cache = {}

    def put(self, beat, samples, vol):
        frac = beat - math.floor(beat)
        if abs(frac - 0.5) < 1e-6:
            beat += self.swing
        s = int((beat * self.beat + self.r.uniform(0, 0.008)) * SR)  # a hand, not a machine
        vol *= self.r.uniform(0.88, 1.05)
        out, n = self.out, self.n
        for i, x in enumerate(samples):
            k = s + i
            if k >= n:
                if not self.loop:
                    break
                k %= n
            out[k] += x * vol

    def pluck(self, beat, midi, dur, vol=0.3, bright=0.5):
        key = ("pl", midi, dur, bright)
        if key not in self.cache:
            period = max(2, int(SR / hz(midi)))
            r = random.Random(midi * 7 + 1)
            buf = [r.uniform(-1, 1) for _ in range(period)]
            for _ in range(int((1 - bright) * 6)):  # a softer pick
                buf = [(buf[i] + buf[i - 1]) / 2 for i in range(period)]
            ln = int(min(dur * self.beat, 2.6) * SR)
            ratio = (period - 0.5) / (SR / hz(midi))  # averaging with the next sample makes the real period period - 0.5: resample to pitch
            raw, i = [], 0
            for k in range(int(ln * ratio) + 2):
                v = buf[i]
                buf[i] = 0.4975 * (v + buf[(i + 1) % period])
                i = (i + 1) % period
                raw.append(v)
            res = []
            for k in range(ln):
                x = k * ratio
                j = int(x)
                res.append((raw[j] + (raw[j + 1] - raw[j]) * (x - j)) * min(1.0, (ln - k) / (0.06 * SR)))
            self.cache[key] = res
        self.put(beat, self.cache[key], vol)

    def wave(self, beat, midi, dur, vol, harm, attack, release, vib=0.0, decay=0.0, tremolo=0.0):
        key = (midi, dur, harm, attack, vib, decay)
        if key not in self.cache:
            ln = int(dur * self.beat * SR)
            f, ph, res = hz(midi), 0.0, []
            for k in range(ln):
                t = k / SR
                v = 1 + vib * math.sin(2 * math.pi * 5.2 * t) * min(1.0, t / 0.35)
                ph += 2 * math.pi * f * v / SR
                e = min(1.0, t / attack) * min(1.0, (ln - k) / (release * SR))
                if decay:
                    e *= math.exp(-t / decay)
                if tremolo:
                    e *= 1 - tremolo * (0.5 + 0.5 * math.sin(2 * math.pi * 6 * t))
                res.append(e * sum(a * math.sin(ph * (h + 1)) for h, a in enumerate(harm)))
            self.cache[key] = res
        self.put(beat, self.cache[key], vol)

    def bass(self, beat, midi, dur=0.9, vol=0.4):
        self.wave(beat, midi, dur, vol, (1, 0.45, 0.12), 0.008, 0.05, decay=0.45)

    def harmonica(self, beat, midi, dur, vol=0.14):
        self.wave(beat, midi, dur * 0.96, vol, (1, 0.75, 0.5, 0.35, 0.2, 0.1), 0.07, 0.09, vib=0.006, tremolo=0.25)

    def fiddle(self, beat, midi, dur, vol=0.12):
        self.wave(beat, midi, dur * 0.97, vol, (1, 0.6, 0.45, 0.3, 0.22, 0.15, 0.08), 0.045, 0.05, vib=0.005)

    def piano(self, beat, midi, dur, vol=0.25):
        self.wave(beat, midi, dur, vol, (1, 0.42, 0.18, 0.08), 0.004, 0.04, decay=0.4)

    def drum(self, beat, vol=0.4, f=62, decay=0.13):
        key = ("dr", f, decay)
        if key not in self.cache:
            self.cache[key] = [math.sin(2 * math.pi * f * (1 + 0.8 * math.exp(-k / SR / 0.02)) * k / SR) * math.exp(-k / SR / decay) for k in range(int(0.5 * SR))]
        self.put(beat, self.cache[key], vol)

    def brush(self, beat, vol=0.05, decay=0.05):
        key = ("br", decay)
        if key not in self.cache:
            r, last, res = random.Random(5), 0.0, []
            for k in range(int(0.2 * SR)):
                x = r.uniform(-1, 1)
                res.append((x - last) * math.exp(-k / SR / decay))
                last = x
            self.cache[key] = res
        self.put(beat, self.cache[key], vol)


# chords as [bass, chord tones]
G, C, D, EM, AM, D7 = [43, 55, 59, 62, 67], [48, 55, 60, 64, 67], [50, 57, 62, 66, 69], [40, 55, 59, 64, 67], [45, 57, 60, 64, 69], [50, 57, 60, 66, 69]
DM, A7, BB, GM, F = [38, 57, 62, 65, 69], [45, 55, 61, 64, 69], [46, 58, 62, 65, 70], [43, 55, 58, 62, 67], [41, 57, 60, 65, 69]


def melody(play, notes, start=0.0):
    b = start
    for m, d in notes:
        if m:
            play(b, m, d)
        b += d
    return b


def street_day():
    """An easy walk in G: thumb-picked guitar, bass on one and three, a harmonica that takes its time."""
    s = Song(92, 144, False, 11, 0.08)
    prog = [G, G, C, G, EM, C, D, D, G, G, C, G, AM, D7, G, G]
    bars = prog + prog + prog[:4]
    for i, c in enumerate(bars):
        b = i * 4
        s.bass(b, c[0] if c[0] > 40 else c[0] + 12, 1.6, 0.34)
        s.bass(b + 2, c[0] + (7 if c[0] < 46 else -5), 1.6, 0.28)
        for k, t in enumerate([1, 3, 2, 4, 1, 3, 2, 3]):
            s.pluck(b + k * 0.5, c[t], 2.2, 0.2 if k % 2 else 0.26)
        if i >= 4:
            s.brush(b + 1, 0.025)
            s.brush(b + 3, 0.03)
    a = [(74, 1.5), (76, .5), (79, 2), (76, 1), (74, 1), (71, 2), (72, 1.5), (74, .5), (76, 2), (74, 3), (None, 1),
         (71, 1.5), (74, .5), (76, 2), (79, 1), (76, 1), (72, 2), (74, 1), (76, 1), (74, 1), (69, 1), (69, 3), (None, 1)]
    bb = [(79, 1.5), (81, .5), (83, 2), (81, 1), (79, 1), (76, 2), (76, 1), (79, 1), (76, 1), (74, 1), (71, 3), (None, 1),
          (72, 1), (76, 1), (74, 1), (72, 1), (74, 1), (72, 1), (69, 1), (66, 1), (67, 5), (None, 3)]
    b = melody(s.harmonica, a, 16)
    b = melody(s.harmonica, bb, b)
    melody(lambda t, m, d: s.pluck(t, m, max(d, 1), 0.3, 0.8), a, 80)  # the guitar answers
    melody(s.harmonica, bb, 112 if b <= 112 else b)
    return s.out


def street_evening():
    """Lamps coming on: slow D minor arpeggios, a fiddle far down the street."""
    s = Song(66, 96, False, 23)
    bars = [DM, DM, GM, DM, BB, F, A7, A7, DM, C, BB, F, GM, A7, DM, DM] + [BB, F, GM, DM, GM, DM, A7, DM]
    for i, c in enumerate(bars):
        b = i * 4
        s.bass(b, c[0] + (12 if c[0] < 40 else 0), 3.2, 0.3)
        for k, t in enumerate([1, 2, 3, 4, 3, 2, 3, 2]):
            s.pluck(b + k * 0.5, c[t], 3.0, 0.22, 0.25)
    tune = [(74, 3), (76, 1), (77, 2), (74, 2), (70, 3), (72, 1), (74, 4), (77, 2), (74, 2), (72, 3), (69, 1), (73, 2), (76, 2), (69, 3), (None, 1)]
    e = melody(s.fiddle, tune, 16)
    melody(s.fiddle, [(74, 2), (70, 2), (69, 2), (72, 2), (70, 2), (67, 2), (69, 4), (70, 2), (67, 2), (69, 4), (73, 2), (76, 2), (74, 4)], max(e, 64))
    return s.out


def danger():
    """Raids and robberies: a low ostinato that gallops, short stabs, no tune to hum."""
    s = Song(138, 64, True, 31)
    roots = [38, 38, 41, 38, 43, 41, 36, 37] * 2
    for i, r in enumerate(roots):
        b = i * 4
        for k in range(4):
            s.drum(b + k, 0.42 if k % 2 == 0 else 0.28)
            for off, v in ((0, 0.3), (0.5, 0.17), (0.75, 0.2)):  # da - da-da, the gallop
                s.pluck(b + k + off, r + (12 if k == 3 and off else 0), 0.6, v, 0.9)
                s.brush(b + k + off, 0.035 if off else 0.05)
        for t in (r + 24, r + 27, r + 31):
            if i % 2 == 1:
                s.fiddle(b + 2.5, t, 0.4, 0.07)
                s.fiddle(b + 3, t + (1 if i % 4 == 3 else 0), 0.8, 0.08)
        if i % 4 == 0:
            s.drum(b, 0.5, 45, 0.5)
        if i >= 8:
            s.harmonica(b, r + 36 + (3 if i % 2 else 0), 2.0, 0.07)
    return s.out


def fair():
    """The Centennial: a bright two-step, fiddle and piano, everybody slightly too happy."""
    s = Song(126, 64, True, 47)
    prog = [G, G, C, C, D, D7, G, D, G, G, C, C, D, D7, G, G]
    for i, c in enumerate(prog):
        b = i * 4
        for k in (0, 2):
            s.bass(b + k, (c[0] if c[0] > 40 else c[0] + 12) + (7 if k else 0) - (12 if c[0] > 47 and k else 0), 0.9, 0.36)
            s.drum(b + k, 0.28)
            for t in c[1:4]:
                s.piano(b + k + 1, t, 0.5, 0.11)
            s.brush(b + k + 1, 0.06)
    one = [(79, .5), (78, .5), (79, .5), (83, .5), (81, 1), (79, 1), (74, .5), (76, .5), (79, .5), (76, .5), (74, 2),
           (76, .5), (79, .5), (84, .5), (83, .5), (81, 1), (79, 1), (76, .5), (79, .5), (81, .5), (79, .5), (76, 2),
           (74, .5), (78, .5), (81, .5), (78, .5), (81, 1), (84, 1), (83, .5), (81, .5), (78, .5), (76, .5), (74, 2),
           (79, .5), (83, .5), (81, .5), (78, .5), (79, 2), (None, 1), (74, 1), (76, 1), (78, 1)]
    two = [(83, 1), (83, .5), (81, .5), (79, 1), (74, 1), (79, .5), (81, .5), (83, .5), (86, .5), (83, 2),
           (84, 1), (84, .5), (83, .5), (81, 1), (76, 1), (79, .5), (81, .5), (84, .5), (81, .5), (79, 2),
           (78, .5), (81, .5), (84, .5), (81, .5), (78, 1), (74, 1), (76, .5), (78, .5), (81, .5), (78, .5), (76, 1), (74, 1),
           (79, .5), (78, .5), (79, .5), (81, .5), (83, 1), (79, 1), (79, 3), (None, 1)]
    melody(lambda t, m, d: s.fiddle(t, m, d, 0.13), one, 0)
    melody(lambda t, m, d: (s.fiddle(t, m, d, 0.11), s.piano(t, m, max(d, .6), 0.12)), two, 32)
    return s.out


def piano_rag():
    """A second tune for the saloon piano: a ragged left hand in F, the right one a little behind it."""
    s = Song(104, 64, True, 59)
    P = {"F": [41, 60, 65, 69], "C7": [36, 58, 64, 67], "Bb": [46, 58, 62, 65], "D7": [38, 60, 66, 69], "G7": [43, 59, 65, 67]}
    prog = ["F", "F", "C7", "C7", "C7", "C7", "F", "F", "Bb", "Bb", "F", "D7", "G7", "C7", "F", "F"]
    for i, name in enumerate(prog):
        c, b = P[name], i * 4
        s.piano(b, c[0], 1, 0.36)
        s.piano(b + 2, c[0] + (7 if c[0] < 43 else -5), 1, 0.32)
        for k in (1, 3):
            for t in c[1:]:
                s.piano(b + k, t, 0.6, 0.13)
    lick = [(72, .5), (74, .5), (None, .5), (77, 1), (81, .5), (77, 1)]
    run = [(79, .5), (76, 1), (72, .5), (74, .5), (76, 1), (79, .5)]
    hi = [(82, .5), (81, .5), (79, .5), (77, 1), (74, .5), (70, 1)]
    end = [(77, .5), (None, .5), (77, .5), (74, .5), (72, .5), (69, .5), (65, 1)]
    tune = [lick, [(84, .5), (81, 1), (77, .5), (72, 2)], run, [(82, .5), (79, 1), (76, .5), (72, 2)], run, [(76, .5), (79, .5), (82, 1), (84, .5), (82, .5), (79, 1)], lick, end,
            hi, [(74, .5), (77, .5), (82, 1), (81, .5), (79, .5), (77, 1)], lick, [(78, .5), (81, 1), (84, .5), (81, 2)], [(83, .5), (79, 1), (77, .5), (74, 1), (71, 1)],
            [(72, .5), (76, .5), (79, .5), (82, .5), (81, .5), (79, .5), (76, 1)], lick, end]
    for i, bar in enumerate(tune):
        assert abs(sum(d for _, d in bar) - 4) < 1e-6, i
        melody(lambda t, m, d: s.piano(t + 0.02, m, max(d, .7), 0.3), bar, i * 4)
    return s.out


def check_tuning():
    """Each instrument's pitch against the note asked for, in cents (autocorrelation peak)."""
    for midi in (45, 55, 64, 71, 76, 79, 83):
        s = Song(60, 2, False, 1)
        s.pluck(0, midi, 2, 1.0)
        xs, want = s.out[2000:8000], SR / hz(midi)
        def corr(lag):
            j = int(lag); f = lag - j
            return sum(xs[k] * (xs[k + j] * (1 - f) + xs[k + j + 1] * f) for k in range(0, 4000, 2))
        m = max(1, int(500 / want))  # several periods: a finer reading, few enough that +-40 cents stay under half a period
        best = max((want * m * 2 ** (c / 1200) for c in range(-40, 41, 2)), key=corr)
        print("TUNING", midi, round(1200 * math.log2(want * m / best), 1), "cents")


if __name__ == "__main__":
    if "--tuning" in sys.argv:
        check_tuning()
        sys.exit()
    write("music_street_day", street_day(), False)
    write("music_street_evening", street_evening(), False)
    write("music_danger", danger(), True)
    write("music_fair", fair(), True)
    write("piano_rag", piano_rag(), True)
