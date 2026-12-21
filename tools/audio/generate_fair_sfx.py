"""Slice 8 (the Great Fair) sounds: splash, crash, cheer. Pure standard library, synthesized here (license-free).
Separate from generate_sfx.py so rerunning it never touches the other (some owner-imported) sounds.
Run: python tools/audio/generate_fair_sfx.py assets/audio
"""
import math, os, random, struct, sys, wave

SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
rnd = random.Random(1876)


def write(name, samples):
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


def splash():
    """A big body of water meeting a locomotive: a low plop, then a hissing spray and drips."""
    n = int(SR * 1.6)
    spray = lowpass([rnd.uniform(-1, 1) for _ in range(n)], 0.35)
    out = []
    for i in range(n):
        t = i / SR
        plop = math.sin(2 * math.pi * (180 - 120 * min(1, t / 0.12)) * t) * math.exp(-t / 0.09)
        out.append(0.9 * plop + 0.6 * spray[i] * math.exp(-t / 0.45) * min(1, t / 0.03))
    for _ in range(14):  # drips
        s = rnd.randrange(int(SR * 0.5), n - 2000)
        f = rnd.uniform(700, 1300)
        for i in range(1500):
            out[s + i] += 0.25 * math.sin(2 * math.pi * (f + i * 0.3) * i / SR) * math.exp(-i / 260)
    return out


def crash():
    """Wood and tin and cake: a thump, a rattle of planks, a tin can bouncing off."""
    n = int(SR * 1.4)
    noise = lowpass([rnd.uniform(-1, 1) for _ in range(n)], 0.2)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        out[i] = math.sin(2 * math.pi * 62 * t) * math.exp(-t / 0.18) + 0.7 * noise[i] * math.exp(-t / 0.25)
    for k in range(7):  # planks
        s = int(SR * (0.08 + k * 0.09 + rnd.uniform(0, 0.04)))
        f = rnd.uniform(160, 320)
        for i in range(min(3000, n - s)):
            out[s + i] += 0.45 * math.sin(2 * math.pi * f * i / SR) * math.exp(-i / 500)
    for k in range(4):  # the tin can
        s = int(SR * (0.7 + k * 0.14))
        for i in range(min(1200, n - s)):
            out[s + i] += 0.3 * (1 - 0.6 * k / 4) * math.sin(2 * math.pi * 1450 * i / SR) * math.exp(-i / 180)
    return out


def cheer():
    """The town cheering: many short rising 'hey!' voices over a crowd roar."""
    n = int(SR * 2.4)
    roar = lowpass([rnd.uniform(-1, 1) for _ in range(n)], 0.08)
    out = [roar[i] * 0.5 * math.sin(math.pi * i / n) for i in range(n)]
    for _ in range(36):
        s = rnd.randrange(0, n - SR // 3)
        f0 = rnd.uniform(170, 330)
        ln = rnd.randint(SR // 8, SR // 4)
        ph = 0.0
        for i in range(ln):
            ph += 2 * math.pi * (f0 * (1 + 0.35 * i / ln)) / SR
            v = math.sin(ph) + 0.4 * math.sin(2 * ph) + 0.2 * math.sin(3 * ph)
            out[s + i] += 0.22 * v * math.sin(math.pi * i / ln)
    return lowpass(out, 0.45)


write("splash", splash())
write("crash", crash())
write("cheer", cheer())
