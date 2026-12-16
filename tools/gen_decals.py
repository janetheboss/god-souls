"""Generates small pixel-art floor decals, 6 per floor (art/decals/f<floor>_<n>.png). Run: python tools/gen_decals.py"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
import pixel_engine as pe
from pixel_engine import Canvas, ramp, poly, ell, line, limb, curve, arcmask, W, H, G, CX, K
BONE = ramp("#cfc3a8"); DARK = ramp("#1a1418"); EMB = ramp("#ff7a22")
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "decals"); CY = 90
rs = np.random.default_rng(11)

def rubble(c, col, n=7, spread=22):
    for i in range(n):
        x = CX + rs.uniform(-spread, spread); y = CY + rs.uniform(-spread * 0.45, spread * 0.45); r = rs.uniform(3, 8)
        a = rs.uniform(0, 6.28); pts = [(x + math.cos(a + k * 1.26) * r * rs.uniform(0.7, 1.2), y + math.sin(a + k * 1.26) * r * 0.65) for k in range(5)]
        c.add(poly(pts), ramp(col) if isinstance(col, str) else col, tex="rough")
def skull(c, x, y, s=1.0):
    c.add(ell(x, y, 8 * s, 7 * s), BONE); c.add(poly([(x - 5 * s, y + 4 * s), (x + 5 * s, y + 4 * s), (x + 3 * s, y + 10 * s), (x - 3 * s, y + 10 * s)]), BONE)
    for dx in (-3, 3): c.add(ell(x + dx * s, y + 0.5 * s, 2 * s, 2.4 * s), DARK, ol=False)
    c.add(line((x - 2 * s, y + 7 * s), (x + 2 * s, y + 7 * s), 1.2), DARK, ol=False)
def bones(c, n=4, spread=18):
    for i in range(n):
        x = CX + rs.uniform(-spread, spread); y = CY + rs.uniform(-6, 6); a = rs.uniform(0, 3.14); l = rs.uniform(9, 16)
        a0 = (x - math.cos(a) * l / 2, y - math.sin(a) * l / 3); a1 = (x + math.cos(a) * l / 2, y + math.sin(a) * l / 3)
        c.add(line(a0, a1, 2.6), BONE); c.add(ell(a0[0], a0[1], 2.4, 2.4), BONE); c.add(ell(a1[0], a1[1], 2.4, 2.4), BONE)
def puddle(c, col, glow):
    c.add(ell(CX, CY, 28, 11), ramp(col), noise=0.02, tex="cloth", ol=True)
    c.add(ell(CX - 6, CY - 3, 10, 3), ramp(glow), emit=True, ol=False); c.add(arcmask((CX + 4, CY + 1), 8, 3.5, 5.6, 1.2), ramp(glow), emit=True, ol=False)
def crystal(c, col, n=4):
    for i in range(n):
        x = CX + (i - n / 2) * 9 + rs.uniform(-3, 3); h = rs.uniform(14, 28); w = rs.uniform(4, 7)
        c.add(poly([(x - w, CY + 4), (x - w * 0.4, CY - h), (x + w * 0.5, CY - h * 0.85), (x + w, CY + 4)]), ramp(col), emit=False, tex="metal")
    c.add(ell(CX, CY - 12, 4, 5), ramp(col, 1.4), emit=True, ol=False)
def mushroom(c, col, n=4):
    for i in range(n):
        x = CX + (i - n / 2) * 11 + rs.uniform(-3, 3); h = rs.uniform(8, 16)
        c.add(limb((x, CY + 4), (x, CY - h), 4, 3.4), ramp("#b8a890")); c.add(ell(x, CY - h, h * 0.55 + 2, h * 0.32 + 2), ramp(col), tex="cloth")
        c.add(ell(x - 2, CY - h - 1, 1.4, 1.2), ramp("#ece4c8"), ol=False)
def roots(c):
    for i in range(5):
        a = -0.6 + i * 0.3; pts = [(CX - 24, CY + rs.uniform(-3, 3))] + [(CX - 24 + j * 10, CY + math.sin(a * 6 + j) * 6) for j in range(1, 6)]
        c.add(curve(pts, 4 - i * 0.4), ramp("#4a3018"), tex="rough")
def tuft(c, col, n=8):
    for i in range(n):
        x = CX + (i - n / 2) * 4; h = rs.uniform(10, 20); c.add(poly([(x - 2, CY + 4), (x + rs.uniform(-4, 4), CY - h), (x + 2, CY + 4)]), ramp(col), tex="cloth")
def coins(c, n=9):
    for i in range(n):
        x = CX + rs.uniform(-14, 14); y = CY + rs.uniform(-4, 5); c.add(ell(x, y, 4, 2.2), ramp("#e0b040"), tex="metal")
def splatter(c, col):
    for i in range(9):
        r = rs.uniform(2, 9); a = rs.uniform(0, 6.28); d = rs.uniform(0, 22); c.add(ell(CX + math.cos(a) * d, CY + math.sin(a) * d * 0.4, r, r * 0.45), ramp(col), noise=0.02, tex="cloth", ol=False)
def chain(c):
    for i in range(7):
        x = CX - 24 + i * 8; y = CY + math.sin(i * 1.1) * 5; c.add(arcmask((x, y), 3.4, 0, 6.28, 1.8), ramp("#9a9aa8"), noise=0)
def sigil(c, col):
    c.add(ell(CX, CY, 26, 11), ramp("#2a2230"), noise=0.02, ol=True); c.add(arcmask((CX, CY), 22, 0, 6.28, 1.6, 40), ramp(col), emit=True, ol=False)
    for k in range(5): a = k * 1.2566; c.add(line((CX + math.cos(a) * 20, CY + math.sin(a) * 8), (CX + math.cos(a + 2.5) * 20, CY + math.sin(a + 2.5) * 8), 1.2), ramp(col), emit=True, ol=False)
def shells(c):
    for i in range(4):
        x = CX + (i - 2) * 11; c.add(poly([(x - 6, CY + 3), (x, CY - 7), (x + 6, CY + 3)]), ramp("#e8c8b8" if i % 2 else "#d8b8a8"), tex="cloth")
        for k in (-3, 0, 3): c.add(line((x, CY + 2), (x + k, CY - 5), 1), ramp("#a88878"), ol=False, noise=0)
def coral(c, col):
    for i in range(3):
        x = CX + (i - 1) * 14; c.add(curve([(x, CY + 4), (x + rs.uniform(-4, 4), CY - 10), (x + rs.uniform(-8, 8), CY - 20)], 3.4), ramp(col), tex="rough")
        c.add(curve([(x, CY - 6), (x + 8, CY - 16)], 2.4), ramp(col)); c.add(curve([(x, CY - 8), (x - 8, CY - 18)], 2.4), ramp(col))
def stump(c):
    c.add(ell(CX, CY + 3, 14, 6), ramp("#4a3018"), tex="rough"); c.add(poly([(CX - 13, CY + 3), (CX - 12, CY - 10), (CX + 12, CY - 10), (CX + 13, CY + 3)]), ramp("#5a3a22"), tex="rough"); c.add(ell(CX, CY - 10, 12, 5), ramp("#a88858"), tex="rough")
    c.add(arcmask((CX, CY - 10), 6, 0, 6.28, 1), ramp("#6a4a28"), ol=False, noise=0)
def tilechunk(c, col):
    for i in range(3):
        x = CX + (i - 1) * 16; c.add(poly([(x - 9, CY + 2), (x - 6, CY - 5), (x + 8, CY - 3), (x + 10, CY + 4)]), ramp(col), tex="metal")
        c.add(line((x - 6, CY - 4), (x + 8, CY - 2), 1), ramp("#e0b040"), ol=False, noise=0)
def blade(c):
    c.add(poly([(CX - 24, CY + 2), (CX + 20, CY - 4), (CX + 26, CY - 2), (CX + 20, CY + 0)]), ramp("#8a8a98"), tex="metal"); c.add(line((CX - 24, CY - 2), (CX - 24, CY + 8), 3), ramp("#c0a060"))
    c.add(limb((CX - 30, CY + 3), (CX - 24, CY + 3), 4, 4), ramp("#4a3a2e"))

DECALS = {
 0: [lambda c: rubble(c, "#4a4048"), lambda c: (bones(c), skull(c, CX, CY - 2)), lambda c: puddle(c, "#1a1214", "#ff7a22"), lambda c: chain(c), lambda c: (rubble(c, "#3a3038", 5, 14), c.add(ell(CX, CY, 3, 2), EMB, emit=True, ol=False)), lambda c: blade(c)],
 1: [lambda c: puddle(c, "#123a44", "#7ff0e0"), lambda c: shells(c), lambda c: coral(c, "#d86a8a"), lambda c: (bones(c, 3), skull(c, CX + 6, CY - 3, 0.8)), lambda c: rubble(c, "#3a5a5e"), lambda c: coral(c, "#4ab8a8")],
 2: [lambda c: mushroom(c, "#a04a3a"), lambda c: roots(c), lambda c: tuft(c, "#4a7a2a"), lambda c: stump(c), lambda c: mushroom(c, "#6a8ad8", 3), lambda c: (rubble(c, "#4a5a3a", 5), tuft(c, "#3a6a22", 5))],
 3: [lambda c: coins(c), lambda c: crystal(c, "#6aa0e8"), lambda c: tilechunk(c, "#b8b8cc"), lambda c: sigil(c, "#80c8ff"), lambda c: (rubble(c, "#a8a8bc", 6), coins(c, 4)), lambda c: crystal(c, "#e8d890", 3)],
 4: [lambda c: splatter(c, "#6a0a18"), lambda c: crystal(c, "#a040e0"), lambda c: (bones(c, 5), skull(c, CX - 8, CY - 2)), lambda c: sigil(c, "#ff3050"), lambda c: (splatter(c, "#4a0812"), bones(c, 3)), lambda c: blade(c)],
}
def bake():
    os.makedirs(OUT, exist_ok=True)
    for f, fns in DECALS.items():
        for n, fn in enumerate(fns):
            pe.rng = np.random.default_rng(f * 10 + n); rs.bit_generator.state = np.random.default_rng(f * 10 + n).bit_generator.state
            c = Canvas(); fn(c); im = c.render(); a = np.array(im)[..., 3] > 0; ys, xs = np.where(a)
            im.crop((max(xs.min() - 3, 0), max(ys.min() - 3, 0), xs.max() + 4, ys.max() + 4)).save(os.path.join(OUT, f"f{f}_{n}.png"))
    print("decals", sum(len(v) for v in DECALS.values()))
if __name__ == "__main__":
    bake()
