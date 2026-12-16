"""Tiny pixel-art renderer: layered shape 'parts' get light-from-upper-left banded shading, bayer dither, dark part edges and
an outer outline, so generated creatures read as dark painterly pixel art like the hero sprites."""
import math, numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

W, H, G, CX = 160, 150, 140, 80
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
rng = np.random.default_rng(3)

def hexc(h): h = h.lstrip("#"); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)

def ramp(base, bright=1.0):
    b = hexc(base) if isinstance(base, str) else np.array(base, float)
    f = [0.22, 0.48, 0.78, 1.0, 1.32]
    out = []
    for i, k in enumerate(f):
        c = b * k * bright
        c = c * (1 - 0.18 * (1 - i / 4)) + np.array([12, 8, 40]) * 0.18 * (1 - i / 4)   # cool shadows
        c = c * (1 - 0.15 * (i / 4)) + np.array([255, 235, 190]) * 0.15 * (i / 4)         # warm lights
        out.append(np.clip(c, 0, 255))
    return out

def _img(): return Image.new("L", (W, H), 0)
def poly(pts): i = _img(); ImageDraw.Draw(i).polygon([tuple(p) for p in pts], fill=255); return np.array(i) > 0
def ell(cx, cy, rx, ry): i = _img(); ImageDraw.Draw(i).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=255); return np.array(i) > 0
def line(a, b, w):
    i = _img(); d = ImageDraw.Draw(i); d.line([tuple(a), tuple(b)], fill=255, width=max(1, int(round(w))))
    r = w / 2.0
    if w >= 3:
        for p in (a, b): d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)
    return np.array(i) > 0
def limb(a, b, w0, w1):
    a = np.array(a, float); b = np.array(b, float); d = b - a; n = np.linalg.norm(d) + 1e-6; p = np.array([-d[1], d[0]]) / n
    m = poly([a + p * w0 / 2, b + p * w1 / 2, b - p * w1 / 2, a - p * w0 / 2])
    return m | ell(a[0], a[1], w0 / 2, w0 / 2) | ell(b[0], b[1], w1 / 2, w1 / 2)
def curve(pts, w):
    m = np.zeros((H, W), bool)
    for a, b in zip(pts[:-1], pts[1:]): m |= line(a, b, w)
    return m
def arcmask(c, r, a0, a1, w, n=24):
    return curve([(c[0] + math.cos(a0 + (a1 - a0) * i / n) * r, c[1] + math.sin(a0 + (a1 - a0) * i / n) * r) for i in range(n + 1)], w)

class Canvas:
    def __init__(self): self.parts = []
    def add(self, m, rp, emit=False, ol=True, noise=0.10, bias=0.0):
        if m.any(): self.parts.append((m, rp, emit, ol, noise, bias))
    def render(self):
        rgb = np.zeros((H, W, 3)); alpha = np.zeros((H, W), bool)
        yy = np.arange(H)[:, None] * np.ones((1, W))
        for m, rp, emit, ol, noise, bias in self.parts:
            area = m.sum(); s = float(np.clip(math.sqrt(area) / 6, 1.2, 5))
            f = ndi.gaussian_filter(m.astype(float), s); gy, gx = np.gradient(f)
            mag = np.sqrt(gx ** 2 + gy ** 2); sc = mag[m].max() + 1e-6
            lit = (gx * 0.55 + gy * 0.83) / sc   # >0 on edges facing the upper-left light
            ys = np.where(m)[0]; y0, y1 = ys.min(), ys.max() + 1
            vb = np.clip(1 - 2 * (yy - y0) / max(y1 - y0, 1), -1, 1)
            val = 2.3 + 1.7 * lit + 0.7 * vb + bias * 4
            idx = np.floor(val + (BAYER[np.arange(H)[:, None] % 4, np.arange(W)[None, :] % 4] - 0.5) * 0.7 + 0.5)
            if noise: idx = idx + ((rng.random((H, W)) < noise) * rng.choice([-1, 1], (H, W)))
            idx = np.clip(idx, 0, 4).astype(int)
            if ol: idx[m & ~ndi.binary_erosion(m)] = 0
            if emit:
                dt = ndi.distance_transform_edt(m); idx = np.where(dt > 1.5, 4, np.where(dt > 0.5, 3, 2))
            pal = np.array(rp)
            rgb[m] = pal[idx][m]; alpha |= m
        dil = ndi.binary_dilation(alpha, structure=np.ones((3, 3)))
        out = np.zeros((H, W, 4), np.uint8)
        out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8); out[alpha, 3] = 255
        o = dil & ~alpha; out[o] = (7, 4, 9, 255)
        return Image.fromarray(out, "RGBA")
