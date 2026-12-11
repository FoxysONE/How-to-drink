"""Ambience and gameplay sounds (second batch): footsteps by surface, night/day ambience, train, bells,
glass, liquids, animals. Pure standard library, original synthesis. Run:
python tools/audio/generate_ambience.py assets/audio"""
import math, os, random, struct, sys, wave

SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(7)
TAU = 2 * math.pi


def write(name, samples, gain=0.9):
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * gain / peak)) * 32767)) for s in samples))
    print("WROTE", name, round(len(samples) / SR, 2), "s")


def lowpass(xs, k):
    y, out = 0.0, []
    for x in xs:
        y += k * (x - y)
        out.append(y)
    return out


def highpass(xs, k):
    lp = lowpass(xs, k)
    return [x - l for x, l in zip(xs, lp)]


def noise(n):
    return [rnd.uniform(-1, 1) for _ in range(n)]


def exp_env(i, attack, decay):
    t = i / SR
    return min(1.0, t / attack) * math.exp(-t / decay)


def loopify(out, fade_s=0.08):
    n, fade = len(out), int(SR * fade_s)
    for i in range(fade):
        a = i / fade
        out[i] = out[i] * a + out[n - fade + i] * (1 - a)
    return out[: n - fade]


def step_wood(seed):
    r = random.Random(seed)
    n = int(SR * 0.22)
    body = lowpass([r.uniform(-1, 1) for _ in range(n)], 0.2)
    f = r.uniform(110, 150)
    return [(body[i] * 0.5 + 0.9 * math.sin(TAU * f * i / SR) * math.exp(-i / SR / 0.04)) * exp_env(i, 0.002, 0.05) for i in range(n)]


def step_sand(seed):
    r = random.Random(seed)
    n = int(SR * 0.28)
    hiss = highpass([r.uniform(-1, 1) for _ in range(n)], 0.3)
    thud = [0.5 * math.sin(TAU * 70 * i / SR) * math.exp(-i / SR / 0.03) for i in range(n)]
    return [hiss[i] * 0.5 * exp_env(i, 0.01, 0.07) + thud[i] for i in range(n)]


def crickets(dur=8.0):
    n = int(SR * dur)
    out = [0.0] * n
    for voice in range(5):
        f = rnd.uniform(3900, 4700)
        rate = rnd.choice([6, 7, 8, 9]) * 1.0
        off = rnd.random()
        for i in range(n):
            t = i / SR
            gate = 1.0 if ((t * rate / 4 + off) % 1.0) < 0.55 else 0.0  # chirp groups
            pulse = max(0.0, math.sin(TAU * rate * t + off * 5)) ** 2
            out[i] += 0.2 * gate * pulse * math.sin(TAU * f * t)
    wind = lowpass(noise(n), 0.01)
    return loopify([o + 0.5 * w for o, w in zip(out, wind)])


def birds(dur=8.0):
    n = int(SR * dur)
    out = [0.0] * n
    for _ in range(14):
        start = rnd.randrange(0, n - SR)
        f0 = rnd.uniform(2200, 3600)
        ln = rnd.randint(SR // 10, SR // 3)
        sweep = rnd.uniform(-900, 1400)
        ph = 0.0
        for i in range(ln):
            f = f0 + sweep * i / ln + 220 * math.sin(i / 90)
            ph += TAU * f / SR
            out[start + i] += 0.35 * math.sin(ph) * math.sin(math.pi * i / ln) ** 2
    wind = lowpass(noise(n), 0.015)
    return loopify([o + 0.3 * w for o, w in zip(out, wind)])


def whistle():
    n = int(SR * 1.9)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        f = 540 + 18 * math.sin(TAU * 5 * t) + (60 if 0.9 < t < 1.9 else 0)
        ph += TAU * f / SR
        a = min(1.0, t / 0.08) * (1.0 if t < 0.75 else (0.0 if t < 0.9 else 1.0)) * min(1.0, (1.9 - t) / 0.3)
        out.append(a * (math.sin(ph) + 0.5 * math.sin(2 * ph) + 0.25 * math.sin(3.01 * ph) + 0.08 * rnd.uniform(-1, 1)))
    return out


def chug():
    dur = 2.0
    n = int(SR * dur)
    out = [0.0] * n
    for k in range(8):  # 4 beats per second, two pistons
        s = int(k * n / 8)
        ln = int(SR * 0.22)
        body = lowpass(noise(ln), 0.12)
        for i in range(min(ln, n - s)):
            out[s + i] += (0.9 if k % 2 == 0 else 0.6) * body[i] * math.exp(-i / SR / 0.05)
    return loopify(out, 0.03)


def bell(base=392, dur=3.4):
    n = int(SR * dur)
    parts = [(1, 1.0, 1.8), (2.0, 0.6, 1.2), (2.76, 0.5, 0.9), (4.07, 0.3, 0.6), (5.4, 0.2, 0.4)]
    return [sum(a * math.sin(TAU * base * m * i / SR) * math.exp(-i / SR / d) for m, a, d in parts) * min(1.0, i / SR / 0.002) for i in range(n)]


def shop_bell():
    n = int(SR * 0.9)
    return [(math.sin(TAU * 2637 * i / SR) + 0.6 * math.sin(TAU * 3951 * i / SR)) * exp_env(i, 0.001, 0.18) for i in range(n)]


def glass_clink():
    n = int(SR * 0.45)
    return [(math.sin(TAU * 3100 * i / SR) + 0.7 * math.sin(TAU * 4720 * i / SR) + 0.4 * math.sin(TAU * 6240 * i / SR)) * exp_env(i, 0.0008, 0.07) for i in range(n)]


def pour():
    n = int(SR * 1.4)
    base = highpass(noise(n), 0.15)
    out = []
    for i in range(n):
        t = i / SR
        glug = 0.5 + 0.5 * math.sin(TAU * (9 + 5 * t) * t)
        rise = 0.6 + 0.4 * t / 1.4
        out.append(base[i] * (0.3 + 0.7 * glug) * math.sin(math.pi * min(1.0, t / 1.4)) ** 0.5 * rise)
    return lowpass(out, 0.5)


def cork():
    n = int(SR * 0.25)
    return [math.sin(TAU * (260 + 900 * math.exp(-i / SR / 0.02)) * i / SR) * exp_env(i, 0.001, 0.045) + 0.3 * rnd.uniform(-1, 1) * exp_env(i, 0.001, 0.01) for i in range(n)]


def thud():
    n = int(SR * 0.35)
    return [(math.sin(TAU * 62 * i / SR) + 0.5 * rnd.uniform(-1, 1) * math.exp(-i / SR / 0.012)) * exp_env(i, 0.002, 0.09) for i in range(n)]


def gunshot():
    """Revolver shot: hard crack, low boom, long desert echo (two quieter repeats)."""
    n = int(SR * 2.2)
    crack = highpass(noise(n), 0.5)
    body = lowpass(noise(n), 0.08)
    out = [crack[i] * exp_env(i, 0.0005, 0.012) + body[i] * 2.2 * exp_env(i, 0.001, 0.12)
           + 0.9 * math.sin(TAU * (55 + 40 * math.exp(-i / SR / 0.05)) * i / SR) * exp_env(i, 0.001, 0.18) for i in range(n)]
    for delay, g in ((0.42, 0.28), (0.95, 0.12)):  # echo off the street fronts
        d = int(SR * delay)
        echo = lowpass(out[: n - d], 0.15)
        for i, v in enumerate(echo):
            out[i + d] += v * g
    return out


def paper():
    n = int(SR * 0.5)
    h = highpass(noise(n), 0.2)
    return [h[i] * (0.5 + 0.5 * math.sin(i / 25)) * math.sin(math.pi * i / n) for i in range(n)]


def glide(f0, f1, dur, vib=0.0, harm=(1, 0.5, 0.3), shape=2.0):
    n = int(SR * dur)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t + vib * math.sin(TAU * 7 * i / SR)
        ph += TAU * f / SR
        out.append(sum(a * math.sin((k + 1) * ph) for k, a in enumerate(harm)) * math.sin(math.pi * t) ** (1 / shape))
    return out


def bark():
    s = glide(420, 220, 0.16, harm=(1, 0.8, 0.6, 0.4))
    n = len(s)
    return [s[i] * math.exp(-i / SR / 0.07) + 0.2 * rnd.uniform(-1, 1) * math.exp(-i / SR / 0.03) for i in range(n)] + [0.0] * int(SR * 0.05)


def cluck():
    out = []
    for f in (780, 640, 700):
        out += [x * 0.8 for x in glide(f, f * 0.8, 0.07, harm=(1, 0.5, 0.2))] + [0.0] * int(SR * 0.04)
    return out


def moo():
    return glide(130, 95, 1.3, vib=6, harm=(1, 0.7, 0.5, 0.3))


def meow():
    return glide(520, 880, 0.5, vib=14, harm=(1, 0.5, 0.2)) 


def bray():
    """Donkey hee-haw: alternating high inhale / low exhale, buzzy harmonics."""
    out = []
    for k in range(3):
        out += glide(820, 760, 0.22, vib=18, harm=(1, 0.9, 0.7, 0.5, 0.3))
        out += glide(260, 220, 0.34, vib=10, harm=(1, 0.9, 0.8, 0.6, 0.4))
    return out


def crow():
    """Rooster: short pickup, long rising-falling call."""
    return glide(600, 700, 0.12, harm=(1, 0.6, 0.3)) + [0.0] * int(SR * 0.04) + glide(720, 900, 0.25, vib=20, harm=(1, 0.6, 0.3)) \
        + glide(900, 560, 0.55, vib=25, harm=(1, 0.6, 0.3))


def wind_night():
    return loopify(lowpass(noise(int(SR * 8)), 0.012))


def gust():
    n = int(SR * 2.4)
    base = lowpass(noise(n), 0.03)
    return [base[i] * math.sin(math.pi * i / n) ** 2 for i in range(n)]


for i in (1, 2, 3):
    write("step_wood_%d" % i, step_wood(i))
    write("step_sand_%d" % i, step_sand(i))
write("cricket_loop", crickets(), 0.5)
write("birds_loop", birds(), 0.6)
write("train_whistle", whistle(), 0.7)
write("train_chug_loop", chug(), 0.8)
write("church_bell", bell(), 0.7)
write("shop_bell", shop_bell(), 0.6)
write("glass_clink", glass_clink(), 0.6)
write("pour", pour(), 0.7)
write("cork_pop", cork(), 0.7)
write("thud", thud(), 0.8)
write("paper", paper(), 0.5)
write("dog_bark", bark(), 0.6)
write("chicken_cluck", cluck(), 0.5)
write("cow_moo", moo(), 0.6)
write("cat_meow", meow(), 0.4)
write("donkey_bray", bray(), 0.5)
write("rooster_crow", crow(), 0.45)
write("night_wind_loop", wind_night(), 0.5)
write("wind_gust", gust(), 0.6)
write("gunshot", gunshot(), 0.95)  # last: it draws from rnd, earlier sounds stay identical
