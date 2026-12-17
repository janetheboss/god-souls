"""Native-resolution pixel painter. Unlike pixel_engine (hi-res vector parts), everything here is drawn on the real pixel grid:
organic outlines (no boxes), form shading from a blurred height field lit from the upper left, ordered-dither between a small
hue-shifted palette, hand-placed stroke detail, rim light and a dark selective outline - the same recipe as the hero sprite.
Sprites are upscaled with NEAREST at the end so pixels stay crisp."""
import math
from contextlib import contextmanager
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
LIGHT = (-0.55, -0.83)   # direction toward the light (x right, y down): upper left


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(base, n=6, warm=0.22, cool=0.22):
    """Dark-to-light palette: shadows slide toward violet, lights toward warm cream (the hero's grading)."""
    b = hexc(base) if isinstance(base, str) else np.array(base, float)
    ks = np.linspace(0.16, 1.55, n)
    out = []
    for i, k in enumerate(ks):
        t = i / (n - 1)
        c = b * k
        c = c * (1 - cool * (1 - t)) + np.array([22, 10, 52]) * cool * (1 - t)
        c = c * (1 - warm * t * t) + np.array([255, 226, 170]) * warm * t * t
        out.append(np.clip(c, 0, 255))
    return out


def chaikin(pts, it=2):
    pts = [tuple(map(float, p)) for p in pts]
    for _ in range(it):
        new = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            new += [(a[0] * 0.75 + b[0] * 0.25, a[1] * 0.75 + b[1] * 0.25), (a[0] * 0.25 + b[0] * 0.75, a[1] * 0.25 + b[1] * 0.75)]
        pts = new
    return pts


class Sprite:
    def __init__(s, w, h, seed=1, zoom=1.0):
        s.stack = []; s.cs = 0.0
        s.z = zoom; w = int(round(w * zoom)); h = int(round(h * zoom))
        s.w, s.h = w, h
        s.rgb = np.zeros((h, w, 3)); s.a = np.zeros((h, w), bool)
        s.halo = np.zeros((h, w)); s.halo_c = np.zeros((h, w, 3))
        s.rng = np.random.default_rng(seed)
        s.by = BAYER[np.arange(h)[:, None] % 4, np.arange(w)[None, :] % 4]

    @contextmanager
    def xf(s, anchor, scale=1.0, shift=(0, 0), rot=0.0):
        """Scale / rotate (radians, about anchor) / shift everything drawn inside the block. Blocks nest: inner transforms apply first."""
        old = list(s.stack); s.stack.append((anchor, scale, rot, shift))
        try: yield
        finally: s.stack = old

    @property
    def xs(s):
        k = 1.0
        for (_, sc, _, _) in s.stack: k *= sc
        return k

    def T(s, x, y):
        for (a, sc, rot, sh) in s.stack:
            dx, dy = (x - a[0]) * sc, (y - a[1]) * sc
            if rot: c, sn = math.cos(rot), math.sin(rot); dx, dy = dx * c - dy * sn, dx * sn + dy * c
            x, y = a[0] + dx + sh[0], a[1] + dy + sh[1]
        return x * s.z, y * s.z

    # ---- shapes (bool masks on the native grid) ----
    def poly(s, pts, smooth=0, rag=0.0):
        pts = [s.T(x, y) for x, y in pts]
        if smooth: pts = chaikin(pts, smooth)
        if rag:                                   # torn / organic edge: resample and jitter the outline
            r = np.random.default_rng(len(pts) * 7 + int(pts[0][0]))
            out = []
            for i in range(len(pts)):
                a, b = pts[i], pts[(i + 1) % len(pts)]
                n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / (2.2 * s.z)))
                for k in range(n):
                    t = k / n
                    out.append((a[0] + (b[0] - a[0]) * t + r.normal(0, rag * s.z), a[1] + (b[1] - a[1]) * t + r.normal(0, rag * s.z)))
            pts = out
        im = Image.new("L", (s.w, s.h), 0)
        ImageDraw.Draw(im).polygon([(round(x), round(y)) for x, y in pts], fill=255)
        return np.array(im) > 0

    def chain(s, pts, widths):
        """Limb with a varying profile (e.g. shoulder 15 -> bicep 14 -> elbow 10): union of tapered segments."""
        m = np.zeros((s.h, s.w), bool)
        for i in range(len(pts) - 1): m |= s.limb(pts[i], pts[i + 1], widths[i], widths[i + 1])
        return m

    def ell(s, cx, cy, rx, ry):
        (cx, cy), rx, ry = s.T(cx, cy), rx * s.z * s.xs, ry * s.z * s.xs
        yy, xx = np.mgrid[0:s.h, 0:s.w]
        return ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0

    def stroke(s, pts, w=1):
        im = Image.new("L", (s.w, s.h), 0)
        ImageDraw.Draw(im).line([tuple(round(v) for v in s.T(x, y)) for x, y in pts], fill=255, width=w)
        return np.array(im) > 0

    def limb(s, a, b, w0, w1):
        a = np.array(a, float); b = np.array(b, float); d = b - a; n = np.linalg.norm(d) + 1e-6; p = np.array([-d[1], d[0]]) / n
        return s.poly([a + p * w0 / 2, b + p * w1 / 2, b - p * w1 / 2, a - p * w0 / 2]) | s.ell(a[0], a[1], w0 / 2, w0 / 2) | s.ell(b[0], b[1], w1 / 2, w1 / 2)

    def noise(s, sx, sy, seed=0):
        sx *= s.z; sy *= s.z
        r = np.random.default_rng(seed + 11).standard_normal((s.h, s.w))
        n = ndi.gaussian_filter(r, (sy, sx))
        return n / (n.std() + 1e-6)

    # ---- painting ----
    def paint(s, m, pal, tex=None, tamp=0.1, sig=None, bias=0.0, ol=True, rim=True, dith=0.55, flat=False, olc=None):
        if not m.any(): return
        if s.cs:                                  # contact shadow cast by this part onto what is already painted
            sh = np.zeros_like(m); d = max(1, int(round(1.6 * s.z)))
            sh[d:, d:] = m[:-d, :-d]
            sh &= s.a & ~m
            s.rgb[sh] *= 1.0 - s.cs
        ys, xs = np.where(m)
        size = max(np.ptp(xs), np.ptp(ys)) + 1
        sg = sig * s.z if sig else max(1.4, size / 6.0)
        f = ndi.gaussian_filter(m.astype(float), sg, mode="constant")
        gy, gx = np.gradient(f)
        mg = max(np.abs(gx).max(), np.abs(gy).max(), 1e-6)
        lam = -(gx * LIGHT[0] + gy * LIGHT[1]) / mg
        fn = f / max(f[m].max(), 1e-6)
        top = 1.0 - (np.arange(s.h)[:, None] - ys.min()) / max(ys.max() - ys.min(), 1)
        v = 0.5 + 0.34 * lam + 0.16 * (fn - 0.6) + 0.07 * (top - 0.5) + bias
        if flat: v = np.full_like(v, 0.55 + bias)
        if tex is not None: v = v + tex * tamp
        n = len(pal)
        q = np.clip(np.rint(np.clip(v, 0, 1) * (n - 1) + (s.by - 0.5) * dith), 0, n - 1).astype(int)
        P = np.array(pal)
        s.rgb[m] = P[q[m]]; s.a |= m
        er = ndi.binary_erosion(m, iterations=1, border_value=0)
        if rim:
            r2 = er & ~ndi.binary_erosion(er, iterations=1, border_value=0) & (lam > 0.3)
            s.rgb[r2] = P[min(n - 1, n - 2)] * 0.95 + P[-1] * 0.05
        if ol:
            e = m & ~er
            c = np.array(olc, float) if olc is not None else P[0] * 0.5
            s.rgb[e] = c
            hl = e & (lam > 0.55)               # lit edge keeps a hint of the material colour, like the hero's rim
            s.rgb[hl] = P[1] * 1.15 if olc is None else c

    def specks(s, m, colors, n, seed=0):
        """Scatter n 1-2px accent specks inside mask m (the hero's armour is covered in tiny bright fittings)."""
        ys, xs = np.where(m & s.a)
        if len(xs) == 0: return
        r = np.random.default_rng(seed)
        for i in r.choice(len(xs), size=min(n, len(xs)), replace=False):
            c = np.array(colors[r.integers(len(colors))], float); x, y = xs[i], ys[i]
            s.rgb[y, x] = c; s.a[y, x] = True
            if r.random() < 0.5 and x + 1 < s.w and m[y, x + 1]: s.rgb[y, x + 1] = c * 0.8

    def px(s, x, y, c):
        b = max(1, int(round(s.z * 0.85))); x, y = (int(v) for v in s.T(x, y))
        s.rgb[max(y, 0):y + b, max(x, 0):x + b] = np.array(c, float); s.a[max(y, 0):y + b, max(x, 0):x + b] = True

    def draw(s, m, c, clip=False):
        if clip: m = m & s.a
        s.rgb[m] = np.array(c, float); s.a |= m

    def line(s, pts, c, w=1, clip=True):
        s.draw(s.stroke(pts, w), c, clip)

    def glow(s, cx, cy, r, c, strength=1.0, tint=0.35):
        """Dithered pixel halo + warm tint spilled onto already-painted pixels."""
        (cx, cy), r = s.T(cx, cy), r * s.z * s.xs
        yy, xx = np.mgrid[0:s.h, 0:s.w]
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
        k = np.clip(1 - d / r, 0, 1) ** 1.6 * strength
        c = np.array(c, float)
        on = s.a & (k > 0)
        s.rgb[on] = np.clip(s.rgb[on] + (c - s.rgb[on] * 0.4) * (k[on] * tint)[:, None], 0, 255)
        halo = (~s.a) & (k > s.by * 0.55 + 0.06)
        s.halo_c[halo] = c; s.halo[halo] = np.maximum(s.halo[halo], 0.55)

    def finish(s, scale=3, outline=(12, 7, 18)):
        a = s.a.copy()
        edge = ndi.binary_dilation(a, structure=ndi.generate_binary_structure(2, 1)) & ~a
        s.rgb[edge] = np.array(outline, float); a2 = a | edge
        out = np.zeros((s.h, s.w, 4), np.uint8)
        out[..., :3] = np.clip(s.rgb, 0, 255).astype(np.uint8)
        out[..., 3] = np.where(a2, 255, 0)
        h = (~a2) & (s.halo > 0)
        out[h, :3] = np.clip(s.halo_c[h], 0, 255).astype(np.uint8); out[h, 3] = 150
        im = Image.fromarray(out)
        return im.resize((s.w * scale, s.h * scale), Image.NEAREST)
