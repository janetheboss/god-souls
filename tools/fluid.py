"""Fire, smoke and splashes as film strips, computed: a small flow of gas (stable fluids, with vortices kept alive), looked at from the side.
  python tools/fluid.py [blast smoke flame splash nova wisp]    -> art/fx/film_<name>.png: 8 x 8 pictures of 128 px, for Spells' clouds.
R how hot (what glows), G how light falls on it, B how it is torn (a noise that moves with it), A how dense.
"""
import os, sys
import numpy as np
from scipy import ndimage as ndi
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "fx"); N = 256; Y, X = np.mgrid[0:N, 0:N].astype(np.float32); CX = X - N / 2; CY = Y - N / 2
KY, KX = np.meshgrid(np.fft.fftfreq(N), np.fft.rfftfreq(N), indexing="ij"); K2 = KX ** 2 + KY ** 2; K2[0, 0] = 1


def octaves(rng, scales, side=N):
    a = sum(w * ndi.gaussian_filter(rng.standard_normal((side, side)), s, mode="wrap") * s for s, w in scales); return ((a - a.mean()) / a.std()).astype(np.float32)

def move(a, u, v, dt): return ndi.map_coordinates(a, [Y - v * dt, X - u * dt], order=1, mode="constant", prefilter=False)

def swirls(rng, scales):
    """a flow without sources, that turns at every size: the curl of a noise. As a function of how far the noise has drifted"""
    fields = []
    for size, much in scales:
        p = octaves(rng, [(size, 1)]); u, v = np.gradient(p, axis=0) * size, -np.gradient(p, axis=1) * size; fields.append((u * much, v * much, rng.uniform(.6, 1.6)))
    def at(i, up=0.0):
        k = [(np.roll(u, (int(-i * q * 1.7 - up * i), int(i * q)), (0, 1)), np.roll(v, (int(-i * q * 1.7 - up * i), int(i * q)), (0, 1))) for u, v, q in fields]; return sum(a for a, _ in k), sum(b for _, b in k)
    return at

class Trace:
    """where every point has come from: what was there is looked up at its first place, so it folds and never blurs"""
    def __init__(s): s.x, s.y = X.copy(), Y.copy()
    def go(s, u, v, dt=1.0):
        dx, dy = s.x - X, s.y - Y; px, py = X - u * dt, Y - v * dt; c = [py, px]
        s.x = ndi.map_coordinates(dx, c, order=1, mode="nearest", prefilter=False) + px; s.y = ndi.map_coordinates(dy, c, order=1, mode="nearest", prefilter=False) + py
    def __call__(s, a, wrap=False): return ndi.map_coordinates(a, [s.y, s.x], order=1, mode="wrap" if wrap else "constant", prefilter=False)

def ramp(x, a, b): q = np.clip((x - a) / (b - a), 0, 1); return q * q * (3 - 2 * q)

def film(name, frames, wide=1.0):
    """frames: 64 of (heat, density, torn)"""
    S = 128; W = np.zeros((8 * S, 8 * S, 4), np.float32); edge = np.clip((N / 2 - np.maximum(np.abs(CX), np.abs(CY))) / 14, 0, 1)
    for i, (h, d, t) in enumerate(frames):
        a = 1 - np.exp(-np.clip(d, 0, None) * 2.2); a *= edge; thick = ndi.gaussian_filter(np.clip(d, 0, 3), 1.6); gx, gy = ndi.sobel(thick, 1), ndi.sobel(thick, 0)
        above = ndi.gaussian_filter(np.clip(d, 0, 3), 9); lit = np.clip(.52 + (gx * .55 + gy * .8) * 1.1 - .2 * (above - .5), 0, 1); rows = np.stack([np.clip(h, 0, 1), lit, np.clip(.5 + t * .22, 0, 1), np.clip(a, 0, 1)], -1)
        W[i // 8 * S:(i // 8 + 1) * S, i % 8 * S:(i % 8 + 1) * S] = rows.reshape(S, 2, S, 2, 4).mean((1, 3))
    Image.fromarray((W * 255).astype("uint8"), "RGBA").save(os.path.join(OUT, f"film_{name}.png"), optimize=True); print(name, "mean density", W[..., 3].mean().round(3), flush=True)

def billows(rng, first):
    """how high a heap of round clouds stands, seen from above: many small ones on a few great ones"""
    h = np.zeros((N, N), np.float32)
    for many, far, size in ((9, .62, .52), (34, .85, .3), (110, .98, .16)):
        for _ in range(many):
            a = rng.uniform(0, 2 * np.pi); q = first * far * np.sqrt(rng.uniform(0, 1)); c = first * size * rng.uniform(.7, 1.25); e = c * c - (CX - np.cos(a) * q) ** 2 - (CY - np.sin(a) * q) ** 2; under = np.sqrt(max(first ** 2 - q * q, 0)) * .55; h = np.maximum(h, np.where(e > 0, under + np.sqrt(np.clip(e, 0, None)), 0))
    return h / h.max()

def ball(kind, first, last, hot, seed, roll, rise):
    """a ball of gas from radius `first` to `last`; hot: how many pictures it burns"""
    r = np.random.default_rng(seed); R = np.hypot(CX, CY); lump = octaves(r, [(6, 1), (13, 1.5)]); fine = octaves(r, [(2, 1), (4, 1.3), (8, 1.2)]); tear = octaves(r, [(3, 1), (7, 1.4), (15, 1.2)]); heap = billows(r, first * 1.08); dens = np.clip(heap * 2.2, 0, 1.15)
    flow = swirls(r, [(26, .7), (13, .62), (6.5, .42), (3.5, .2)]); T = Trace(); grow = np.log(last / first); w = np.exp(-np.arange(64) / (6 if hot else 15)); w = w / w.sum() * grow
    for i in range(64):
        for q in range(2):
            u, v = flow(i + q * .5); body = np.exp(-(R / (last * 1.15)) ** 4); calm = roll * (.35 + 1.5 * np.exp(-i / 9)); T.go((CX * w[i] / 2 + u * calm) * body, (CY * w[i] / 2 + v * calm) * body - rise * min(1, i / 20))
        d, f, l, t = T(dens), T(fine, True), T(lump, True), T(tear, True); age = i / 63; gone = -.15 + 1.25 * age ** 1.35; full = ramp(d + .32 * t * min(1, age * 3) + .1, gone, gone + .42) * (d > .001)
        thick = full * (.25 + 1.5 * T(heap) + .05 * f) * (1.35 - .5 * age); heat = np.clip(1.35 - i / hot * 1.5 + .42 * f + .3 * l + .3 * np.clip(d - .5, 0, 1), 0, 1) * full if hot else d * 0
        yield heat, thick * (1 - age ** 7), t

def blast(): return ball("blast", 26, 92, 27, 4, .42, .35)      # it swells, rolls over itself, and goes out in smoke
def smoke(): return ball("smoke", 46, 96, 0, 11, .2, .3)       # a puff that opens, folds and thins

def flame():      # one lick of fire: it stretches, tears off its foot and is gone
    r = np.random.default_rng(23); fine = octaves(r, [(3, 1), (6, 1.4), (12, 1.2)]); tear = octaves(r, [(4, 1), (9, 1.4)]); foot = CY - 74; dens = np.exp(-(CX / 27) ** 2 - ((foot + 14) / 25) ** 2) * 1.5; flow = swirls(r, [(17, .6), (8.5, .5), (4.5, .3)]); T = Trace()
    for i in range(64):
        for q in range(2):
            u, v = flow(i + q * .5, 3.0); high = np.clip(-foot / 90, 0, 1.6); T.go(u * .55 * (.3 + high) + CX * .012 * (high - .55), v * .4 * (.3 + high) + np.clip(foot, -200, 6) * .021 - .35)
        d, f, t = T(dens), T(fine, True), T(tear, True); age = i / 63; gone = -.05 + 1.15 * age ** 1.2; full = ramp(d + .3 * t * min(1, age * 4), gone, gone + .4) * (d > .002); yield np.clip(1.5 - 1.5 * age + .35 * f, 0, 1) * full, full * (1.05 + .2 * f), t

def splash():      # wet: thrown out in ropes and drops, falling
    r = np.random.default_rng(37); drops = []; 
    for k in range(150): a = r.uniform(0, 2 * np.pi); s = abs(r.normal(0, 1)) + .25; drops.append([0, 6, np.cos(a) * s * 2.1, np.sin(a) * s * 1.5 - 1.3, r.uniform(1.4, 5.6) / (.6 + .5 * s), r.uniform(.5, 1)])
    P = np.array(drops)
    for i in range(64):
        im = np.zeros((N, N), np.float32); g = i * .9
        for x0, y0, vx, vy, rad, w in P:
            for b in range(6):
                q = max(g - b * .7, 0); x = x0 + vx * q * 1.0; y = y0 + vy * q + .024 * q * q; rr = rad * (1 - b * .13) * (1 - .45 * i / 63)
                xi, yi = x + N / 2, y + N / 2
                if 6 < xi < N - 7 and 6 < yi < N - 7:
                    x1, y1 = int(xi) - 6, int(yi) - 6; m = np.exp(-(((X[y1:y1 + 13, x1:x1 + 13] - xi) ** 2 + (Y[y1:y1 + 13, x1:x1 + 13] - yi) ** 2) / rr ** 2)); im[y1:y1 + 13, x1:x1 + 13] += m * w
        d = np.clip((im - .32) * 3.2, 0, 2) * (1 - (i / 63) ** 3); yield d * 0, d, im

def nova():      # a shock running over the floor, seen from above: a front of gas that rolls outward, folds into tongues and thins; its middle clears at once
    r = np.random.default_rng(51); R = np.hypot(CX, CY); A = np.arctan2(CY, CX); fine = octaves(r, [(2, 1), (4, 1.3), (8, 1.2)]); tear = octaves(r, [(4, 1), (9, 1.5), (18, 1.2)]); flow = swirls(r, [(13, .7), (7, .8), (3.5, .5)]); T = Trace(); first = 16.0; last = 112.0
    dens = np.exp(-((R - first) / 7.5) ** 2) * (1 + .3 * np.clip(tear, -1, 2)); was = first
    for i in range(64):
        now = first + (last - first) * (1 - (1 - i / 63) ** 2.3)
        for q in range(2):
            u, v = flow(i + q * .5); k = (now / was) ** .5; g = (k - 1) * np.exp(-np.clip(R - now, 0, None) / 30); near = np.exp(-((R - now) / 34) ** 2); T.go(CX * g + u * (.16 + .2 * i / 63) * near, CY * g + v * (.16 + .2 * i / 63) * near)
        was = now; d, f, t = T(dens), T(fine, True), T(tear, True); age = i / 63; gone = -.1 + 1.0 * age ** 1.5; full = ramp(d + .34 * t * min(1, age * 4) + .06, gone, gone + .45) * (d > .003)
        front = np.exp(-((R - now) / (5 + 9 * age)) ** 2); heat = np.clip(full * (1.1 - .75 * age + .3 * f) + front * (.8 - .6 * age), 0, 1) * (1 - age ** 4); yield heat, full * (.55 + .5 * d) * (1 - age ** 3) + front * .3 * (1 - age), t

def wisp():      # what is neither fire nor smoke: threads of light that wind out of one place and are drawn thin
    r = np.random.default_rng(67); R = np.hypot(CX, CY); fine = octaves(r, [(3, 1), (7, 1.4)]); flow = swirls(r, [(16, .9), (8, 1.0), (4, .5)]); T = Trace(); A = np.arctan2(CY, CX)
    dens = np.exp(-(R / 34) ** 2) * (.25 + .75 * np.clip(np.cos(A * 13 + R * .22 + 1.2 * octaves(r, [(12, 1)])), 0, 1) ** 1.5)
    for i in range(64):
        for q in range(2):
            u, v = flow(i + q * .5, .6); T.go(u * .34 + CX * .021 * np.exp(-i / 20) - CY * .02, v * .34 + CY * .021 * np.exp(-i / 20) + CX * .02 - .1)
        d, f = T(dens), T(fine, True); age = i / 63; full = ramp(d * (1 + .3 * f), .08 + .5 * age, .4 + .5 * age); yield np.clip(full * (1.15 - .5 * age) * (.7 + .3 * f), 0, 1) * (1 - age ** 5), full * (1 - age ** 3) * .9, f

for k in sys.argv[1:] or ["blast", "smoke", "flame", "splash", "nova", "wisp"]: film(k, globals()[k]())
