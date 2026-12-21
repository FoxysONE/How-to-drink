"""Saloon wallpaper texture (owner playtest 2026-12-13: "put wallpaper in the saloon").
Pure standard library. Run: python tools/textures/generate_wallpaper.py assets/textures
Writes wallpaper.png: a 256 x 256 seamless tile, burgundy paper with darker pin stripes and an ochre
diamond-and-dot motif on a half-drop repeat, with a faint paper grain. Used by SaloonWorld._build_saloon
above the wainscot (Visuals.textured("wallpaper", ...)).
"""
import math, os, random, struct, sys, zlib

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/textures"
N = 256
BASE = (122, 42, 36)      # burgundy
STRIPE = (98, 30, 28)     # darker pin stripe
MOTIF = (196, 150, 82)    # dull gold ochre
MOTIF_DARK = (150, 104, 56)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def motif(u, v):
    """Coverage 0..1 of the motif at (u, v) in a unit cell centred on (0.5, 0.5)."""
    dx, dy = abs(u - 0.5), abs(v - 0.5)
    d = dx / 0.22 + dy / 0.34                 # diamond outline
    ring = max(0.0, 1.0 - abs(d - 1.0) / 0.09)
    dot = max(0.0, 1.0 - math.hypot(dx, dy) / 0.07)
    petal = 0.0
    for sx in (-1, 1):                         # two small leaves either side of the diamond
        px, py = u - (0.5 + sx * 0.32), v - 0.5
        e = (px / 0.06) ** 2 + (py / 0.11) ** 2
        petal = max(petal, max(0.0, 1.0 - e))
    return min(1.0, ring * 1.4), min(1.0, dot * 2.0 + petal * 1.5)


def main():
    rnd = random.Random(1881)
    grain = [[rnd.uniform(-1, 1) for _ in range(N)] for _ in range(N)]
    rows = []
    cell = N // 2                               # two motifs across, half-drop
    for y in range(N):
        row = bytearray([0])
        for x in range(N):
            c = BASE
            sx = x % (N // 4)
            if sx < 2 or sx == N // 8:          # pin stripes
                c = STRIPE
            col = x // cell
            v = ((y + (cell // 2 if col % 2 else 0)) % cell) / cell
            u = (x % cell) / cell
            ring, fill = motif(u, v)
            c = mix(c, MOTIF_DARK, fill * 0.9)
            c = mix(c, MOTIF, ring * 0.85)
            g = grain[y][x] * 5 + grain[(y * 7) % N][(x * 3) % N] * 3
            row += bytes(max(0, min(255, int(ch + g))) for ch in c)
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "wallpaper.png")
    with open(path, "wb") as f:
        f.write(png)
    print("WROTE", path)


main()
