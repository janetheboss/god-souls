"""Generates the 5 boss sprites (art/enemies/<boss>_0..3.png). Run: python tools/gen_bosses.py  (sets PE_BIG for a large canvas)"""
import os, sys, math
os.environ["PE_BIG"] = "1"
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
import pixel_engine as pe
from pixel_engine import Canvas, ramp, poly, ell, line, limb, curve, arcmask, W, H, G, CX, K
import gen_enemies as ge
from gen_enemies import R, humanoid, GOLD, DARK, BONE, EMB

OUT = ge.OUT
POSES = ge.POSES

def leviathan(pose, p):
    c = Canvas(); ph = {"idle": 0.0, "walk": 1.2, "tele": 0.4, "hurt": 0.0}[pose]
    bd = R("#2a7a8a"); belly = R("#9ad8c8"); fin = R("#1c5a78"); web = R("#2a86a8")
    n = 18; pts = []
    for i in range(n):
        t = i / (n - 1); x = 30 + t * 196; y = G - 54 - 38 * math.sin(t * 3.4 + ph) * (1 - 0.2 * t) - t * 14
        pts.append((x, y, 9 + 21 * t ** 0.8))
    # tail fin
    x, y, r = pts[0]
    c.add(poly([(x + 6, y), (x - 34, y - 26), (x - 22, y), (x - 36, y + 24)]), fin, tex="cloth")
    for k in range(4): c.add(line((x + 4, y), (x - 32, y - 22 + k * 15), 1.3), web, ol=False, noise=0)
    # dorsal sail: spikes joined by webbing
    tips = [(px, py - r * 2.0 - (i % 2) * 6, r) for i, (px, py, r) in enumerate(pts)]
    c.add(poly([(px, py + r * 0.7) for px, py, r in pts[3:]] + [(px, py + r * 1.1) for px, py, r in reversed(tips[3:])]), web, tex="cloth", bias=-0.05)
    for i, (px, py, r) in enumerate(tips):
        c.add(poly([(px - r * 0.45, py + r * 1.1), (px, py - 4), (px + r * 0.6, py + r * 1.1)]), fin, tex="metal")
    for i, (x, y, r) in enumerate(pts):   # body segments, later overlap earlier
        c.add(ell(x, y, r * 0.95, r), bd, noise=0.04, tex="scale")
        c.add(ell(x + 1, y + r * 0.5, r * 0.78, r * 0.42), belly, tex="cloth")                      # belly plate
        for k in range(3): c.add(arcmask((x - r * 0.1, y - r * 0.15 + k * r * 0.34), r * 0.5, 0.2, 2.9, 1.0), bd, ol=False, bias=-0.2, noise=0, tex="scale")   # scale arcs
        if i % 2 == 1: c.add(ell(x, y - r * 0.05, 2.2, 2.2), R("#9ff8ee"), emit=True, ol=False)    # lamps along the flank
    # pectoral fin with rays
    x, y, r = pts[-5]
    c.add(poly([(x + 4, y + r * 0.2), (x - 30, y + r * 1.9 + 8), (x - 8, y + r * 2.1 + 6), (x + 18, y + r * 1.1)]), fin, tex="cloth")
    for k in range(4): c.add(line((x + 6, y + r * 0.4), (x - 26 + k * 9, y + r * 1.9 + 7), 1.2), web, ol=False, noise=0)
    hx, hy, hr = pts[-1]; lift = {"idle": 0, "walk": -4, "tele": -22, "hurt": 8}[pose]
    hy += lift; jaw = {"idle": 7, "walk": 9, "tele": 32, "hurt": 3}[pose]
    c.add(poly([(hx - 12, hy - 28), (hx + 12, hy - 66 - (6 if pose == "tele" else 0)), (hx + 30, hy - 22)]), fin, tex="metal")  # crest
    c.add(poly([(hx - 24, hy + 6), (hx + 4, hy + 20 + jaw * 0.6), (hx + 54, hy + 16 + jaw), (hx + 64, hy + 8 + jaw * 0.9), (hx + 22, hy + 6)]), R("#1c5a68"), tex="scale")   # lower jaw
    c.add(poly([(hx + 6, hy + 14 + jaw * 0.5), (hx + 40, hy + 15 + jaw * 0.8), (hx + 30, hy + 10 + jaw * 0.5)]), R("#b03a58"), ol=False)                       # tongue
    for k in range(8): c.add(poly([(hx + 6 + k * 7, hy + 14 + jaw * 0.8), (hx + 9 + k * 7, hy + 3 + jaw * 0.15), (hx + 12 + k * 7, hy + 14 + jaw * 0.8)]), R("#eee6d6"), ol=False, noise=0)
    c.add(poly([(hx - 20, hy - 24), (hx + 50, hy - 22), (hx + 70, hy - 4), (hx + 64, hy + 8), (hx + 8, hy + 10), (hx - 22, hy + 14)]), bd, tex="scale")   # upper head
    c.add(poly([(hx - 14, hy - 14), (hx + 36, hy - 20), (hx + 64, hy - 2), (hx + 10, hy + 6)]), R("#2f8e9e"), bias=0.1, tex="scale", ol=False)
    for k in range(8): c.add(poly([(hx + 14 + k * 7, hy + 8), (hx + 17 + k * 7, hy + 17 + jaw * 0.3), (hx + 20 + k * 7, hy + 8)]), R("#f4eedd"), ol=False, noise=0)
    for k in range(3): c.add(line((hx - 10 + k * 4, hy - 4), (hx - 14 + k * 4, hy + 6), 1.2), DARK, ol=False, noise=0)           # gill slits
    for sd in (0, 1): c.add(poly([(hx + 2 + sd * 16, hy - 22), (hx - 2 + sd * 18, hy - 40), (hx + 8 + sd * 16, hy - 22)]), R("#d8d0b8"), tex="metal")   # brow horns
    c.add(ell(hx + 22, hy - 12, 8.5, 6.5), R("#e8e0a0")); c.add(ell(hx + 23, hy - 12, 2.6, 5), DARK, ol=False)                     # slit pupil
    c.add(ell(hx + 22, hy - 12, 1.4, 1.4), R("#ffe040"), emit=True, ol=False)
    c.add(ell(hx + 62, hy - 6, 2.2, 1.8), DARK, ol=False)                                                                       # nostril
    c.add(curve([(hx + 4, hy - 22), (hx + 16, hy - 58), (hx + 50, hy - 58)], 3), DARK)
    c.add(ell(hx + 50, hy - 58, 8, 8), R("#9ff8ee"), emit=True, ol=False)
    if pose == "tele": c.add(ell(hx + 68, hy + 12 + jaw * 0.5, 10, 10), R("#9ff8ee"), emit=True, ol=False)
    for i in range(6): c.add(ell(hx + 20 + (i % 3) * 14, hy + 30 + jaw + i * 7, 1.8, 2.6), R("#bff8f0"), emit=True, ol=False)   # drips
    return c

def tree(pose, p):
    c = Canvas(); sway = {"idle": 0, "walk": 6, "tele": -4, "hurt": -10}[pose]; up = {"tele": 1.0}.get(pose, 0)
    bark = R("#5a3a22"); dk = R("#3a2414"); cx = CX
    for i in range(9):   # roots, some with sap glow
        a = math.pi * (0.06 + 0.88 * i / 8); pts = [(cx + math.cos(a) * 14, G - 24)]
        for j in range(1, 7): pts.append((cx + math.cos(a) * (14 + j * 19), G - 24 + math.sin(a) * j * 4 + (j % 2) * 3))
        c.add(curve(pts, 13 - i * 0.7), dk, tex="rough")
        if i % 3 == 0: c.add(curve(pts[1:5], 1.6), R("#a0ff58"), emit=True, ol=False)
    top_y = G - 190
    trunk = [(cx - 36, G - 18), (cx - 28, G - 90), (cx - 22 + sway * 0.3, top_y + 20), (cx + 22 + sway * 0.3, top_y + 20), (cx + 30, G - 90), (cx + 38, G - 18), (cx, G + 2)]
    c.add(poly(trunk), bark, tex="rough")
    for k in range(9): c.add(curve([(cx - 28 + k * 7, G - 16), (cx - 22 + k * 6 + sway * 0.1, G - 100), (cx - 18 + k * 5 + sway * 0.3, top_y + 30)], 1.6), dk, ol=False, bias=-0.1, noise=0, tex="rough")
    for (kx, ky, kr) in ((-18, 90, 6), (20, 70, 5), (-12, 150, 4), (16, 130, 7)):    # bark knots
        c.add(ell(cx + kx, G - ky, kr, kr * 1.3), dk, tex="rough"); c.add(ell(cx + kx, G - ky, kr * 0.5, kr * 0.7), R("#2a1808"), ol=False)
    for k in range(3): c.add(curve([(cx - 22 + k * 22, G - 60 - k * 30), (cx - 10 + k * 20, G - 110 - k * 20), (cx - 18 + k * 22 + sway * 0.2, G - 150 - k * 14)], 1.8), R("#a0ff58"), emit=True, ol=False)   # sap veins
    for sd in (-1, 1):
        for j in range(3):
            base = (cx + sd * 18, G - 120 - j * 24)
            tip = (cx + sd * (60 + j * 22) + sway, G - 150 - j * 40 - (28 * up) - math.sin(j + sd) * 6)
            c.add(curve([base, ((base[0] + tip[0]) / 2, base[1] - 20), tip], 12 - j * 2.5), bark, tex="rough")
            for tq in range(3): c.add(poly([(base[0] + sd * (14 + tq * 14), base[1] - 8 - tq * 4), (base[0] + sd * (18 + tq * 14), base[1] - 20 - tq * 4), (base[0] + sd * (22 + tq * 14), base[1] - 8 - tq * 4)]), R("#7a5a30"), tex="metal")  # thorns
            for q in range(5):
                lx = tip[0] + (q - 2) * 9 + sd * q * 2; ly = tip[1] - 6 + (q % 2) * 8 - abs(q - 2) * 3
                c.add(ell(lx, ly, 14, 11), R("#3f7a2a") if q % 2 else R("#2f6a22"), tex="rough", noise=0.04)
                for lf in range(4): c.add(poly([(lx - 6 + lf * 4, ly + 2), (lx - 4 + lf * 4, ly - 8), (lx - 1 + lf * 4, ly + 2)]), R("#5aa03a"), ol=False, bias=0.05, noise=0)   # leaf shapes
    for q in range(10):
        a = q * 0.65; c.add(ell(cx + sway * 0.5 + math.cos(a) * 36, top_y - 16 + math.sin(a) * 21, 25, 20), R("#3f7a2a") if q % 2 else R("#2c6420"), tex="rough", noise=0.04)
    c.add(ell(cx + sway * 0.5, top_y - 24, 30, 23), R("#4f8c32"), tex="rough", noise=0.04)
    for q in range(14): c.add(poly([(cx - 40 + q * 6 + sway * 0.5, top_y - 38 + (q % 3) * 6), (cx - 38 + q * 6 + sway * 0.5, top_y - 50 + (q % 3) * 6), (cx - 35 + q * 6 + sway * 0.5, top_y - 38 + (q % 3) * 6)]), R("#6ab848"), ol=False, bias=0.1, noise=0)
    for dx in (-11, 11): c.add(poly([(cx + dx - 7, G - 142), (cx + dx + 7, G - 147), (cx + dx + 2, G - 131)]), R("#ffe040"), emit=True, ol=False)   # eyes
    c.add(poly([(cx - 5, G - 128), (cx + 5, G - 128), (cx, G - 120)]), dk)                                                                      # nose
    c.add(curve([(cx - 14, G - 112), (cx, G - 104 + (6 if pose == "tele" else 0)), (cx + 14, G - 112)], 3.4), DARK, ol=False)                 # mouth
    for k in range(6): c.add(poly([(cx - 12 + k * 5, G - 111), (cx - 10 + k * 5, G - 105), (cx - 8 + k * 5, G - 111)]), R("#d8c8a0"), ol=False, noise=0)
    big = 1.0 + (0.45 if pose == "tele" else 0)
    c.add(poly([(cx - 16, G - 94), (cx, G - 110), (cx + 16, G - 94), (cx + 14, G - 50), (cx, G - 42), (cx - 14, G - 50)]), ramp("#140a04"), ol=True, noise=0)
    c.add(ell(cx, G - 76, 12 * big, 15 * big), R("#9cff50"), emit=True, ol=False)
    for k in range(4): c.add(curve([(cx - 15 + k * 10, G - 95 + abs(k - 1.5) * 4), (cx - 16 + k * 10.6, G - 72), (cx - 15 + k * 10, G - 49 - abs(k - 1.5) * 3)], 3.4), bark, tex="rough")   # rib cage over the heart
    for k in range(5): c.add(curve([(cx - 32 + k * 16, top_y + 10), (cx - 36 + k * 16 + sway * 0.3, top_y + 42), (cx - 32 + k * 16, top_y + 70)], 2.2), R("#2c6420"), ol=False, noise=0)   # moss
    for i in range(7): c.add(ell(cx - 90 + i * 30, top_y - 52 - (i % 3) * 14, 2.4, 2.4), R("#d8ff70"), emit=True, ol=False)
    for i in range(4):   # mushrooms at the base
        mx = cx - 52 + i * 34; c.add(limb((mx, G - 6), (mx, G - 16), 4, 3.4), R("#b8a890")); c.add(ell(mx, G - 17, 7, 4.5), R("#a04a3a"), tex="cloth"); c.add(ell(mx - 2, G - 18, 1.4, 1.2), R("#ece4c8"), ol=False)
    return c

BOSSES = {
 "gate_warden": (humanoid, dict(body="#3a3a48", cloth="#26252f", legs="#2a2933", plate="#4a4a5c", pauld="#585870", spikes=True, trim="#c0a060", head="horned", hcol="#454556", eye="#ff5a20", weapon="sword", wcol="#aaa8b8", belt=True, core="#ff5a20", cracks="#ff6a20", faulds="#32313c", wide=1.5, s=1.85, skin="#454556", hs=0.95)),
 "tide_leviathan": (leviathan, {}),
 "heart_tree": (tree, {}),
 "storm_archon": (humanoid, dict(body="#dcdcf0", cloth="#b8bcdc", robe=True, torso="#c8ccec", sleeve="#c8ccec", trim="#f0c860", head="helm", hcol="#e0e4f8", eye="#80d0ff", weapon="staff", wcol="#90c8ff", wings="#b0c8ff", halo="#fff0a0", orbit="#a0d0ff", float=0, hs=0.9, wide=1.3, s=1.85, skin="#dcdcf0")),
 "god_king": (humanoid, dict(body="#2a2230", cloth="#1c1620", legs="#221c28", plate="#2e2536", pauld="#caa24a", spikes=True, trim="#f0c050", head="horned", hcol="#2e2536", eye="#ff3040", weapon="sword", wcol="#d8d0e8", broken_halo="#f0c050", cape="#6a0a1a", belt=True, cracks="#ff3040", core="#ff3040", wide=1.55, s=1.95, skin="#2e2536", hs=0.95)),
}

def bake(only=()):
    os.makedirs(OUT, exist_ok=True)
    for bid, (fn, params) in BOSSES.items():
        if only and bid not in only: continue
        pe.rng = np.random.default_rng(sum(map(ord, bid)))
        frames = [fn(pose, params).render() for pose in POSES]
        un = np.any([np.array(f)[..., 3] > 0 for f in frames], axis=0); ys, xs = np.where(un)
        box = (max(xs.min() - 4, 0), max(ys.min() - 4, 0), min(xs.max() + 5, W * K), (G + 3) * K)
        for i, f in enumerate(frames): f.crop(box).save(os.path.join(OUT, f"{bid}_{i}.png"))
        print(bid, frames[0].crop(box).size)
    from PIL import Image
    rev = os.path.join(os.path.dirname(__file__), "_review"); os.makedirs(rev, exist_ok=True)
    sheet = Image.new("RGBA", (5 * 640, 620), (40, 34, 40, 255))
    for i, b in enumerate(BOSSES):
        im = Image.open(os.path.join(OUT, f"{b}_{0 if i % 2 else 2}.png")); sheet.paste(im, (i * 640 + 10, 610 - im.height), im)
    sheet.resize((1600, 310)).save(os.path.join(rev, "bosses_sheet.png"))

if __name__ == "__main__":
    bake(sys.argv[1:])
