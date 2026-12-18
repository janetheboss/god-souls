"""Generates seamless, painterly floor/wall/glow/hazard textures for the five floors (no floor art was supplied as tiles;
palette and materials follow the Floor 1 boards + the original floor themes). Run: python tools/gen_floors.py"""
import numpy as np, os
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "floors")
N = 512
rng = np.random.default_rng(7)

def noise(sigma, size=N):
    a = ndi.gaussian_filter(rng.random((size, size)), sigma, mode="wrap")
    return (a - a.min()) / (a.max() - a.min() + 1e-9)

def fbm(size=N):
    return 0.5 * noise(48) + 0.3 * noise(16) + 0.15 * noise(5) + 0.05 * noise(1.2)

def slabs(slab, jitter=0.9, offset_rows=True):
    """Returns (brightness per slab, mortar mask 0..1, bevel light) for a slab grid tiled to N."""
    n = N // slab
    bright = np.zeros((N, N)); mortar = np.zeros((N, N)); bevel = np.zeros((N, N))
    for r in range(n):
        shift = (slab // 2) if (offset_rows and r % 2) else 0
        for c in range(n):
            x0 = (c * slab + shift) % N; y0 = r * slab
            v = 0.5 + (rng.random() - 0.5) * jitter
            for dx in range(slab):
                pass
            xs = (np.arange(slab) + x0) % N; ys = np.arange(slab) + y0
            bright[np.ix_(ys, xs)] = v
            m = np.zeros((slab, slab)); m[:3, :] = 1; m[:, :3] = 1
            mortar[np.ix_(ys, xs)] = m
            b = np.zeros((slab, slab)); b[3:6, 3:] = 1; b[3:, 3:6] = 1
            bevel[np.ix_(ys, xs)] = b - 0.8 * np.roll(np.roll(m, 1, 0), 1, 1) * 0
    return bright, mortar, bevel

def cracks(count, length, width=2):
    im = Image.new("L", (N, N), 0); d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = rng.random() * N, rng.random() * N; a = rng.random() * 6.28
        pts = [(x, y)]
        for _ in range(int(length * (0.5 + rng.random()))):
            a += (rng.random() - 0.5) * 0.9; x += np.cos(a) * 6; y += np.sin(a) * 6; pts.append((x, y))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d.line([(px + ox, py + oy) for px, py in pts], fill=255, width=width)
    return np.asarray(im) / 255.0

def ramp(t, dark, light):
    dark = np.array(dark); light = np.array(light)
    return dark[None, None, :] + (light - dark)[None, None, :] * t[..., None]

def save(arr, name, mode="RGB"):
    arr = np.clip(arr, 0, 1)
    Image.fromarray((arr * 255).astype(np.uint8), mode).save(os.path.join(OUT, name))

def floor_tex(i):
    cfg = [  # slab, dark, light, mortar, crack glow color
        dict(slab=128, dark=(0.06, 0.05, 0.065), light=(0.27, 0.21, 0.21), mortar=(0.02, 0.015, 0.02), glow=(1.0, 0.35, 0.1)),
        dict(slab=64, dark=(0.06, 0.045, 0.04), light=(0.25, 0.17, 0.13), mortar=(0.03, 0.012, 0.0), glow=(1.0, 0.45, 0.1)),   # 1 = the Eternal Forge
        dict(slab=128, dark=(0.07, 0.09, 0.06), light=(0.22, 0.26, 0.18), mortar=(0.02, 0.03, 0.02), glow=(0.6, 1.0, 0.3)),
        dict(slab=128, dark=(0.17, 0.18, 0.24), light=(0.5, 0.52, 0.62), mortar=(0.3, 0.26, 0.12), glow=(0.5, 0.7, 1.0)),
        dict(slab=256, dark=(0.03, 0.025, 0.04), light=(0.2, 0.14, 0.2), mortar=(0.0, 0.0, 0.0), glow=(1.0, 0.15, 0.25)),
        dict(slab=128, dark=(0.07, 0.05, 0.06), light=(0.26, 0.19, 0.17), mortar=(0.03, 0.02, 0.02), glow=(1.0, 0.6, 0.2)),   # 5 = hub
    ][i]
    bright, mortar, bevel = slabs(cfg["slab"])
    base = 0.3 * fbm() + 0.6 * bright + 0.1 * noise(2)
    img = ramp(base, cfg["dark"], cfg["light"])
    img += bevel[..., None] * 0.05
    m = ndi.gaussian_filter(mortar, 0.8, mode="wrap")
    img = img * (1 - m[..., None]) + np.array(cfg["mortar"])[None, None, :] * m[..., None]
    cr = cracks(10 + 4 * (i == 0 or i == 4), 22)
    crs = ndi.gaussian_filter(cr, 0.7, mode="wrap")
    img *= (1 - 0.55 * crs[..., None])
    glow = np.zeros((N, N, 3))
    if i == 0:      # red fissures in cracks
        glow = ndi.gaussian_filter(cracks(7, 26, 2), 1.5, mode="wrap")[..., None] * np.array(cfg["glow"])
        glow += ndi.gaussian_filter(cracks(7, 26, 2), 7, mode="wrap")[..., None] * np.array(cfg["glow"]) * 0.6
    elif i == 1:    # thin ember seams + soot (same noise draws as before, so the other floors keep their exact output)
        c = np.abs(noise(10) - 0.5) < 0.012
        glow = ndi.gaussian_filter(c.astype(float), 1.2, mode="wrap")[..., None] * np.array(cfg["glow"]) * 0.3
        img = img * (0.75 + 0.25 * ndi.gaussian_filter(noise(30), 3)[..., None])
    elif i == 2:    # moss + grass specks
        moss = np.clip((noise(22) - 0.52) * 4, 0, 1) * (0.6 + 0.4 * noise(3))
        img = img * (1 - moss[..., None] * 0.8) + moss[..., None] * 0.8 * np.array([0.12, 0.3, 0.1]) * (0.6 + noise(2)[..., None])
        glow = ndi.gaussian_filter((noise(2) > 0.93).astype(float), 1.2, mode="wrap")[..., None] * np.array(cfg["glow"]) * 0.5
    elif i == 3:    # gold inlay on mortar + blue veins
        glow = ndi.gaussian_filter(mortar, 1.2, mode="wrap")[..., None] * np.array([0.9, 0.75, 0.3]) * 0.35
        img += ndi.gaussian_filter(cracks(6, 30, 1), 1.0, mode="wrap")[..., None] * np.array([0.1, 0.15, 0.3])
    else:           # crimson/gold veins
        glow = ndi.gaussian_filter(cracks(9, 28, 2), 1.4, mode="wrap")[..., None] * np.array(cfg["glow"])
        glow += ndi.gaussian_filter(cracks(5, 20, 1), 1.0, mode="wrap")[..., None] * np.array([1.0, 0.75, 0.25]) * 0.7
    save(img, f"floor_{i}.png")
    save(glow, f"glow_{i}.png")

def wall_tex(i):
    cols = [((0.07, 0.06, 0.07), (0.2, 0.17, 0.18)), ((0.07, 0.05, 0.045), (0.22, 0.15, 0.12)), ((0.08, 0.09, 0.06), (0.2, 0.24, 0.16)),
            ((0.17, 0.18, 0.24), (0.42, 0.44, 0.54)), ((0.04, 0.03, 0.05), (0.14, 0.1, 0.15)), ((0.08, 0.06, 0.07), (0.24, 0.18, 0.18))][i]
    bright, mortar, bevel = slabs(64, 0.6)
    base = 0.5 * fbm() + 0.4 * bright + 0.1 * noise(1.5)
    img = ramp(base, *cols) * 0.8
    m = ndi.gaussian_filter(mortar, 0.7, mode="wrap")
    img = img * (1 - m[..., None] * 0.85) + bevel[..., None] * 0.04
    save(img, f"wall_{i}.png")

def hazard_tex(name, kind):
    n = fbm()
    if kind == "lava":
        t = np.clip((n - 0.35) * 2.2, 0, 1); img = ramp(t, (0.12, 0.02, 0.01), (1.0, 0.55, 0.12))
        crust = (noise(6) > 0.58).astype(float); crust = ndi.gaussian_filter(crust, 1.2, mode="wrap")
        img = img * (1 - crust[..., None] * 0.8) + crust[..., None] * 0.04
    elif kind == "water":
        c = np.abs(noise(9) - 0.5) < 0.04; c = ndi.gaussian_filter(c.astype(float), 1.5, mode="wrap")
        img = ramp(n, (0.12, 0.04, 0.02), (0.42, 0.17, 0.06)) + c[..., None] * np.array([0.7, 0.35, 0.08])   # floor 2 hazard: molten slag
    elif kind == "thorns":
        v = cracks(18, 20, 3); v = ndi.gaussian_filter(v, 0.8, mode="wrap")
        img = ramp(n * 0.6, (0.04, 0.09, 0.03), (0.16, 0.3, 0.08)) * (1 - v[..., None] * 0.6) + v[..., None] * np.array([0.35, 0.55, 0.12]) * 0.8
        sp = (noise(1.5) > 0.9).astype(float); img += sp[..., None] * np.array([0.5, 0.45, 0.35])
    elif kind == "storm":
        b, mo, bev = slabs(64, 0.3, False)
        img = ramp(0.5 * n + 0.4 * b, (0.08, 0.1, 0.22), (0.3, 0.42, 0.75))
        arcs = ndi.gaussian_filter(cracks(10, 14, 2), 1.0, mode="wrap")
        img = img * (1 - mo[..., None] * 0.7) + arcs[..., None] * np.array([0.8, 0.9, 1.0])
    else:
        sw = np.sin(noise(40) * 14.0) * 0.5 + 0.5
        img = ramp(0.6 * sw + 0.4 * n, (0.03, 0.0, 0.07), (0.45, 0.1, 0.7))
        img += ndi.gaussian_filter((noise(2) > 0.94).astype(float), 1, mode="wrap")[..., None] * np.array([0.9, 0.5, 1.0])
    save(img, name)

def vignette():
    W, H = 1280, 720
    y, x = np.mgrid[0:H, 0:W]
    d = np.sqrt(((x - W / 2) / (W / 2)) ** 2 + ((y - H / 2) / (H / 2)) ** 2)
    a = np.clip((d - 0.55) / 0.75, 0, 1) ** 1.6 * 0.85
    arr = np.zeros((H, W, 4)); arr[..., 3] = a
    save(arr, "vignette.png", "RGBA")

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i in range(5):
        floor_tex(i); wall_tex(i)
    for n, k in [("hz_0.png", "lava"), ("hz_1.png", "water"), ("hz_2.png", "thorns"), ("hz_3.png", "storm"), ("hz_4.png", "void")]:
        hazard_tex(n, k)
    vignette()
    floor_tex(5); wall_tex(5)   # hub (generated last so floors 0-4 keep their exact output)
    # preview strip
    ims = [Image.open(os.path.join(OUT, f"floor_{i}.png")).resize((256, 256)) for i in range(5)]
    ims += [Image.open(os.path.join(OUT, f"hz_{i}.png")).resize((256, 256)) for i in range(5)]
    strip = Image.new("RGB", (256 * 5, 512))
    for k, im in enumerate(ims): strip.paste(im, ((k % 5) * 256, (k // 5) * 256))
    os.makedirs(os.path.join(os.path.dirname(__file__), "_review"), exist_ok=True); strip.save(os.path.join(os.path.dirname(__file__), "_review", "floors.png"))
    print("done")
