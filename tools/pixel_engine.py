"""Pixel-art renderer: layered shape 'parts' (drawn in 1x units, rendered at K x) get upper-left banded shading with dither,
material textures (cloth folds, brushed metal, rough), rim light, contact shadow between parts, emissive glow bleed,
dark part edges and an outer outline - so generated creatures read as dark painterly pixel art like the hero sprites."""
import math, numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

import os
W, H, G, CX = (320, 300, 290, 160) if os.environ.get("PE_BIG") else (160, 150, 140, 80)   # logical (1x) canvas; G = ground line (PE_BIG=1 for bosses)
K = int(os.environ.get("PE_K", 2))   # render scale (PE_K=4 for the 2x re-bake; runtime reads it from ART_SCALE)
SW, SH = W * K, H * K
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
rng = np.random.default_rng(3)
LV = 7                               # shade levels

def hexc(h): h = h.lstrip("#"); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)

def ramp(base, bright=1.0):
    b = hexc(base) if isinstance(base, str) else np.array(base, float)
    b = b * 0.82 * np.array([1.04, 1.0, 0.94])   # hero palette: darker, slightly warm
    f = [0.09, 0.2, 0.4, 0.66, 0.96, 1.4, 1.9]
    out = []
    for i, k in enumerate(f):
        t = i / (LV - 1)
        c = b * k * bright
        c = c * (1 - 0.2 * (1 - t)) + np.array([14, 8, 46]) * 0.2 * (1 - t)      # cool shadows
        c = c * (1 - 0.2 * t) + np.array([255, 232, 180]) * 0.2 * t              # warm lights
        out.append(np.clip(c, 0, 255))
    return out

def _img(): return Image.new("L", (SW, SH), 0)
def _s(p): return (p[0] * K, p[1] * K)
def poly(pts): i = _img(); ImageDraw.Draw(i).polygon([_s(p) for p in pts], fill=255); return np.array(i) > 0
def ell(cx, cy, rx, ry): i = _img(); ImageDraw.Draw(i).ellipse([(cx - rx) * K, (cy - ry) * K, (cx + rx) * K, (cy + ry) * K], fill=255); return np.array(i) > 0
def line(a, b, w):
    i = _img(); d = ImageDraw.Draw(i); wk = max(1, int(round(w * K)))
    d.line([_s(a), _s(b)], fill=255, width=wk)
    if wk >= 4:
        r = wk / 2.0
        for p in (_s(a), _s(b)): d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)
    return np.array(i) > 0
def limb(a, b, w0, w1):
    a = np.array(a, float); b = np.array(b, float); d = b - a; n = np.linalg.norm(d) + 1e-6; p = np.array([-d[1], d[0]]) / n
    return poly([a + p * w0 / 2, b + p * w1 / 2, b - p * w1 / 2, a - p * w0 / 2]) | ell(a[0], a[1], w0 / 2, w0 / 2) | ell(b[0], b[1], w1 / 2, w1 / 2)
def curve(pts, w):
    m = np.zeros((SH, SW), bool)
    for a, b in zip(pts[:-1], pts[1:]): m |= line(a, b, w)
    return m
def arcmask(c, r, a0, a1, w, n=28):
    return curve([(c[0] + math.cos(a0 + (a1 - a0) * i / n) * r, c[1] + math.sin(a0 + (a1 - a0) * i / n) * r) for i in range(n + 1)], w)

def _noise(sig, seed):
    r = np.random.default_rng(seed).standard_normal((SH, SW)); n = ndi.gaussian_filter(r, sig); return n / (n.std() + 1e-6)
_TEX = {}
def tex_field(kind):
    if kind not in _TEX:
        _TEX[kind] = {"cloth": _noise((0.8 * K, 5 * K), 1) * 0.55 + _noise((2 * K, 2 * K), 2) * 0.3,
                      "metal": _noise((6 * K, 0.7 * K), 3) * 0.5 + _noise(1.0, 4) * 0.2,
                      "rough": _noise(1.1 * K, 5) * 0.5 + _noise(3 * K, 6) * 0.4,
                      "scale": np.abs(_noise(1.6 * K, 7)) * -0.9 + 0.4}[kind]
    return _TEX[kind]

def finish(out):
    """Whole-sprite grade: S-curve contrast, a touch more saturation, a warm key rim on the upper-left silhouette edge
    and a cool bounce rim on the lower-right, so every creature reads with the same lighting as the hero."""
    rgb = out[..., :3].astype(float) / 255.0; a = out[..., 3] > 0
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    rgb = rgb * 0.0 + np.clip(lum[..., None] + (rgb - lum[..., None]) * 1.14, 0, 1)
    rgb = np.clip(rgb, 0, 1); rgb = rgb * rgb * (3 - 2 * rgb) * 0.55 + rgb * 0.45
    inner = a & ~ndi.binary_erosion(a, iterations=max(2, K))
    gy, gx = np.gradient(ndi.gaussian_filter(a.astype(float), 1.5 * K))
    n = np.sqrt(gx ** 2 + gy ** 2) + 1e-9
    face = (-gx * -0.6 + -gy * -0.8) / n          # >0 when the outward normal points up-left
    key = inner & (face > 0.35); bounce = inner & (face < -0.45)
    rgb[key] = np.clip(rgb[key] * 0.8 + np.array([1.0, 0.82, 0.6]) * 0.3, 0, 1)
    rgb[bounce] = np.clip(rgb[bounce] * 0.85 + np.array([0.35, 0.55, 0.9]) * 0.18, 0, 1)
    out = out.copy(); out[..., :3] = (rgb * 255).astype(np.uint8)
    return out

class Canvas:
    def __init__(self): self.parts = []
    def add(self, m, rp, emit=False, ol=True, noise=0.025, bias=0.0, tex="rough"):
        if m.any(): self.parts.append((m, rp, emit, ol, noise, bias, tex))
    def render(self):
        rgb = np.zeros((SH, SW, 3)); alpha = np.zeros((SH, SW), bool)
        yy = np.arange(SH)[:, None] * np.ones((1, SW)); by = BAYER[np.arange(SH)[:, None] % 4, np.arange(SW)[None, :] % 4]
        for m, rp, emit, ol, noise, bias, tex in self.parts:
            pal = np.array(rp)
            if emit:
                dt = ndi.distance_transform_edt(m)
                idx = np.where(dt > 2.2 * K / 2, 6, np.where(dt > 1.1 * K / 2, 5, 4))
                # glow bleed onto what is already painted
                d_out = ndi.distance_transform_edt(~m); fall = np.clip(1 - d_out / (7 * K), 0, 1) ** 2 * alpha
                rgb += (fall[..., None] * pal[4] * 0.45) * (~m)[..., None]
                rgb[m] = pal[idx][m]; alpha |= m
                continue
            area = m.sum(); s = float(np.clip(math.sqrt(area) / 6, 1.2 * K, 5 * K))
            f = ndi.gaussian_filter(m.astype(float), s); gy, gx = np.gradient(f)
            sc = np.sqrt(gx ** 2 + gy ** 2)[m].max() + 1e-9
            lit = (gx * 0.55 + gy * 0.83) / sc
            ys = np.where(m)[0]; y0, y1 = ys.min(), ys.max() + 1
            vb = np.clip(1 - 2 * (yy - y0) / max(y1 - y0, 1), -1, 1)
            dt = ndi.distance_transform_edt(m)
            val = 2.9 + 2.9 * lit + 0.8 * vb + bias * 5
            val += tex_field(tex) * (0.55 if tex != "metal" else 0.8)
            val += 1.4 * ((lit > 0.35) & (dt < 2.4 * K / 2 + 0.6))          # rim light on lit edges
            if tex == "metal": val += 1.3 * ((lit > 0.55) & (dt < 5 * K) & (by > 0.45))   # specular sheen
            idx = np.floor(val * 0.92 + (by - 0.5) * 0.45 + 0.5)
            if noise: idx = idx + ((rng.random((SH, SW)) < noise) * rng.choice([-1, 1], (SH, SW)))
            idx = np.clip(idx, 0, LV - 1).astype(int)
            if ol: idx[m & ~ndi.binary_erosion(m, iterations=max(1, K // 2))] = 0
            # contact shadow on already painted pixels around this part
            d_out = ndi.distance_transform_edt(~m)
            ao = 1 - 0.38 * np.clip(1 - d_out / (5 * K), 0, 1) ** 1.5 * alpha * (~m)
            rgb *= ao[..., None]
            rgb[m] = pal[idx][m]; alpha |= m
        dil = ndi.binary_dilation(alpha, structure=np.ones((3, 3)), iterations=K)
        out = np.zeros((SH, SW, 4), np.uint8)
        out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8); out[alpha, 3] = 255
        o = dil & ~alpha
        _, (iy, ix) = ndi.distance_transform_edt(~alpha, return_indices=True)
        near = out[iy, ix, :3].astype(float) * 0.2 + np.array([14, 7, 8])      # dark outline tinted by the part it borders
        out[o, :3] = np.clip(near[o], 0, 255).astype(np.uint8); out[o, 3] = 255
        return Image.fromarray(finish(out), "RGBA")
