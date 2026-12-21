"""Ultra detail maps (Visuals.detail): tileable grey grain multiplied over the flat palette colours and turned into
normal maps in game. assets/textures/detail_wood.png (long horizontal fibres) and detail_rock.png (pitted, vertical
runs). Run: python tools/textures/make_detail.py"""
import os
import numpy as np
from PIL import Image

N = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures")


def noise(rng, sx, sy):
    """Tileable gaussian-filtered noise, feature size sx x sy pixels, normalised to 0..1."""
    f = np.fft.fft2(rng.standard_normal((N, N)))
    y, x = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
    g = np.real(np.fft.ifft2(f * np.exp(-2 * (np.pi ** 2) * ((x * sx) ** 2 + (y * sy) ** 2))))
    lo, hi = np.percentile(g, [1, 99])
    return np.clip((g - lo) / (hi - lo), 0, 1)


def save(name, a, lo, hi):
    a = (a - a.min()) / (a.max() - a.min())
    Image.fromarray(np.uint8(255 * (lo + (hi - lo) * a)), "L").save(os.path.join(OUT, name))


r = np.random.default_rng(7)
warp = noise(r, 60, 14)
fibre = 0.5 + 0.5 * np.sin(2 * np.pi * (np.linspace(0, 12, N, endpoint=False)[:, None] + 1.6 * warp))
cracks = 1 - np.clip((noise(r, 40, 1.2) - 0.8) * 5, 0, 1)
save("detail_wood.png", 0.35 * fibre + 0.45 * noise(r, 28, 1.4) + 0.2 * noise(r, 8, 3) + 0.5 * cracks, 0.7, 1.0)
ridge = 1 - np.abs(2 * noise(r, 9, 34) - 1)
save("detail_rock.png", 0.5 * ridge + 0.3 * noise(r, 5, 9) + 0.2 * noise(r, 1.5, 2), 0.66, 1.0)
