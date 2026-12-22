"""Realistic combat effects: fire, smoke and light built from noise instead of outlined shapes. White with alpha where the
game tints them (slash, orb, ring, blast, beam, shard, warn, rune), own colours for the painted spell sets. Same names, canvas and
measurements as art/fx (radius 54/140 of the canvas for slash, ring and warn, 50/140 blast, 62/140 rune; spells: hit circle
1/2.6 of the canvas, squashed 0.62 on the floor), written to art/fx/real/, which the game prefers.
Run: python tools/paint_fx_real.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "fx", "real")
rng = np.random.default_rng(7)


def noise(h, w, cells, octaves=4, wrap_x=False, seed=0):
    """Smooth fractal noise 0..1; cells = (cy, cx) at the first octave."""
    r = np.random.default_rng(seed)
    out, amp, tot = np.zeros((h, w)), 1.0, 0.0
    for o in range(octaves):
        cy, cx = max(2, round(cells[0] * 2 ** o)), max(2, round(cells[1] * 2 ** o))
        g = r.random((cy + 1, cx + 1))
        if wrap_x:
            g[:, -1] = g[:, 0]
        yy, xx = np.meshgrid(np.linspace(0, cy, h), np.linspace(0, cx, w), indexing="ij")
        out += amp * ndi.map_coordinates(g, [yy, xx], order=1, mode="nearest")
        tot += amp; amp *= 0.55
    return out / tot


def polar(n, cx=0.5, cy=0.5, sy=1.0):
    y, x = np.mgrid[0:n, 0:n] / n
    dx, dy = x - cx, (y - cy) / sy
    return np.hypot(dx, dy), np.arctan2(dy, dx)


def ring_noise(ang, rad, cells, seed):
    """Noise sampled in (angle, radius) so it streaks round or outward, seamless at the wrap."""
    g = noise(256, 1024, cells, 4, True, seed)
    u = (ang / (2 * np.pi) + 0.5) % 1.0
    return ndi.map_coordinates(g, [np.clip(rad * 255, 0, 255), u * 1023], order=1, mode="nearest")


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, al, rgb=None):
    al = np.clip(al, 0, 1)
    c = np.ones(al.shape + (3,)) if rgb is None else np.clip(rgb, 0, 1)
    p = os.path.join(OUT, name + ".png")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    Image.fromarray((np.dstack([c, al]) * 255).astype(np.uint8), "RGBA").save(p)


def ramp(v, stops):
    """Colour by heat v 0..1 from [(pos, (r, g, b)), ...]."""
    ps = [s[0] for s in stops]
    return np.dstack([np.interp(v, ps, [s[1][i] for s in stops]) for i in range(3)])


FIRE = [(0, (0.10, 0.03, 0.02)), (0.3, (0.45, 0.08, 0.02)), (0.55, (0.95, 0.35, 0.05)), (0.8, (1.0, 0.72, 0.25)), (1, (1.0, 0.96, 0.8))]
SOUL = [(0, (0.05, 0.03, 0.10)), (0.3, (0.20, 0.09, 0.42)), (0.55, (0.45, 0.25, 0.85)), (0.8, (0.72, 0.6, 1.0)), (1, (0.96, 0.94, 1.0))]
SEAL = [(0, (0.10, 0.05, 0.02)), (0.3, (0.50, 0.20, 0.04)), (0.55, (0.95, 0.55, 0.12)), (0.8, (1.0, 0.85, 0.45)), (1, (1.0, 0.98, 0.88))]
IRON = [(0, (0.05, 0.05, 0.06)), (0.3, (0.35, 0.14, 0.05)), (0.55, (0.85, 0.38, 0.10)), (0.8, (1.0, 0.75, 0.4)), (1, (1.0, 0.96, 0.88))]


def slashes():
    n = 560
    r, a = polar(n, 40.3 / 140, 0.5)
    R = 54 / 140
    for kind, half in (("n", 0.85), ("w", 1.25)):
        for f in range(4):
            u = np.clip(a / half, -1.2, 1.2)
            taper = np.clip(1 - np.abs(u) ** 2.2, 0, 1)
            thick = (0.16 - 0.026 * f) * taper + 1e-4
            d = (R + 0.004 * f - r) / thick                       # 0 at the cutting edge, 1 at the inner feathered side
            st = ring_noise(a, r * 2.2, (46, 5), 11 + f)           # long streaks along the swing
            body = sm(-0.05, 0.03, d) * (1 - sm(0.12, 1.0, d))
            streak = np.clip((st - 0.30 - 0.05 * f) * 2.6, 0, 1)
            edge = np.exp(-((d - 0.05) / 0.07) ** 2) * taper
            al = (body * (0.25 + 0.75 * streak) * (0.9 - 0.12 * f) + edge * (1.0 - 0.18 * f)) * (np.abs(u) < 1)
            save(f"slash_{kind}_{f}", al)


def rings():
    n = 560
    r, a = polar(n)
    for f in range(4):
        st = ring_noise(a, r, (10, 14), 31 + f)
        w = 0.012 + 0.008 * f
        d = r - 54 / 140 + (st - 0.5) * (0.02 + 0.012 * f)
        al = np.exp(-(d / w) ** 2) * (0.95 - 0.15 * f) + np.where(d < 0, np.exp(d / (0.05 + 0.02 * f)), 0) * np.clip(st - 0.35, 0, 1) * 0.9
        save(f"ring_{f}", al)


def blasts():
    n = 560
    r, a = polar(n)
    for f in range(4):
        R = (50 / 140) * (0.62 + 0.13 * f)
        ray = ring_noise(a, r * 0.6, (4, 26), 51)
        puff = noise(n, n, (6, 6), 5, seed=60 + f)
        d = r / (R * (0.72 + 0.62 * ray))
        core = np.exp(-(d / (0.55 + 0.05 * f)) ** 2) * (1.0 - 0.22 * f)
        fl = (1 - sm(0.55, 1.05, d)) * np.clip((puff - 0.30 - 0.05 * f) * 3.2, 0, 1)
        save(f"blast_{f}", core + fl * (0.85 - 0.12 * f))


def orbs():
    n = 288
    y, x = np.mgrid[0:n, 0:n] / n
    for f in range(4):
        dx, dy = x - 0.58, y - 0.5
        q = np.where(dx > 0, np.hypot(dx, dy), np.hypot(dx * 0.26, dy * (1 + np.abs(dx) * 1.6)))   # a comet: round head, long tail
        w = noise(n, n, (9, 5), 4, seed=80 + f)
        q = q * (1 + (w - 0.5) * np.clip(-dx * 5, 0.15, 1.6))
        save(f"orb_{f}", np.exp(-(q / 0.045) ** 2) + 0.75 * np.exp(-(q / 0.085) ** 1.6))


def beam_shard():
    h, w = 112, 560
    y = np.abs(np.linspace(-1, 1, h))[:, None]
    x = np.linspace(0, 1, w)[None]
    st = noise(h, w, (6, 7), 4, seed=5)
    y2 = y * (1 + (st - 0.5) * 0.7)
    fade = sm(0, 0.04, x) * (1 - sm(0.86, 1, x))
    save("beam", (np.exp(-(y2 / 0.16) ** 2) + 0.55 * np.exp(-(y2 / 0.42) ** 2)) * fade)
    n = 192
    yy, xx = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]
    for i, l in enumerate((0.85, 0.6)):   # a flying spark, hot at the front
        t = np.clip((xx + l) / (2 * l), 0, 1)
        width = 0.085 * t ** 1.2 * (1 - sm(0.93, 1.0, t)) + 1e-3
        save(f"shard_{i}", (np.exp(-(yy / width) ** 2) * t + 0.35 * np.exp(-(yy / (width * 3)) ** 2) * t ** 2) * (np.abs(xx) < l))


def circle(name, R, spec, seed):
    """A burnt ritual circle: chalk-thin lines with worn gaps, ash and glow. spec(draw, c, R) draws it at 3x."""
    n, k = 560, 3
    im = Image.new("L", (n * k, n * k)); spec(ImageDraw.Draw(im), n * k / 2, R * n * k)
    ln = np.asarray(im.resize((n, n), Image.LANCZOS)) / 255.0
    wear = noise(n, n, (14, 14), 4, seed=seed)
    ln = ln * np.clip((wear - 0.28) * 4, 0.15, 1)
    glow = ndi.gaussian_filter(ln, 5) * 1.3 + ndi.gaussian_filter(ln, 14) * 0.9
    save(name, ln * 0.95 + glow * 0.55)


def _arc(d, c, r, w):
    d.ellipse([c - r, c - r, c + r, c + r], outline=255, width=int(w))


def _pt(c, r, a):
    return (c + r * np.cos(a), c + r * np.sin(a))


def _glyphs(d, c, r, size, count, seed, w=6):
    g = np.random.default_rng(seed)
    for i in range(count):
        a = 2 * np.pi * i / count
        o = np.array(_pt(c, r, a)); u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]])
        pts = [o + (u * g.uniform(-1, 1) + v * g.uniform(-0.7, 0.7)) * size for _ in range(4)]
        for p, q in zip(pts, pts[1:]):
            d.line([tuple(p), tuple(q)], fill=255, width=w)


def circles():
    def warn(d, c, R):
        _arc(d, c, R, 12); _arc(d, c, R * 0.86, 6)
        _glyphs(d, c, R * 0.93, R * 0.05, 26, 3)
        for k in range(8):
            a = np.pi * k / 4
            d.line([_pt(c, R * 0.86, a), _pt(c, R * 0.55, a + 0.18)], fill=200, width=6)
        _arc(d, c, R * 0.42, 5)
    circle("warn", 54 / 140, warn, 90)

    def rune(d, c, R):
        for q, w in ((1, 11), (0.88, 6), (0.62, 7), (0.2, 6)):
            _arc(d, c, R * q, w)
        _glyphs(d, c, R * 0.94, R * 0.04, 44, 5)
        for s in range(3):
            p = [_pt(c, R * 0.88, s * np.pi / 6 + k * 2 * np.pi / 4) for k in range(4)]
            d.line(p + [p[0]], fill=190, width=6)
        _glyphs(d, c, R * 0.75, R * 0.06, 12, 8, 7)
    circle("rune", 62 / 140, rune, 91)


def bolts():
    n = 256
    y, x = np.mgrid[0:n, 0:n] / n
    for name, pal, long in (("cinder", FIRE, 0.24), ("seal", SEAL, 0.34), ("bar", IRON, 0.16)):
        for f in range(4):
            dx, dy = x - (0.80 if name == "bar" else 0.66), y - 0.5
            q = np.where(dx > 0, np.hypot(dx, dy), np.hypot(dx * long, dy * (1 + np.abs(dx) * 0.8)))
            w = noise(n, n, (11, 6), 4, seed=120 + f + len(name) * 9)
            q = q * (1 + (w - 0.5) * np.clip(-dx * 6, 0.1, 1.9))
            v = np.exp(-(q / 0.085) ** 1.7)
            al = sm(0.05, 0.45, v)
            rgb = ramp(np.clip(v * 1.05, 0, 1), pal)
            if name == "bar":   # a red-hot iron spike inside the flame
                t = np.clip((x - 0.10) / 0.78, 0, 1)
                hw = 0.040 * np.where(t < 0.72, 1, (1 - t) / 0.28) * (x > 0.10) * (x < 0.88)
                iron = np.abs(dy) < hw
                sh = 0.22 + 0.5 * np.clip(-dy / 0.04 * 0.5 + 0.5, 0, 1) * (0.7 + 0.6 * w)
                hot = sm(0.35, 1.0, t)[..., None]
                m = ndi.gaussian_filter(iron.astype(float), 0.8)[..., None]
                rgb = rgb * (1 - m) + (np.dstack([sh, sh * 0.95, sh]) * (1 - hot) + np.array([1.0, 0.5, 0.15]) * hot) * m
                al = np.maximum(al, m[..., 0])
            save(f"spells/{name}_bolt_{f}", al, rgb)


def ground(name, pal, seed, blast):
    """A floor spell: mark (glowing cracks closing on the hit circle) and four blast frames."""
    n = 384
    R = 1 / 2.6
    r, a = polar(n, sy=0.62)
    q = r / R
    veins = np.abs(noise(n, n, (9, 9), 4, seed=seed) - 0.5) * 2
    crack = np.exp(-(veins / 0.05) ** 2) * (1 - sm(0.8, 1.0, q))
    rim = np.exp(-((q - 0.96 + (noise(n, n, (12, 12), 3, seed=seed + 1) - 0.5) * 0.06) / 0.035) ** 2)
    glow = ndi.gaussian_filter(crack + rim * 1.4, 6)
    v = np.clip(crack * 0.75 + rim + glow * 0.6, 0, 1)
    dark = (1 - sm(0.9, 1.0, q)) * 0.42
    al = np.clip(np.maximum(sm(0.08, 0.6, v), dark), 0, 1)
    save(f"spells/{name}_mark", al, ramp(v, pal))
    y, x = np.mgrid[0:n, 0:n] / n
    for f in range(4):
        k = (f + 1) / 4
        w = noise(n, n, (7, 9), 5, seed=seed + 10 + f)
        base = np.exp(-(q / (0.62 + 0.3 * k)) ** 4) * np.clip((w - 0.22 - 0.1 * k) * 3.0, 0, 1)
        up = np.zeros((n, n))
        g = np.random.default_rng(seed + 5)
        for c in range(blast):   # tongues / spikes rising from the ground
            ang, rad = g.uniform(0, 2 * np.pi), np.sqrt(g.uniform(0, 0.7)) * R
            bx, by = 0.5 + rad * np.cos(ang), 0.5 + rad * np.sin(ang) * 0.62
            hgt = g.uniform(0.2, 0.42) * (0.55, 1.0, 0.9, 0.55)[f]
            t = np.clip((by - y) / hgt, 0, 1)
            wd = g.uniform(0.022, 0.045) * (1 - t) ** 0.8 * (1 + (w - 0.5) * 1.4) + 1e-4
            wob = (noise(n, 2, (6, 1), 3, seed=seed + 40 + c + f)[:, :1] - 0.5) * 0.09 * t
            up = np.maximum(up, np.exp(-((x - bx + wob) / wd) ** 2) * np.where(y > by, np.exp(-((y - by) / 0.016) ** 2), 1) * (1 - t * 0.55) * (t < 1) * (0.55 + 0.45 * sm(0, 0.25, t)))
        flash = np.exp(-(q / (0.35 + 0.25 * k)) ** 2) * (1.0, 0.75, 0.4, 0.15)[f]
        v = np.clip(base * (0.75 - 0.1 * f) + up * 1.05 + flash, 0, 1)
        save(f"spells/{name}_blast_{f}", sm(0.06, 0.5, v), ramp(v, pal))


if __name__ == "__main__":
    slashes(); rings(); blasts(); orbs(); beam_shard(); circles(); bolts()
    ground("magma", FIRE, 200, 9); ground("soul", SOUL, 300, 11); ground("seal", SEAL, 400, 6); ground("chain", IRON, 500, 8)
    want = {os.path.relpath(os.path.join(d, f), os.path.join(ROOT, "art", "fx")).replace(os.sep, "/") for d, _, fs in os.walk(os.path.join(ROOT, "art", "fx")) for f in fs
            if f.endswith(".png") and os.sep + "real" not in d}
    have = {os.path.relpath(os.path.join(d, f), OUT).replace(os.sep, "/") for d, _, fs in os.walk(OUT) for f in fs if f.endswith(".png")}
    assert want == have, want ^ have   # every effect the game draws has its repaint
    print(len(have), "effects")
