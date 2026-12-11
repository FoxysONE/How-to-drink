"""Converts the owner's recordings (assets/sound/, see SOUND.md there) into game sounds in assets/audio/.
Pure standard library: reads WAV (PCM 16/24/32 bit or float) and AIFF, writes 16-bit WAV.
The footstep recording is cut into single boot steps (boot_1.wav ...). Run:
python tools/audio/import_owner_sounds.py [project root]"""
import math, os, struct, sys, wave

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
SRC = os.path.join(ROOT, "assets", "sound")
OUT = os.path.join(ROOT, "assets", "audio")


def _chunks(data, start, big):
    i = start
    while i + 8 <= len(data):
        cid, size = data[i:i + 4], struct.unpack(">I" if big else "<I", data[i + 4:i + 8])[0]
        yield cid, data[i + 8:i + 8 + size]
        i += 8 + size + (size & 1)


def _ieee_ext(b):  # AIFF sample rate: 80-bit extended float
    exp, mant = struct.unpack(">HQ", b)
    return mant * 2.0 ** ((exp & 0x7FFF) - 16383 - 63)


def read(path):
    """-> (rate, channels as lists of floats in -1..1)"""
    data = open(path, "rb").read()
    big = data[:4] == b"FORM"
    fmt = ch = bits = rate = None
    raw = b""
    for cid, body in _chunks(data, 12, big):
        if cid == b"fmt ":
            fmt, ch, rate, _, _, bits = struct.unpack("<HHIIHH", body[:16])
            if fmt == 0xFFFE:  # WAVE_FORMAT_EXTENSIBLE: real format in the sub-format GUID
                fmt = struct.unpack("<H", body[24:26])[0]
        elif cid == b"COMM":
            ch, _, bits = struct.unpack(">hIh", body[:8])
            rate, fmt = _ieee_ext(body[8:18]), 1
        elif cid == b"data":
            raw = body
        elif cid == b"SSND":
            raw = body[8 + struct.unpack(">I", body[:4])[0]:]
    assert fmt in (1, 3) and bits in (16, 24, 32), (path, fmt, bits)
    w = bits // 8
    n = len(raw) // (w * ch)
    end = ">" if big else "<"
    if fmt == 3:
        vals = struct.unpack(end + "%df" % (n * ch), raw[:n * ch * 4])
    elif bits == 16:
        vals = [v / 32768 for v in struct.unpack(end + "%dh" % (n * ch), raw[:n * ch * 2])]
    elif bits == 32:
        vals = [v / 2147483648 for v in struct.unpack(end + "%di" % (n * ch), raw[:n * ch * 4])]
    else:
        b = raw[:n * ch * 3]
        order = "big" if big else "little"
        vals = [int.from_bytes(b[i:i + 3], order, signed=True) / 8388608 for i in range(0, len(b), 3)]
    return int(rate), [list(vals[c::ch]) for c in range(ch)]


def write(name, rate, chans, peak=0.9):
    m = max(1e-6, max(abs(v) for c in chans for v in c))
    k = peak / m
    frames = bytearray()
    for i in range(len(chans[0])):
        for c in chans:
            frames += struct.pack("<h", int(max(-1.0, min(1.0, c[i] * k)) * 32767))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(len(chans))
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes(bytes(frames))
    print("WROTE", name, round(len(chans[0]) / rate, 2), "s", len(chans), "ch", rate, "Hz")


def mono(chans):
    return [[sum(v) / len(chans) for v in zip(*chans)]]


def halve(rate, chans):
    """96 kHz -> 48 kHz (average pairs: a cheap anti-alias filter is enough for a whoosh)."""
    return rate // 2, [[(c[i] + c[i + 1]) / 2 for i in range(0, len(c) - 1, 2)] for c in chans]


def steps(rate, x, count=6):
    """Cut single footsteps: onsets where the 10 ms energy jumps, each step kept 0.32 s with a short fade."""
    win = rate // 100
    env = [math.sqrt(sum(v * v for v in x[i:i + win]) / win) for i in range(0, len(x) - win, win)]
    floor = sorted(env)[len(env) // 2]
    loud = sorted(env)[int(len(env) * 0.97)]
    th = floor + (loud - floor) * 0.35
    hits, last = [], -100
    for j in range(1, len(env)):
        if env[j] > th and env[j - 1] <= th and j - last > 25:
            hits.append(j)
            last = j
    hits.sort(key=lambda j: -max(env[j:j + 8]))  # the clearest steps first
    out, n, fade = [], int(rate * 0.32), int(rate * 0.06)
    for j in sorted(hits[:count]):
        s = max(0, j * win - win)
        seg = x[s:s + n]
        out.append([v * min(1.0, (len(seg) - i) / fade) for i, v in enumerate(seg)])
    return out


os.makedirs(OUT, exist_ok=True)
# name in assets/audio: (source file in assets/sound, mono?)
FILES = {
    "music_lonely_cowboy": ("237789__pearcewilsonking__lonely-cowboy.wav", False),
    "music_duel": ("401192__rodeoclash__cowboy-spy-loop.wav", False),
    "music_intro": ("651670__code_box__desert-snake.wav", False),
    "voice_best_shot": ("690307__paulorrdotcom__best-shot.wav", True),
    "gun_unholster": ("415304__nioczkus__police-357-pistol-unholster.aiff", True),
    "lasso": ("719638__zapsplatcom__lasso-rope-being-spun-spinning-through-air-then-throw.wav", True),
}
for name, (src, to_mono) in FILES.items():
    rate, chans = read(os.path.join(SRC, src))
    if rate > 48000:
        rate, chans = halve(rate, chans)
    write(name, rate, mono(chans) if to_mono else chans)
rate, chans = read(os.path.join(SRC, "852321__soundandmelodies__fl-footstepsbootcowboywoodstairs.wav"))
for i, s in enumerate(steps(rate, mono(chans)[0])):
    write("boot_%d" % (i + 1), rate, [s], 0.8)
