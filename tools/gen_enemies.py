"""Generates 20 floor-themed pixel-art enemies (art/enemies/<id>_0..3.png = idle, walk, telegraph, hurt).
Run: python tools/gen_enemies.py   (needs pillow, numpy, scipy)"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import pixel_engine as pe
from pixel_engine import Canvas, ramp, poly, ell, line, limb, curve, arcmask, W, H, G, CX, K

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "enemies")
TOOLS = os.path.dirname(__file__)
POSES = ["idle", "walk", "tele", "hurt"]
GOLD = ramp("#d9a83a"); STEEL = ramp("#6b6a78"); DARK = ramp("#2a2530"); BONE = ramp("#cfc3a8")
EMB = ramp("#ff7a22"); 

def R(c): return ramp(c) if isinstance(c, str) else c
def P(*a): return [np.array(x, float) for x in a]

# ---------------------------------------------------------------- weapons
def weapon(c, kind, hand, ang, s, col, pose):
    hx, hy = hand; d = np.array([math.cos(ang), math.sin(ang)]); n = np.array([-d[1], d[0]])
    if kind == "sword":
        L = 40 * s; tip = hand + d * L
        c.add(poly([hand + n * 2.5 * s, hand + d * L * 0.9 + n * 2 * s, tip, hand + d * L * 0.9 - n * 2 * s, hand - n * 2.5 * s]), R(col or STEEL))
        c.add(line(hand - n * 6 * s, hand + n * 6 * s, 3 * s), GOLD)
    elif kind == "club":
        L = 34 * s; c.add(limb(hand, hand + d * L, 4 * s, 10 * s), R(col or "#6b4a2a"))
        for t in (0.6, 0.8, 0.95): c.add(poly([hand + d * L * t + n * 5 * s, hand + d * (L * t + 5 * s), hand + d * L * t - n * 5 * s]), R("#b0a890"))
    elif kind == "polearm":
        L = 70 * s; tip = hand + d * L * 0.75
        c.add(line(hand - d * L * 0.3, hand + d * L * 0.72, 3 * s), R("#4a3a2e"))
        c.add(poly([hand + d * L * 0.7 + n * 5 * s, tip + d * 14 * s, hand + d * L * 0.7 - n * 5 * s]), R(col or STEEL))
        c.add(poly([hand + d * L * 0.7, hand + d * L * 0.6 + n * 9 * s, hand + d * L * 0.65]), R(col or STEEL))
    elif kind == "staff":
        L = 62 * s; top = hand + d * L * 0.6; bot = hand - d * L * 0.4
        c.add(line(bot, top, 3 * s), R("#4a3a2e"))
        c.add(arcmask(top, 5 * s, 0, 6.28, 2 * s), GOLD)
        big = 1.0 + (0.7 if pose == "tele" else 0)
        c.add(ell(top[0], top[1], 4.5 * s * big, 4.5 * s * big), R(col or EMB), emit=True)
    elif kind == "bow":
        c.add(curve([hand + d * 26 * s + n * 0, hand + n * 9 * s + d * 17 * s, hand + n * 12 * s, hand + n * 9 * s - d * 17 * s, hand - d * 26 * s], 3 * s), R("#5a3a22"))
        c.add(line(hand + d * 26 * s, hand - d * 26 * s, 1), R("#d8d0c0"), ol=False, noise=0)
        if pose == "tele": c.add(line(hand, hand + n * 30 * s, 2), R("#ffb040"), emit=True, ol=False)
    elif kind == "trident":
        L = 56 * s; top = hand + d * L * 0.7
        c.add(line(hand - d * L * 0.3, top, 3 * s), R("#3a5a5a"))
        for o in (-6, 0, 6): c.add(limb(top + n * o * s, top + n * o * s + d * (14 if o == 0 else 10) * s, 2.5 * s, 1.5 * s), R("#9fd8d0"))
        c.add(line(top - n * 6 * s, top + n * 6 * s, 2.5 * s), R("#9fd8d0"))
    elif kind == "chain":
        pts = [hand + np.array([math.sin(i * 0.9 + (1 if pose == "walk" else 0)) * 4 * s + i * 1.5, i * 7 * s]) for i in range(6)]
        for p in pts: c.add(arcmask(p, 3 * s, 0, 6.28, 1.6 * s), R("#9a9aa8"), noise=0)
        c.add(ell(pts[-1][0], pts[-1][1] + 5 * s, 6 * s, 6 * s), R(STEEL), noise=0.2)

# ---------------------------------------------------------------- heads
def head(c, kind, pos, s, pose, col, col2=None):
    x, y = pos; eye = EMB if col2 is None else R(col2)
    if kind == "skull":
        c.add(ell(x, y, 9 * s, 10 * s), BONE); c.add(poly([(x - 6 * s, y + 6 * s), (x + 6 * s, y + 6 * s), (x + 4 * s, y + 13 * s), (x - 4 * s, y + 13 * s)]), BONE)
        for dx in (-4, 4): c.add(ell(x + dx * s + 1, y, 2.5 * s, 3 * s), DARK); c.add(ell(x + dx * s + 1, y, 1.2 * s, 1.2 * s), eye, emit=True, ol=False)
        for k in range(5): c.add(line((x - 4 * s + k * 2 * s, y + 8 * s), (x - 4 * s + k * 2 * s, y + 11.5 * s), 0.9), DARK, ol=False, noise=0)   # teeth
    elif kind == "hood":
        c.add(poly([(x - 11 * s, y + 12 * s), (x - 9 * s, y - 6 * s), (x, y - 15 * s), (x + 9 * s, y - 6 * s), (x + 11 * s, y + 12 * s), (x, y + 8 * s)]), R(col))
        c.add(ell(x + 2 * s, y + 1 * s, 6 * s, 7 * s), ramp("#07050a"), ol=False, noise=0)
        for dx in (-2, 5): c.add(ell(x + dx * s + 1, y, 1.6 * s, 1.2 * s), eye, emit=True, ol=False)
    elif kind == "helm":
        c.add(ell(x, y, 10 * s, 11 * s), R(col)); c.add(poly([(x - 10 * s, y + 3 * s), (x + 10 * s, y + 3 * s), (x + 8 * s, y + 13 * s), (x - 8 * s, y + 13 * s)]), R(col))
        for sd in (-1, 1): c.add(poly([(x + sd * 9 * s, y + 3 * s), (x + sd * 6 * s, y + 3 * s), (x + sd * 4 * s, y + 14 * s), (x + sd * 8 * s, y + 12 * s)]), R(col), tex="metal")
        c.add(line((x, y - 11 * s), (x, y + 1 * s), 1.6 * s), GOLD, emit=True, ol=False)   # brow ridge
        c.add(poly([(x - 2 * s, y + 1 * s), (x + 2 * s, y + 1 * s), (x + 1 * s, y + 9 * s), (x - 1 * s, y + 9 * s)]), R(col), tex="metal")   # nasal
        c.add(line((x - 7 * s, y + 1 * s), (x + 8 * s, y + 1 * s), 2.5 * s), ramp("#07050a"), ol=False, noise=0)
        c.add(line((x - 4 * s, y + 1 * s), (x + 7 * s, y + 1 * s), 1.4 * s), eye, emit=True, ol=False)
    elif kind == "fish":
        c.add(ell(x, y, 12 * s, 9 * s), R(col)); c.add(poly([(x + 8 * s, y - 4 * s), (x + 18 * s, y + 1 * s), (x + 8 * s, y + 6 * s)]), R(col))
        mouth = 3 + (5 if pose == "tele" else 0)
        c.add(poly([(x + 6 * s, y + 2 * s), (x + 17 * s, y + 3 * s), (x + 7 * s, y + (2 + mouth) * s)]), ramp("#1a0a14"), ol=False)
        c.add(ell(x + 2 * s, y - 3 * s, 3 * s, 3 * s), ramp("#e8e0a0")); c.add(ell(x + 3 * s, y - 3 * s, 1.2 * s, 1.5 * s), DARK, ol=False)
        c.add(poly([(x - 4 * s, y - 9 * s), (x, y - 17 * s), (x + 6 * s, y - 8 * s)]), R(col2 or col)); c.add(poly([(x - 10 * s, y - 2 * s), (x - 18 * s, y - 6 * s), (x - 11 * s, y + 5 * s)]), R(col2 or col))
    elif kind == "mushroom":
        c.add(ell(x, y + 3 * s, 7 * s, 8 * s), ramp("#b8a890"))
        for dx in (-3, 4): c.add(ell(x + dx * s, y + 3 * s, 1.5 * s, 2 * s), eye, emit=True, ol=False)
        c.add(poly([(x - 20 * s, y - 2 * s), (x - 14 * s, y - 14 * s), (x, y - 20 * s), (x + 14 * s, y - 14 * s), (x + 20 * s, y - 2 * s), (x, y - 5 * s)]), R(col))
        for dx, dy, r in ((-9, -10, 3), (4, -14, 3.5), (11, -8, 2.5), (-1, -8, 2)): c.add(ell(x + dx * s, y + dy * s, r * s, r * s), ramp("#ece4c8"), ol=False)
    elif kind == "wood":
        c.add(ell(x, y, 9 * s, 11 * s), R(col)); c.add(poly([(x - 5 * s, y + 3 * s), (x + 6 * s, y + 3 * s), (x, y + 13 * s)]), R(col))
        for dx in (-4, 4): c.add(poly([(x + dx * s - 2.5 * s, y - 2 * s), (x + dx * s + 2.5 * s, y - 2 * s), (x + dx * s, y + 3 * s)]), eye, emit=True, ol=False)
        for sd in (-1, 1):
            c.add(curve([(x + sd * 5 * s, y - 8 * s), (x + sd * 9 * s, y - 18 * s), (x + sd * 15 * s, y - 22 * s)], 2.5 * s), ramp("#5a3a20"))
            c.add(curve([(x + sd * 9 * s, y - 18 * s), (x + sd * 7 * s, y - 25 * s)], 2 * s), ramp("#5a3a20"))
    elif kind == "horned":
        head(c, "helm", pos, s, pose, col, col2)
        for sd in (-1, 1): c.add(curve([(x + sd * 8 * s, y - 6 * s), (x + sd * 16 * s, y - 12 * s), (x + sd * 14 * s, y - 24 * s)], 4 * s), BONE)

# ---------------------------------------------------------------- humanoid
def muscle(a, b, w0, w1, bulge=1.2, at=0.4):
    """Tapered limb with a muscle bulge (bicep/calf) at fraction `at` along a->b."""
    a = np.array(a, float); b = np.array(b, float); d = b - a; n = np.linalg.norm(d) + 1e-6; q = np.array([-d[1], d[0]]) / n
    wm = (w0 + (w1 - w0) * at) * bulge; m = a + d * at
    pts = [a + q * w0 / 2, m + q * wm / 2, b + q * w1 / 2, b - q * w1 / 2, m - q * wm / 2, a - q * w0 / 2]
    return poly(pts) | ell(a[0], a[1], w0 / 2.1, w0 / 2.1) | ell(b[0], b[1], w1 / 2.1, w1 / 2.1)

def hand(c, pos, s, col, side=1):
    """Palm + three fingers + thumb."""
    x, y = pos; r = R(col)
    c.add(ell(x, y + 2 * s, 3.6 * s, 4.2 * s), r)
    for k in range(3): c.add(limb((x - 2 * s + k * 2.2 * s, y + 4 * s), (x - 2.6 * s + k * 2.6 * s + side * 0.6 * s, y + 8.5 * s), 1.9 * s, 1.5 * s), r, ol=False)
    c.add(limb((x + side * 2.6 * s, y + 1 * s), (x + side * 5.2 * s, y + 4.4 * s), 2 * s, 1.5 * s), r, ol=False)

def zig(x0, x1, y, n, depth, seed=0):
    """Ragged hem points from x0..x1 at height y (list of points, left to right)."""
    out = []
    for i in range(n * 2 + 1):
        x = x0 + (x1 - x0) * i / (n * 2)
        out.append((x, y + (depth if i % 2 else 0) * (0.6 + 0.4 * ((i * 7 + seed) % 3) / 2)))
    return out

def humanoid(pose, p):
    s = p.get("s", 1.0); c = Canvas(); wide = p.get("wide", 1.0)
    thin = bool(p.get("ribs")); armored = bool(p.get("plate")); robe = bool(p.get("robe")); flo = p.get("float", 0)
    stride = {"idle": 0, "walk": 1, "tele": 0.2, "hurt": -0.3}[pose]
    lean = {"idle": 0, "walk": 2, "tele": -3, "hurt": -6}[pose] * s
    bob = {"idle": 0, "walk": -2, "tele": 3, "hurt": 2}[pose]
    hipy = G - 46 * s + bob - flo
    hip = np.array([CX + lean * 0.3, hipy]); neck = np.array([CX + lean, hipy - 36 * s]); hd = neck + np.array([2 * s, -9 * s])
    body = p["body"]; cloth = p["cloth"]; skin = p.get("skin", body); trim = p.get("trim", GOLD); tw = 14 * s * wide
    legc = p.get("legs", cloth); armor = p.get("plate"); lw = 0.62 if thin else 1.0
    # ---- back layers
    if p.get("wings"):
        fl = 1.25 if pose == "walk" else 1.0
        for sd in (-1, 1):
            base = neck + np.array([sd * 6 * s, 6 * s])
            c.add(poly([base, neck + np.array([sd * 50 * s * fl, -34 * s]), neck + np.array([sd * 56 * s * fl, -8 * s]), neck + np.array([sd * 50 * s, 14 * s]), neck + np.array([sd * 38 * s, 32 * s]), neck + np.array([sd * 10 * s, 28 * s])]), R(p["wings"]), noise=0.1, tex="cloth")
            for k in range(1, 5):   # feather ribs
                c.add(line(base + np.array([sd * 4 * s, k * 3 * s]), neck + np.array([sd * (46 - k * 4) * s * fl, (-30 + k * 12) * s]), 1.3), R(p["wings"]), ol=False, bias=-0.12, noise=0)
    if p.get("cape"):
        sway = math.sin(stride * 2 + 1) * 4 + lean * -0.5; by0 = G - 2
        top = [neck + np.array([-13 * s, 4]), neck + np.array([13 * s, 4])]
        pts = top + [np.array(q) for q in zig(CX + 22 * s + sway, CX - 30 * s + sway * 1.4 - 6, by0, 4, 8 * s)]
        c.add(poly(pts), R(p["cape"]), noise=0.1, tex="cloth")
        for k in range(3): c.add(line(neck + np.array([(-6 + k * 7) * s, 12 * s]), (CX + (-14 + k * 14) * s + sway, by0 - 6), 1.5), R(p["cape"]), ol=False, bias=-0.2, noise=0)
    # ---- back arm
    sh_b = neck + np.array([-14 * s * wide, 8 * s]); sh_f = neck + np.array([14 * s * wide, 8 * s])
    elb_b = sh_b + np.array([-5 * s, 14 * s]); hand_b = elb_b + np.array([-3 * s - stride * 3, 14 * s])
    sleeve = R(p.get("sleeve", skin)) if not robe else R(p.get("sleeve", cloth))
    c.add(muscle(sh_b, elb_b, 9.5 * s * lw, 7 * s * lw, 1.22, 0.35), sleeve, tex="cloth" if robe else "rough"); c.add(muscle(elb_b, hand_b, 7.5 * s * lw, 5 * s * lw, 1.25, 0.3), sleeve, tex="cloth" if robe else "rough")
    if armored: c.add(limb(elb_b + (hand_b - elb_b) * 0.25, hand_b - (hand_b - elb_b) * 0.1, 8 * s, 7 * s), R(armor), tex="metal")
    hand(c, hand_b, s, p.get("hand", skin), -1)
    # ---- legs / robe
    if robe:
        sway = math.sin(stride * 2) * 3
        hem = [np.array(q) for q in zig(CX + 22 * s * wide, CX - 22 * s * wide, G - 1, 4, 5 * s, 2)]
        c.add(poly([neck + np.array([-tw, 8]), neck + np.array([tw, 8]), *hem]), R(cloth), noise=0.1, tex="cloth")
        for k in range(5):   # drapery folds
            x = -14 + k * 7
            c.add(curve([(neck[0] + x * 0.5 * s, neck[1] + 22 * s), (CX + x * 1.1 * s + sway * 0.3, G - 40 * s), (CX + x * 1.5 * s + sway, G - 3)], 1.6), R(cloth), ol=False, bias=-0.22 if k % 2 else 0.12, noise=0, tex="cloth")
        c.add(poly([(CX - 6 * s + sway, G - 3), (CX + 8 * s + sway, G - 3), (CX + 8 * s + sway, G + 1), (CX - 6 * s + sway, G + 1)]), R(DARK))
    elif flo:
        tail = [hip + np.array([-12 * s, -4]), hip + np.array([12 * s, -4]), hip + np.array([6 * s, 30 * s]), hip + np.array([1 * s, 46 * s]), hip + np.array([-3 * s, 30 * s])]
        c.add(poly(tail), R(cloth), noise=0.1, tex="cloth")
        for k in range(3): c.add(line(hip + np.array([(-6 + k * 6) * s, 0]), hip + np.array([(-2 + k * 2) * s, 36 * s]), 1.5), R(cloth), ol=False, bias=-0.2, noise=0)
    else:
        for sd in (1, -1):    # far leg first, so the near leg overlaps
            fx = CX + sd * 7 * s + stride * sd * 13 * s; lift = max(0, -sd * stride) * 7 * s; fy = G - lift
            hp = hip + np.array([sd * 5 * s, 2 * s]); knee = hp + (np.array([fx, fy - 3]) - hp) * 0.5 + np.array([4 * s + lift * 0.4, -lift * 0.3])
            ankle = np.array([fx, fy - 5 * s])
            c.add(muscle(hp, knee, 14.5 * s * lw, 9.5 * s * lw, 1.18, 0.35), R(legc), tex="rough" if thin or not armored else "cloth")
            c.add(muscle(knee, ankle, 9.5 * s * lw, 5.8 * s * lw, 1.42, 0.28), R(legc))
            if armored or p.get("greaves"):
                c.add(limb(knee + (ankle - knee) * 0.12, ankle, 9 * s, 7 * s), R(p.get("greaves", armor)), tex="metal")
                c.add(ell(knee[0] + 1.5 * s, knee[1], 6.5 * s, 6 * s), R(p.get("greaves", armor)), tex="metal")
                c.add(line(knee + np.array([-3 * s, -3 * s]), knee + np.array([5 * s, 3 * s]), 1.1), R(trim), emit=True, ol=False)
            bt = R(p.get("boots", DARK))
            c.add(poly([ankle + np.array([-4.5 * s, -3 * s]), ankle + np.array([4.5 * s, -3 * s]), (fx + 5 * s, fy - 3 * s), (fx + 11 * s, fy - 1 * s), (fx + 11 * s, fy + 1), (fx - 5 * s, fy + 1)]), bt, tex="cloth")
            c.add(line(ankle + np.array([-4.5 * s, -1 * s]), ankle + np.array([4.5 * s, -1 * s]), 2 * s), R(trim if armored else bt), ol=False, noise=0)
    # ---- torso
    if not robe:
        torso = [neck + np.array([-tw * 0.7, 3 * s]), neck + np.array([-tw, 9 * s]), neck + np.array([-tw * 0.92, 19 * s]), hip + np.array([-tw * 0.6, 1 * s]), hip + np.array([tw * 0.6, 1 * s]), neck + np.array([tw * 0.92, 19 * s]), neck + np.array([tw, 9 * s]), neck + np.array([tw * 0.7, 3 * s])]
        c.add(poly(torso), R(p.get("torso", body)), noise=0.1, tex="cloth" if not thin else "rough")
        if thin:
            for i in range(5): c.add(curve([neck + np.array([-tw * 0.7, (9 + i * 5.5) * s]), neck + np.array([0, (12 + i * 5.5) * s]), neck + np.array([tw * 0.7, (9 + i * 5.5) * s])], 1.5), ramp("#0a0608"), ol=False, noise=0, bias=-0.3)
            c.add(line(neck + np.array([0, 4 * s]), neck + np.array([0, 33 * s]), 2.5 * s), R(p.get("torso", body)), bias=0.1)
        if p.get("loin") or armored or p.get("faulds"):   # hanging strips from the hip
            fc = R(p.get("loin") or p.get("faulds") or cloth)
            for k in range(5):
                x = (-9 + k * 4.5) * s * (1 if not wide > 1.3 else 1.3); ln = (20 + (k % 2) * 7 + math.sin(stride * 2 + k) * 2) * s
                c.add(poly([hip + np.array([x - 3 * s, 0]), hip + np.array([x + 3 * s, 0]), hip + np.array([x + 2.5 * s, ln]), hip + np.array([x, ln + 5 * s]), hip + np.array([x - 2.5 * s, ln])]), fc, tex="cloth" if not armored else "metal")
    else:
        c.add(poly([neck + np.array([-tw * 0.8, 3 * s]), neck + np.array([-tw, 9 * s]), neck + np.array([-tw * 0.9, 34 * s]), neck + np.array([tw * 0.9, 34 * s]), neck + np.array([tw, 9 * s]), neck + np.array([tw * 0.8, 3 * s])]), R(p.get("torso", cloth)), noise=0.1, tex="cloth")
        c.add(poly([neck + np.array([-tw * 0.9, 29 * s]), neck + np.array([tw * 0.9, 29 * s]), neck + np.array([tw * 0.9, 34 * s]), neck + np.array([-tw * 0.9, 34 * s])]), R(trim), bias=-0.1)   # sash
        c.add(poly([neck + np.array([-2 * s, 33 * s]), neck + np.array([4 * s, 33 * s]), neck + np.array([6 * s, 48 * s]), neck + np.array([-3 * s, 46 * s])]), R(trim), bias=-0.1)
    if armored:
        bandc = R(armor)
        # sculpted breastplate with segmented lames
        c.add(poly([neck + np.array([-tw * 0.95, 4 * s]), neck + np.array([tw * 0.95, 4 * s]), neck + np.array([tw * 0.82, 17 * s]), neck + np.array([0, 21 * s]), neck + np.array([-tw * 0.82, 17 * s])]), bandc, tex="metal", bias=0.05)
        for i in range(3):
            y = 19 + i * 5.5; w = tw * (0.82 - i * 0.07)
            c.add(poly([neck + np.array([-w, y * s]), neck + np.array([0, (y + 3) * s]), neck + np.array([w, y * s]), neck + np.array([w * 0.95, (y + 6) * s]), neck + np.array([0, (y + 9) * s]), neck + np.array([-w * 0.95, (y + 6) * s])]), bandc, tex="metal", bias=-0.03 * i)
            c.add(curve([neck + np.array([-w * 0.95, (y + 6) * s]), neck + np.array([0, (y + 9) * s]), neck + np.array([w * 0.95, (y + 6) * s])], 1.1), R(trim), emit=True, ol=False)
        c.add(line(neck + np.array([0, 5 * s]), neck + np.array([0, 21 * s]), 1.6), R(trim), emit=True, ol=False)
        for sd in (-1, 1): c.add(ell(neck[0] + sd * tw * 0.5, neck[1] + 11 * s, 1.1 * s, 1.1 * s), R(trim), ol=False, noise=0)   # rivets
    if p.get("belt"):
        c.add(poly([hip + np.array([-tw * 0.65, -3 * s]), hip + np.array([tw * 0.65, -3 * s]), hip + np.array([tw * 0.65, 3 * s]), hip + np.array([-tw * 0.65, 3 * s])]), R(p.get("beltc", DARK)), tex="cloth")
        c.add(poly([hip + np.array([-3 * s, -4 * s]), hip + np.array([3 * s, -4 * s]), hip + np.array([3 * s, 4 * s]), hip + np.array([-3 * s, 4 * s])]), R(trim), bias=0.1)
        c.add(ell(hip[0] + tw * 0.5, hip[1] + 6 * s, 3.5 * s, 4 * s), R(p.get("beltc", DARK)), tex="cloth")   # pouch
    if p.get("core"): c.add(ell(neck[0], neck[1] + 17 * s, 3.5 * s, 3.5 * s), R(p["core"]), emit=True, ol=False)
    if p.get("cracks"):
        for i in range(3):
            y0 = neck[1] + 8 * s + i * 8 * s
            c.add(curve([(neck[0] - 6 * s + i * 4, y0), (neck[0] + 2 * s, y0 + 4 * s), (neck[0] - 3 * s + i * 3, y0 + 8 * s)], 1.3), R(p["cracks"]), emit=True, ol=False)
    # ---- neck
    c.add(limb(neck + np.array([0, 4 * s]), hd + np.array([0, 6 * s]), 7 * s, 6 * s), R(skin if not robe else p.get("hcol", cloth)))
    # ---- extras on shoulders
    if p.get("pauld"):
        for sh in (sh_b, sh_f):
            c.add(ell(sh[0], sh[1] - 1 * s, 10 * s, 8 * s), R(p["pauld"]), tex="metal")
            c.add(arcmask(sh + np.array([0, -1 * s]), 8 * s, 3.6, 5.8, 1.3), R(trim), emit=True, ol=False)
            if p.get("spikes"): c.add(poly([sh + np.array([-3 * s, -6 * s]), sh + np.array([0, -17 * s]), sh + np.array([4 * s, -6 * s])]), R(p.get("trim", STEEL)), tex="metal")
    if p.get("thorns"):
        for sh in (sh_b, sh_f, neck + np.array([0, 20 * s]), neck + np.array([-10 * s, 22 * s]), neck + np.array([9 * s, 26 * s])):
            c.add(poly([sh + np.array([-3 * s, -2]), sh + np.array([2 * s, -13 * s]), sh + np.array([5 * s, -1])]), ramp("#7a5a30"))
    if p.get("tendrils"):
        for i, o in enumerate((-8, -2, 5)):
            t = math.sin(stride * 3 + i) * 3
            c.add(curve([hd + np.array([o * s, 9 * s]), hd + np.array([o * s + t, 18 * s]), hd + np.array([o * s - t, 28 * s])], 2.5 * s), R(p["tendrils"]))
    # ---- front arm + weapon
    wd = p.get("weapon")
    a_ang = {"idle": -1.15, "walk": -1.0, "tele": -2.0, "hurt": -0.6}[pose]
    if p.get("wang") is not None and pose in ("idle", "walk"): a_ang = p["wang"]
    if pose == "tele" and wd in ("bow", "staff", "trident"): a_ang = {"bow": -0.05, "staff": -1.3, "trident": -1.3}[wd]
    reach = (np.array([20 * s, -34 * s]) if (pose == "tele" and wd in (None, "sword", "club", "chain", "polearm")) else
             np.array([22 * s, -3 * s]) if (pose == "tele" and wd == "bow") else np.array([14 * s, 28 * s - stride * 2]))
    if pose == "hurt": reach = np.array([-4 * s, 20 * s])
    hand_f = sh_f + reach; elb_f = sh_f + (reach * 0.5) + np.array([5 * s, 3 * s])
    c.add(muscle(sh_f, elb_f, 10 * s * lw, 7.5 * s * lw, 1.22, 0.35), sleeve, tex="cloth" if robe else "rough"); c.add(muscle(elb_f, hand_f, 7.8 * s * lw, 5 * s * lw, 1.25, 0.3), sleeve, tex="cloth" if robe else "rough")
    if armored: c.add(limb(elb_f + (hand_f - elb_f) * 0.2, hand_f - (hand_f - elb_f) * 0.08, 8.5 * s, 7 * s), R(armor), tex="metal"); c.add(line(elb_f + (hand_f - elb_f) * 0.25, elb_f + (hand_f - elb_f) * 0.28 + np.array([0, 2]), 6 * s), R(trim), ol=False, noise=0)
    if wd: weapon(c, wd, hand_f, a_ang if wd != "chain" else 1.57, s, p.get("wcol"), pose)
    hand(c, hand_f, s, p.get("hand", skin), 1)
    if p.get("shield"):
        sc = neck + np.array([20 * s, 20 * s]); sh_c = R(p["shield"])
        c.add(poly([sc + np.array([-11 * s, -24 * s]), sc + np.array([13 * s, -24 * s]), sc + np.array([13 * s, 8 * s]), sc + np.array([1 * s, 28 * s]), sc + np.array([-11 * s, 8 * s])]), sh_c, tex="metal")
        c.add(poly([sc + np.array([-8 * s, -21 * s]), sc + np.array([10 * s, -21 * s]), sc + np.array([10 * s, 7 * s]), sc + np.array([1 * s, 23 * s]), sc + np.array([-8 * s, 7 * s])]), sh_c, bias=-0.1, tex="metal")
        c.add(arcmask(sc + np.array([1 * s, -2 * s]), 5 * s, 0, 6.28, 1.6), R(trim), ol=False, noise=0); c.add(ell(sc[0] + 1 * s, sc[1] - 2 * s, 2.2 * s, 2.2 * s), R(trim))
    # ---- head and head extras
    head(c, p["head"], hd, s * p.get("hs", 0.85), pose, p.get("hcol", cloth), p.get("eye"))
    if p.get("halo"):    c.add(arcmask(hd + np.array([0, -17 * s]), 9 * s, 0, 6.28, 2.2), R(p["halo"]), emit=True, ol=False)
    if p.get("broken_halo"): c.add(arcmask(hd + np.array([0, -17 * s]), 10 * s, 0.4, 5.4, 2.2), R(p["broken_halo"]), emit=True, ol=False)
    if p.get("flame"):
        for i, dx in enumerate((-5, 0, 6)):
            h = (13 + math.sin(stride * 3 + i * 2) * 3 + (6 if pose == "tele" else 0)) * s
            c.add(poly([hd + np.array([(dx - 4) * s, -9 * s]), hd + np.array([dx * s + 1, -9 * s - h]), hd + np.array([(dx + 4) * s, -9 * s])]), R(p["flame"]), emit=True, ol=False)
    if p.get("orbit"):
        for i in range(3):
            a = i * 2.1 + (1.5 if pose == "walk" else 0); q = neck + np.array([math.cos(a) * 28 * s, math.sin(a) * 18 * s + 10 * s])
            c.add(ell(q[0], q[1], 3.5 * s, 3.5 * s), R(p["orbit"]), emit=True, ol=False)
    if p.get("spores"):
        for i in range(5): q = hd + np.array([(i * 9 - 18) * s, (-14 - (i % 3) * 7) * s]); c.add(ell(q[0], q[1], 2 * s, 2 * s), R(p["spores"]), emit=True, ol=False)
    return c

# ---------------------------------------------------------------- quadruped
def beast(pose, p):
    s = p.get("s", 1.0); c = Canvas(); col = p["body"]; lg = p.get("legs", col)
    crouch = {"idle": 0, "walk": -2, "tele": 9, "hurt": -3}[pose] * s
    ph = {"idle": 0, "walk": 1, "tele": 0, "hurt": 0}[pose]
    by = G - 32 * s + crouch; L = 30 * s
    if p.get("flameback"):
        for i in range(7):
            x = CX - 24 * s + i * 8 * s; h = (14 + (i % 2) * 6 + math.sin(ph * 2 + i) * 2) * s
            c.add(poly([(x - 4 * s, by - 9 * s), (x + 1, by - 9 * s - h), (x + 5 * s, by - 9 * s)]), R(p["flameback"]), emit=True, ol=False)
    tail = [(CX - L, by - 2 * s), (CX - L - 12 * s, by - 9 * s + math.sin(ph) * 3), (CX - L - 24 * s, by + 2 * s - math.cos(ph) * 3), (CX - L - 30 * s, by + 10 * s)]
    c.add(curve(tail, 6 * s), R(p.get("tail", col)), tex="rough")
    if p.get("tailtip"): c.add(ell(tail[-1][0], tail[-1][1], 4 * s, 4 * s), R(p["tailtip"]), emit=True, ol=False)
    legs = []
    for i, (lx, back) in enumerate(((-18, True), (-8, True), (12, False), (22, False))):
        sw = ph * (1 if i % 2 == 0 else -1) * 10 * s; lift = max(0, -sw) * 0.45
        hp = np.array([CX + lx * s, by + 2 * s]); foot = np.array([CX + lx * s + sw, G - lift])
        knee = hp + (foot - hp) * 0.45 + np.array([(-6 if back else 4) * s, 0]); hock = foot + np.array([(-3 if back else 0) * s, -10 * s])
        legs.append((hp, knee, hock, foot, back, i))
    for hp, knee, hock, foot, back, i in legs[:2] + legs[2:]:
        r = R(lg)
        c.add(muscle(hp, knee, 15 * s if back else 12 * s, 8 * s, 1.25, 0.35), r, tex="rough")
        c.add(muscle(knee, hock, 8 * s, 5 * s, 1.3, 0.3), r, tex="rough"); c.add(limb(hock, foot, 5 * s, 4 * s), r)
        c.add(ell(foot[0] + 2 * s, foot[1] - 2 * s, 5.5 * s, 3 * s), r)                                   # paw
        for t in range(3): c.add(poly([(foot[0] + (3 + t * 3) * s, foot[1] - 1), (foot[0] + (6 + t * 3) * s, foot[1] + 1), (foot[0] + (3 + t * 3) * s, foot[1] + 1)]), R(p.get("claw", BONE)), ol=False, noise=0)   # claws
    # body + musculature
    c.add(ell(CX, by, 31 * s, 16 * s), R(col), noise=0.1)
    c.add(ell(CX - 17 * s, by + 1 * s, 13 * s, 14 * s), R(col), bias=0.03)                  # haunch
    c.add(ell(CX + 17 * s, by - 1 * s, 12 * s, 14 * s), R(col), bias=0.03)                  # shoulder
    if not p.get("armor"):   # jagged fur ridge along the spine
        for i in range(11):
            x = CX - 30 * s + i * 5.6 * s; top = by - (15.5 - abs(i - 5) * 0.5) * s
            c.add(poly([(x - 3 * s, top + 3 * s), (x + 1.5 * s - (3 if i % 2 else 0) * s, top - (6 + (i % 3) * 2.5) * s), (x + 4 * s, top + 3 * s)]), R(col), bias=-0.1, tex="cloth")
    if p.get("belly"): c.add(ell(CX + 2 * s, by + 9 * s, 22 * s, 6 * s), R(p["belly"]), tex="cloth")
    for k in range(4): c.add(curve([(CX - 6 * s + k * 6 * s, by - 8 * s), (CX - 3 * s + k * 6 * s, by + 1 * s), (CX - 6 * s + k * 6 * s, by + 8 * s)], 1.3), R(col), ol=False, bias=-0.22, noise=0)   # ribs
    if p.get("armor"):
        for i in range(4):
            x = CX - 24 * s + i * 13 * s
            c.add(poly([(x, by - 15 * s), (x + 12 * s, by - 15 * s), (x + 12 * s, by + 4 * s), (x + 6 * s, by + 7 * s), (x, by + 4 * s)]), R(p["armor"]), tex="metal")
            c.add(line((x, by - 14 * s), (x + 12 * s, by - 14 * s), 1.2), GOLD, ol=False, noise=0)
    if p.get("spikes"):
        for i in range(6):
            x = CX - 24 * s + i * 9.5 * s; c.add(poly([(x - 4 * s, by - 13 * s), (x + 1, by - 26 * s - (i % 2) * 6 * s), (x + 5 * s, by - 13 * s)]), R(p["spikes"]), tex="metal")
    if p.get("fins"):
        c.add(poly([(CX - 28 * s, by - 8 * s), (CX - 16 * s, by - 30 * s), (CX - 6 * s, by - 22 * s), (CX + 4 * s, by - 32 * s), (CX + 18 * s, by - 10 * s)]), R(p["fins"]), tex="cloth")
        for k in range(4): c.add(line((CX - 20 * s + k * 9 * s, by - 10 * s), (CX - 14 * s + k * 7 * s, by - 28 * s), 1.2), R(p["fins"]), ol=False, bias=-0.2, noise=0)
    if p.get("cracks"):
        for i in range(3): c.add(curve([(CX - 18 * s + i * 14 * s, by - 6 * s), (CX - 12 * s + i * 14 * s, by + 2 * s), (CX - 17 * s + i * 14 * s, by + 8 * s)], 1.4), R(p["cracks"]), emit=True, ol=False)
    if p.get("wisp"):
        for i in range(5): c.add(ell(CX - 20 * s - i * 6 * s, by - 10 * s + math.sin(ph * 2 + i) * 5, (5 - i * 0.8) * s, (4 - i * 0.6) * s), R(p["wisp"]), emit=True, ol=False, noise=0)
    # head
    hx = CX + 36 * s; hy = by - 8 * s + (7 * s if pose == "tele" else 0) - (4 * s if pose == "hurt" else 0)
    c.add(limb((CX + 22 * s, by - 5 * s), (hx, hy), 15 * s, 12 * s), R(col), tex="rough")
    c.add(ell(hx + 4 * s, hy, 11.5 * s, 9.5 * s), R(col))
    c.add(poly([(hx - 1 * s, hy - 7 * s), (hx - 4 * s, hy - 18 * s), (hx + 4 * s, hy - 8 * s)]), R(col)); c.add(poly([(hx + 3 * s, hy - 8 * s), (hx + 2 * s, hy - 19 * s), (hx + 9 * s, hy - 8 * s)]), R(col))   # ears
    jaw = 3 + (9 if pose == "tele" else 0)
    c.add(poly([(hx + 8 * s, hy - 2 * s), (hx + 25 * s, hy + 1 * s), (hx + 23 * s, hy + (4 + jaw) * s), (hx + 6 * s, hy + (6 + jaw) * s)]), R(p.get("snout", col)), tex="rough")
    c.add(poly([(hx + 9 * s, hy + 3 * s), (hx + 23 * s, hy + 3 * s), (hx + 21 * s, hy + (4 + jaw * 0.75) * s), (hx + 8 * s, hy + (5 + jaw * 0.6) * s)]), ramp("#2a0a14"), ol=False)
    for i in range(4): c.add(poly([(hx + (10 + i * 3.5) * s, hy + 3 * s), (hx + (11.5 + i * 3.5) * s, hy + (3 + 3.5 + jaw * 0.4) * s), (hx + (13 + i * 3.5) * s, hy + 3 * s)]), ramp("#eee6d6"), ol=False, noise=0)
    c.add(poly([(hx + 1 * s, hy - 5 * s), (hx + 11 * s, hy - 6 * s), (hx + 9 * s, hy - 3 * s)]), R(col), bias=-0.25, ol=False)   # brow
    c.add(ell(hx + 24 * s, hy + 1 * s, 2.6 * s, 2.2 * s), ramp("#0a0608"), ol=False)                      # nose
    c.add(poly([(hx + 4 * s, hy + 1 * s), (hx + 14 * s, hy + 3 * s), (hx + 8 * s, hy + 8 * s)]), R(col), bias=0.05, ol=False)   # cheek
    for sd in (0, 1): c.add(poly([(hx + (14 + sd * 7) * s, hy + 3 * s), (hx + (15.5 + sd * 7) * s, hy + (9 + jaw * 0.5) * s), (hx + (17 + sd * 7) * s, hy + 3 * s)]), ramp("#f4eedd"), ol=False, noise=0)   # fangs
    c.add(ell(hx + 6 * s, hy - 3 * s, 3 * s, 2.1 * s), R(p.get("eye", EMB)), emit=True, ol=False)
    c.add(poly([(hx - 3 * s, hy - 7 * s), (hx - 7 * s, hy - 21 * s), (hx + 3 * s, hy - 8 * s)]), R(p.get("horn", BONE)), tex="metal")
    if p.get("lance"): c.add(poly([(hx + 20 * s, hy - 3 * s), (hx + 52 * s, hy - 7 * s), (hx + 22 * s, hy + 1 * s)]), R(p["lance"]), tex="metal")
    if p.get("lure"):
        c.add(curve([(hx, hy - 8 * s), (hx + 8 * s, hy - 30 * s), (hx + 22 * s, hy - 26 * s)], 1.8), DARK)
        c.add(ell(hx + 22 * s, hy - 26 * s, 4 * s, 4 * s), R(p["lure"]), emit=True, ol=False)
    if p.get("mane"):
        for i in range(5): c.add(poly([(hx - 8 * s, hy - 5 * s + i * 4 * s), (hx - 22 * s - math.sin(ph * 2 + i) * 4, hy - 9 * s + i * 5 * s), (hx - 8 * s, hy + 3 * s + i * 4 * s)]), R(p["mane"]), emit=True, ol=False)
    return c

# ---------------------------------------------------------------- wisp (floating spirit)
def wisp(pose, p):
    s = p.get("s", 1.0); c = Canvas(); bob = {"idle": 0, "walk": -4, "tele": 4, "hurt": 3}[pose]
    cy = G - 52 * s + bob; col = p["body"]
    for i in range(5): c.add(ell(CX - 6 * s - i * 5 * s, cy + 14 * s + i * 7 * s, (11 - i * 2) * s, (9 - i * 1.6) * s), R(col), noise=0.25)
    c.add(ell(CX, cy, 20 * s, 20 * s), R(col), noise=0.2)
    big = 1 + (0.3 if pose == "tele" else 0)
    c.add(ell(CX, cy, 12 * s * big, 12 * s * big), R(p["core"]), emit=True, ol=False)
    for dx in (-5, 5): c.add(ell(CX + dx * s, cy - 2 * s, 2.2 * s, 3 * s), DARK, ol=False)
    for i in range(5):
        a = i * 1.26 + (0.5 if pose == "walk" else 0); r1 = 22 * s; r2 = 32 * s
        pts = [(CX + math.cos(a) * r1, cy + math.sin(a) * r1), (CX + math.cos(a + 0.2) * (r1 + 5 * s), cy + math.sin(a + 0.2) * (r1 + 5 * s)), (CX + math.cos(a - 0.1) * (r2 - 2 * s), cy + math.sin(a - 0.1) * (r2 - 2 * s)), (CX + math.cos(a + 0.15) * r2, cy + math.sin(a + 0.15) * r2)]
        c.add(curve(pts, 2.2), R(p["arc"]), emit=True, ol=False)
    return c

# ---------------------------------------------------------------- the 20 enemies
def pal(hexs): return ramp(hexs)
ENEMIES = {
 # ---- Floor 1: Ashen Threshold (charred undead, embers, chains)
 "ash_thrall": (humanoid, dict(body="#3a302e", torso="#3a302e", cloth="#2a2220", legs="#2a2220", head="skull", ribs=True, cracks="#ff7a22", loin="#4a2a22", weapon="sword", wcol="#7a6a60", flame="#ff7a22", s=0.95)),
 "cinder_archer": (humanoid, dict(body="#4a2a28", cloth="#3a1c1c", robe=True, head="hood", hcol="#4a1c1c", eye="#ffb040", weapon="bow", skin="#5a3a30", trim="#b06a30", belt=True, flame=None, s=0.95)),
 "gate_hound": (beast, dict(body="#2e2624", legs="#2e2624", belly="#4a2a22", horn="#cfc3a8", eye="#ff4a20", flameback="#ff7a22", cracks="#ff7a22", spikes=None, s=1.0)),
 "chain_warden": (humanoid, dict(body="#4a4a58", cloth="#2e2d38", legs="#2e2d38", plate="#3e3d4c", pauld="#55546a", spikes=True, trim="#8a8a98", head="horned", hcol="#3e3d4c", eye="#ff5a20", weapon="chain", belt=True, core="#ff5a20", s=1.0, wide=1.25, skin="#3e3d4c")),
 # ---- Floor 2: Drowned Reliquary (waterlogged cultists, fish-folk, coral)
 "drowned_acolyte": (humanoid, dict(body="#4a7a78", cloth="#2a5a58", robe=True, head="hood", hcol="#2a5a58", eye="#b0fff0", weapon="trident", skin="#7aa8a0", tendrils="#3a8a6a", trim="#9fd8d0", s=0.95)),
 "brine_spitter": (humanoid, dict(body="#6a9a78", torso="#7aa888", cloth="#3a5a4e", legs="#4a6a58", head="fish", hcol="#6a9a78", hs=1.0, wide=1.45, loin="#2a4a40", skin="#6a9a78", spores="#9ff0c0", s=0.9)),
 "tide_lurker": (beast, dict(body="#2a5a78", legs="#1e4660", belly="#5a8aa8", fins="#3a7a98", eye="#e8ff90", lure="#90fff0", horn="#7ab8d0", spikes="#3a7a98", s=1.0)),
 "reliquary_guard": (humanoid, dict(body="#6a8a8a", cloth="#3a5058", legs="#3a5058", plate="#587a7a", pauld="#6a9a98", trim="#d8c070", head="helm", hcol="#587a7a", eye="#b0fff0", weapon="staff", wcol="#b0fff0", shield="#587a7a", belt=True, thorns=False, skin="#587a7a", s=1.0, wide=1.2)),
 # ---- Floor 3: Thornwild Expanse (living wood, spores, thorns)
 "thorn_crawler": (beast, dict(body="#4a5a26", legs="#3a4a1e", belly="#7a8a3a", spikes="#7a5a30", horn="#c8b070", eye="#ffe040", armor="#5a4a24", s=1.0)),
 "spore_shaman": (humanoid, dict(body="#8a7a5a", cloth="#4a5a2e", robe=True, head="mushroom", hcol="#a04a3a", eye="#e8ff60", weapon="staff", wcol="#b8ff60", skin="#a89a78", spores="#c8ff70", trim="#8a6a30", s=0.9)),
 "root_stalker": (humanoid, dict(body="#5a3a22", torso="#5a3a22", cloth="#3a2616", legs="#4a2e1a", head="wood", hcol="#6a4a2a", eye="#ffe040", weapon="club", wcol="#4a3018", thorns=True, ribs=False, loin="#3a5a22", skin="#6a4a2a", s=1.0)),
 "bramble_brute": (humanoid, dict(body="#3a5a2a", torso="#3a5a2a", cloth="#2a4020", legs="#2a4020", head="wood", hcol="#4a3a22", eye="#ffb030", weapon="club", wcol="#5a3a1e", thorns=True, pauld="#4a6a30", plate="#4a6a30", wide=1.6, trim="#7a5a30", skin="#4a6a30", s=1.05)),
 # ---- Floor 4: Astral Citadel (gilded constructs, storms, seraphs)
 "astral_sentinel": (humanoid, dict(body="#d8d0b0", cloth="#a8a090", legs="#a8a090", plate="#cfc8a8", pauld="#e8d8a0", trim="#f0c050", head="helm", hcol="#cfc8a8", eye="#80d8ff", weapon="staff", wcol="#80d8ff", halo="#f8e8a0", float=14, belt=False, skin="#cfc8a8", s=0.95)),
 "storm_wisp": (wisp, dict(body="#3a5ab0", core="#b8d8ff", arc="#e8f4ff", s=0.9)),
 "gilded_lancer": (beast, dict(body="#d8b040", legs="#a88030", belly="#f0e0a0", armor="#f0d070", horn="#fff4c8", eye="#80d8ff", lance="#fff0b0", mane="#fff0a0", s=1.05)),
 "seraph_knight": (humanoid, dict(body="#e0dcd0", cloth="#a8a8b8", legs="#a8a8b8", plate="#d8d4c8", pauld="#f0e8c8", trim="#f0c050", head="helm", hcol="#d8d4c8", eye="#ffe880", weapon="sword", wcol="#f0f4ff", shield="#d8d4c8", wings="#f0ecd8", halo="#f8e060", cape=None, belt=True, skin="#d8d4c8", s=1.0, wide=1.2)),
 # ---- Floor 5: Blackened Throne (void cultists, crimson guard, fallen god)
 "void_acolyte": (humanoid, dict(body="#3a2250", cloth="#1c1028", robe=True, head="hood", hcol="#2a1840", eye="#e060ff", weapon="staff", wcol="#c050ff", skin="#5a3a70", orbit="#a040e0", trim="#8a40c0", s=0.95)),
 "throne_guard": (humanoid, dict(body="#701020", cloth="#2a1018", legs="#2a1018", plate="#8a1428", pauld="#a01830", trim="#d8a840", head="helm", hcol="#8a1428", eye="#ff4060", weapon="polearm", wcol="#b8b0b8", belt=True, spikes=True, cape="#5a0a18", skin="#8a1428", s=1.0, wide=1.15)),
 "shade_stalker": (beast, dict(body="#1e1030", legs="#160a24", belly="#341a50", horn="#6a4a90", eye="#ff50c0", wisp="#9040d0", cracks="#c060ff", tailtip="#c060ff", s=1.0)),
 "fallen_champion": (humanoid, dict(body="#caa24a", cloth="#2a2230", legs="#2a2230", plate="#3a3040", pauld="#caa24a", trim="#f0c050", head="helm", hcol="#3a3040", eye="#ff5030", weapon="sword", wcol="#d8d0e0", broken_halo="#f0c050", cape="#5a0a18", belt=True, cracks="#ff5030", skin="#3a3040", s=1.0, wide=1.3)),
}

def bake(only=()):
    os.makedirs(OUT, exist_ok=True)
    for eid, (fn, params) in ENEMIES.items():
        if only and eid not in only: continue
        pe.rng = np.random.default_rng(abs(hash(eid)) % 1000)
        pe.rng = np.random.default_rng(sum(map(ord, eid)))
        frames = [fn(pose, params).render() for pose in POSES]
        boxes = [np.array(f)[..., 3] > 0 for f in frames]
        un = np.any(boxes, axis=0); ys, xs = np.where(un)
        box = (max(xs.min() - 4, 0), max(ys.min() - 4, 0), min(xs.max() + 5, W * K), (G + 3) * K)
        for i, f in enumerate(frames):
            f.crop(box).save(os.path.join(OUT, f"{eid}_{i}.png"))
    print("baked", len(ENEMIES))

if __name__ == "__main__" and not os.environ.get("PE_BIG"):
    bake(sys.argv[1:])
    if len(sys.argv) > 1: sys.exit(0)   # single-id runs (parallel bake) skip the review sheet
    from PIL import Image
    ids = list(ENEMIES); rev = os.path.join(os.path.dirname(__file__), "_review"); os.makedirs(rev, exist_ok=True)
    sheet = Image.new("RGBA", (5 * 330, 4 * 300), (40, 34, 40, 255))
    for i, e in enumerate(ids):
        im = Image.open(os.path.join(OUT, f"{e}_{1 if i % 2 else 0}.png")); sheet.paste(im, ((i % 5) * 330 + 8, (i // 5) * 300 + 290 - im.height), im)
    sheet.save(os.path.join(rev, "enemies_sheet.png"))
