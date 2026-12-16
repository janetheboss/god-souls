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
    body = "#2a7a8a"; bd = R(body); belly = R("#8ad0c0"); fin = R("#1c5a78")
    n = 16; pts = []
    for i in range(n):
        t = i / (n - 1); x = 36 + t * 190; y = G - 54 - 38 * math.sin(t * 3.4 + ph) * (1 - 0.2 * t) - t * 14
        pts.append((x, y, 11 + 20 * t ** 0.8))
    for i, (x, y, r) in enumerate(pts):   # tail -> head; later segments overlap earlier
        c.add(poly([(x - r * 0.55, y - r * 1.1), (x, y - r * 2.0 - (i % 2) * 5), (x + r * 0.7, y - r * 1.1)]), fin, tex="cloth")   # dorsal spike
        c.add(ell(x, y, r * 0.95, r), bd, noise=0.1, tex="scale")
        c.add(ell(x + 1, y + r * 0.45, r * 0.75, r * 0.45), belly, tex="cloth")
        if i % 3 == 1: c.add(ell(x, y - r * 0.2, 2.6, 2.6), R("#9ff8ee"), emit=True, ol=False)
    # fins
    x, y, r = pts[-4]
    c.add(poly([(x, y + r * 0.3), (x - 22, y + r * 1.6 + 8), (x + 12, y + r * 1.1)]), fin, tex="cloth")
    hx, hy, hr = pts[-1]; lift = {"idle": 0, "walk": -4, "tele": -22, "hurt": 8}[pose]
    hy += lift; jaw = {"idle": 7, "walk": 9, "tele": 30, "hurt": 3}[pose]
    c.add(poly([(hx - 10, hy - 26), (hx + 14, hy - 62 - (6 if pose == "tele" else 0)), (hx + 28, hy - 20)]), fin, tex="cloth")  # crest
    c.add(poly([(hx - 20, hy + 8), (hx + 4, hy + 18 + jaw * 0.6), (hx + 52, hy + 14 + jaw), (hx + 60, hy + 6 + jaw * 0.9), (hx + 20, hy + 6)]), R("#1c5a68"), tex="rough")   # lower jaw
    for k in range(6): c.add(poly([(hx + 10 + k * 8, hy + 12 + jaw * 0.8), (hx + 13 + k * 8, hy + 4 + jaw * 0.2), (hx + 16 + k * 8, hy + 12 + jaw * 0.8)]), R("#eee6d6"), ol=False, noise=0)
    c.add(poly([(hx - 18, hy - 22), (hx + 48, hy - 20), (hx + 66, hy - 4), (hx + 62, hy + 6), (hx + 8, hy + 8), (hx - 20, hy + 12)]), bd, tex="scale")   # upper head/snout
    c.add(poly([(hx - 14, hy - 12), (hx + 34, hy - 18), (hx + 60, hy - 2), (hx + 10, hy + 4)]), R("#2f8e9e"), bias=0.1, tex="scale", ol=False)
    for k in range(6): c.add(poly([(hx + 14 + k * 8, hy + 6), (hx + 17 + k * 8, hy + 14 + jaw * 0.35), (hx + 20 + k * 8, hy + 6)]), R("#eee6d6"), ol=False, noise=0)
    c.add(ell(hx + 20, hy - 12, 8, 6), R("#e8e0a0")); c.add(ell(hx + 22, hy - 12, 3.2, 4.4), DARK, ol=False)
    c.add(ell(hx + 22, hy - 12, 1.5, 1.5), R("#ffe040"), emit=True, ol=False)
    c.add(curve([(hx + 4, hy - 20), (hx + 14, hy - 56), (hx + 48, hy - 56)], 3), DARK)   # lure
    c.add(ell(hx + 48, hy - 56, 8, 8), R("#9ff8ee"), emit=True, ol=False)
    if pose == "tele": c.add(ell(hx + 64, hy + 10 + jaw * 0.5, 9, 9), R("#9ff8ee"), emit=True, ol=False)
    return c

def tree(pose, p):
    c = Canvas(); sway = {"idle": 0, "walk": 6, "tele": -4, "hurt": -10}[pose]; up = {"tele": 1.0}.get(pose, 0)
    bark = R("#5a3a22"); dk = R("#3a2414"); leaf = R("#3f7a2a")
    cx = CX
    for i in range(7):   # roots
        a = math.pi * (0.1 + 0.8 * i / 6); pts = [(cx + math.cos(a) * 14, G - 24)]
        for j in range(1, 6): pts.append((cx + math.cos(a) * (14 + j * 20) , G - 24 + math.sin(a) * j * 5 + (j % 2) * 3))
        c.add(curve(pts, 12 - i * 0.6), dk, tex="rough")
    top_y = G - 190
    trunk = [(cx - 34, G - 18), (cx - 26, G - 90), (cx - 20 + sway * 0.3, top_y + 20), (cx + 20 + sway * 0.3, top_y + 20), (cx + 28, G - 90), (cx + 36, G - 18), (cx, G + 2)]
    c.add(poly(trunk), bark, tex="rough")
    for k in range(7): c.add(curve([(cx - 24 + k * 8, G - 16), (cx - 20 + k * 7 + sway * 0.1, G - 100), (cx - 17 + k * 6 + sway * 0.3, top_y + 30)], 1.6), dk, ol=False, bias=-0.1, noise=0, tex="rough")
    # branches both sides, leaf clusters at tips
    for sd in (-1, 1):
        for j in range(3):
            base = (cx + sd * 18, G - 120 - j * 24)
            tip = (cx + sd * (60 + j * 22) + sway, G - 150 - j * 40 - (28 * up) - math.sin(j + sd) * 6)
            c.add(curve([base, ((base[0] + tip[0]) / 2, base[1] - 20), tip], 12 - j * 2.5), bark, tex="rough")
            for q in range(5):
                c.add(ell(tip[0] + (q - 2) * 9 + sd * q * 2, tip[1] - 6 + (q % 2) * 8 - abs(q - 2) * 3, 14, 11), R("#3f7a2a") if q % 2 else R("#2f6a22"), tex="rough", noise=0.12)
    # crown canopy
    for q in range(9):
        a = q * 0.7; c.add(ell(cx + sway * 0.5 + math.cos(a) * 34, top_y - 16 + math.sin(a) * 20, 24, 20), R("#3f7a2a") if q % 2 else R("#2c6420"), tex="rough", noise=0.14)
    c.add(ell(cx + sway * 0.5, top_y - 24, 28, 22), R("#4f8c32"), tex="rough", noise=0.14)
    # face + heart
    for dx in (-10, 10): c.add(poly([(cx + dx - 6, G - 140), (cx + dx + 6, G - 144), (cx + dx + 2, G - 132)]), R("#ffe040"), emit=True, ol=False)
    c.add(curve([(cx - 12, G - 112), (cx, G - 106), (cx + 12, G - 112)], 3), DARK, ol=False)
    big = 1.0 + (0.45 if pose == "tele" else 0)
    c.add(poly([(cx - 14, G - 92), (cx, G - 108), (cx + 14, G - 92), (cx + 12, G - 52), (cx, G - 44), (cx - 12, G - 52)]), ramp("#1a0e06"), ol=True, noise=0)   # cavity
    c.add(ell(cx, G - 76, 11 * big, 14 * big), R("#9cff50"), emit=True, ol=False)
    for k in range(4): c.add(curve([(cx - 30 + k * 20, top_y + 10), (cx - 34 + k * 20 + sway * 0.3, top_y + 40), (cx - 30 + k * 20, top_y + 62)], 2), R("#2c6420"), ol=False, noise=0)   # vines
    for i in range(6): c.add(ell(cx - 80 + i * 32, top_y - 50 - (i % 3) * 14, 2.4, 2.4), R("#d8ff70"), emit=True, ol=False)
    return c

BOSSES = {
 "gate_warden": (humanoid, dict(body="#3a3a48", cloth="#26252f", legs="#2a2933", plate="#4a4a5c", pauld="#585870", spikes=True, trim="#c0a060", head="horned", hcol="#454556", eye="#ff5a20", weapon="sword", wcol="#aaa8b8", belt=True, core="#ff5a20", cracks="#ff6a20", faulds="#32313c", wide=1.5, s=1.85, skin="#454556", hs=0.95)),
 "tide_leviathan": (leviathan, {}),
 "heart_tree": (tree, {}),
 "storm_archon": (humanoid, dict(body="#dcdcf0", cloth="#b8bcdc", robe=True, torso="#c8ccec", sleeve="#c8ccec", trim="#f0c860", head="helm", hcol="#e0e4f8", eye="#80d0ff", weapon="staff", wcol="#90c8ff", wings="#b0c8ff", halo="#fff0a0", orbit="#a0d0ff", float=0, hs=0.9, wide=1.3, s=1.85, skin="#dcdcf0")),
 "god_king": (humanoid, dict(body="#2a2230", cloth="#1c1620", legs="#221c28", plate="#2e2536", pauld="#caa24a", spikes=True, trim="#f0c050", head="horned", hcol="#2e2536", eye="#ff3040", weapon="sword", wcol="#d8d0e8", broken_halo="#f0c050", cape="#6a0a1a", belt=True, cracks="#ff3040", core="#ff3040", wide=1.55, s=1.95, skin="#2e2536", hs=0.95)),
}

def bake():
    os.makedirs(OUT, exist_ok=True)
    for bid, (fn, params) in BOSSES.items():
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
    bake()
