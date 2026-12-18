"""Weapon-altar pictures painted on the native pixel grid with pixel_paint (same recipe as the hero sprite).
Run: python tools/gen_picks.py [id ...]  -> art/ui/pick_<id>.png  (one large, lit, shaded weapon per family)."""
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from pixel_paint import Sprite, ramp, hexc

OUT = os.environ.get("PICK_OUT") or os.path.join(os.path.dirname(__file__), "..", "art", "ui")
W = H = 150
Z = 2.4
C = (75, 75)
steel, steel_d, gold, leather, wood = ramp("#aab3c6"), ramp("#454c5e"), ramp("#d1a14a"), ramp("#6a3f2c"), ramp("#5a3a24")
RED, CYAN, FIRE = np.array([255, 90, 70.0]), np.array([150, 235, 255.0]), np.array([255, 150, 60.0])


def new(seed):
    S = Sprite(W, H, seed=seed, zoom=Z); S.cs = 0.25
    return S


def metal(S, m, pal=steel, bias=0.0):
    S.paint(m, pal, tex=S.noise(.7, 2.2, 3), tamp=.05, bias=bias)


def gem(S, x, y, r, col):
    S.paint(S.ell(x, y, r, r), ramp(col), flat=True, bias=.15)
    S.glow(x, y, r * 3.2, hexc(col) if isinstance(col, str) else col, 0.9, 0.5)
    S.px(x - r * .35, y - r * .4, (255, 255, 255))


def sword(S):
    with S.xf(C, 1.0, (0, 0), 0.62):
        blade = S.poly([(75, 4), (83, 20), (83, 88), (67, 88), (67, 20)])
        metal(S, blade, steel, .05)
        S.paint(S.poly([(75, 12), (78, 24), (78, 86), (75, 86)]), steel_d, flat=True, bias=-.05, ol=False, rim=False)   # bevel shadow side
        S.line([(75, 30), (75, 82)], steel_d[1], 1)
        for y in range(34, 80, 9): S.px(72, y, CYAN); S.px(78, y + 4, CYAN)                                          # runes
        S.glow(75, 50, 40, CYAN, 0.7, 0.28)
        metal(S, S.poly([(46, 90), (104, 90), (110, 96), (101, 103), (75, 99), (49, 103), (40, 96)], 1), gold, .05)      # crossguard
        S.specks(S.poly([(46, 90), (104, 90), (101, 103), (49, 103)]), [gold[5], gold[4]], 14, 2)
        S.paint(S.limb((75, 102), (75, 128), 7.5, 7.5), leather, tex=S.noise(.4, .4, 8), tamp=.1)
        for y in range(105, 127, 5): S.line([(71, y), (79, y + 2)], leather[1], 1)
        metal(S, S.ell(75, 134, 7.5, 6.5), gold)
        gem(S, 75, 96, 2.8, "#d63a4a")


def spear(S):
    with S.xf(C, 1.0, (0, 0), 0.6):
        S.paint(S.limb((75, 40), (75, 150), 4.8, 4.8), wood, tex=S.noise(.5, 3, 4), tamp=.08)
        for y in (70, 104, 136): S.paint(S.limb((75, y), (75, y + 5), 7, 7), gold, flat=True)
        for sgn in (-1, 1):                                                                       # crescent guard wings
            metal(S, S.poly([(75, 46), (75 + sgn * 30, 34), (75 + sgn * 24, 52), (75 + sgn * 9, 60), (75, 58)], 1), gold)
        head = S.poly([(75, -6), (94, 24), (88, 46), (75, 58), (62, 46), (56, 24)], 1)
        metal(S, head, steel, .05)
        S.paint(S.poly([(75, 2), (82, 26), (79, 52), (75, 54)]), steel_d, flat=True, ol=False, rim=False, bias=-.05)   # shadow facet
        S.line([(75, 8), (75, 50)], steel[5], 1)                                                  # central ridge
        S.glow(75, 26, 30, CYAN, 0.8, 0.3)
        gem(S, 75, 40, 3.2, "#7cd0ff")
        for k in range(7):                                                                        # tassel
            S.line([(75 + k - 3, 62), (75 + (k - 3) * 3, 82 + k % 3 * 4)], ramp("#b02a3a")[3 + k % 2], 1, clip=False)


def hammer(S):
    with S.xf(C, 1.0, (0, 0), 0.55):
        S.paint(S.limb((75, 50), (75, 144), 6.5, 7.5), wood, tex=S.noise(.5, 3, 4), tamp=.08)
        for y in range(70, 140, 9): S.line([(71, y), (79, y + 3)], wood[1], 1)
        head = S.poly([(34, 16), (116, 16), (118, 54), (32, 54)], 1)
        metal(S, head, steel, .0)
        for sgn, x0 in ((-1, 34), (1, 116)):                                                         # flared faces
            metal(S, S.poly([(x0, 12), (x0 + sgn * 12, 20), (x0 + sgn * 12, 50), (x0, 58)]), steel_d, -.05)
        metal(S, S.poly([(34, 16), (116, 16), (116, 24), (34, 24)]), gold, .05)
        metal(S, S.poly([(32, 46), (118, 46), (118, 54), (32, 54)]), gold, .05)
        S.paint(S.poly([(62, 24), (88, 24), (88, 46), (62, 46)]), steel_d, flat=True, bias=-.1)
        gem(S, 75, 35, 6, "#ff7a2e")
        for x in (40, 52, 98, 110): S.paint(S.ell(x, 35, 2.2, 2.2), gold, flat=True)
        metal(S, S.poly([(66, 54), (84, 54), (82, 64), (68, 64)]), gold)
        metal(S, S.ell(75, 148, 7, 5), gold)


def bow(S):
    ts = np.linspace(-1, 1, 16)
    pts = [(112 - 66 * (1 - t * t) ** 0.7 + 10 * abs(t) ** 3, 75 + t * 70) for t in ts]
    wid = [5 + 10 * (1 - abs(t)) ** 1.0 for t in ts]
    metal(S, S.chain(pts, wid), wood, .08)
    S.line([(x - 1, y) for x, y in pts[2:-2]], wood[5], 1)                                          # lit edge of the limb
    for i in (3, 5, 10, 12): S.paint(S.ell(pts[i][0], pts[i][1], 2.4, 2.4), gold, flat=True)
    for e, d in ((pts[0], -1), (pts[-1], 1)):                                                      # curled gold tips
        metal(S, S.poly([(e[0] - 2, e[1]), (e[0] + 7, e[1] + d * 2), (e[0] + 5, e[1] - d * 7), (e[0] - 3, e[1] - d * 4)]), gold)
    metal(S, S.limb((47, 56), (47, 94), 14, 14), gold, .0)                                          # riser
    S.paint(S.limb((47, 62), (47, 88), 11, 11), leather, tex=S.noise(.4, .4, 8), tamp=.1)
    for y in range(64, 88, 5): S.line([(42, y), (52, y + 2)], leather[1], 1)
    gem(S, 47, 58, 3.2, "#7cd0ff")
    mid = (64, 75)
    S.line([pts[0], mid, pts[-1]], np.array([235, 225, 195.0]), 1)                                   # drawn string
    S.paint(S.limb(mid, (140, 75), 3, 3), wood, flat=True, bias=.15)                                # arrow
    S.paint(S.poly([(136, 69), (152, 75), (136, 81), (140, 75)]), steel, flat=True, bias=.15)
    for k in range(3):
        S.paint(S.poly([(mid[0] + k * 5, 75), (mid[0] + 7 + k * 5, 69), (mid[0] + 9 + k * 5, 75), (mid[0] + 7 + k * 5, 81)]), ramp("#c03045"), flat=True, bias=.0, rim=False)
    S.glow(146, 75, 26, CYAN, 0.9, 0.35)


def gun(S):
    with S.xf(C, 1.0, (0, 4), -0.1):
        metal(S, S.poly([(86, 46), (148, 47), (148, 62), (86, 66)]), steel, .02)                       # barrel
        S.line([(88, 50), (146, 51)], steel[5], 1)
        metal(S, S.poly([(86, 40), (148, 41), (148, 46), (86, 46)]), steel_d)                          # top rib
        metal(S, S.poly([(142, 38), (150, 38), (150, 47), (142, 47)]), gold)                            # muzzle ring
        S.paint(S.poly([(70, 64), (90, 62), (90, 74), (74, 78)]), steel_d, flat=True, bias=-.05)        # ejector rod housing
        metal(S, S.poly([(40, 42), (92, 38), (96, 74), (44, 80)], 1), steel, .03)                       # frame
        cyl = S.poly([(60, 40), (84, 38), (86, 78), (62, 80)], 1)                                       # fluted cylinder
        metal(S, cyl, steel, .1)
        for x in (67, 73, 79): S.line([(x, 43), (x + 1, 77)], steel_d[1], 1)
        metal(S, S.poly([(58, 36), (86, 34), (86, 41), (58, 43)]), gold, .05)
        metal(S, S.poly([(60, 78), (88, 76), (88, 83), (62, 85)]), gold, .0)
        S.specks(S.poly([(40, 42), (58, 40), (60, 78), (44, 80)]), [gold[5], gold[4]], 14, 4)
        metal(S, S.poly([(30, 30), (46, 26), (50, 42), (36, 46)]), steel_d)                             # hammer
        grip = S.poly([(40, 78), (64, 78), (56, 126), (28, 118)], 1)
        S.paint(grip, wood, tex=S.noise(.5, 2.5, 5), tamp=.1)
        for y in range(86, 120, 6): S.line([(36 - (y - 86) * .2, y), (60 - (y - 86) * .2, y + 2)], wood[1], 1)
        S.paint(S.poly([(62, 78), (67, 78), (59, 126), (54, 122)]), gold, flat=True, bias=-.05)         # backstrap
        gem(S, 45, 98, 3.2, "#ff7a2e")
        S.paint(S.stroke([(72, 80), (78, 102), (98, 106), (98, 80)], 3), steel_d, flat=True, bias=.1)   # trigger guard
        S.paint(S.limb((86, 80), (90, 94), 3.2, 2.4), steel, flat=True)
        S.glow(148, 54, 22, FIRE, 0.9, 0.25)


def _dagger(S, glow):
    blade = S.poly([(75, 0), (84, 20), (82, 62), (68, 62), (66, 20)], 1)
    metal(S, blade, steel, .05)
    S.paint(S.poly([(75, 6), (79, 24), (78, 60), (75, 60)]), steel_d, flat=True, bias=-.05, ol=False, rim=False)
    S.glow(75, 30, 26, glow, 0.8, 0.3)
    metal(S, S.poly([(58, 62), (92, 62), (96, 68), (88, 72), (62, 72), (54, 68)], 1), gold)
    S.paint(S.limb((75, 72), (75, 96), 6.2, 6.2), leather, tex=S.noise(.4, .4, 8), tamp=.1)
    for y in range(74, 95, 5): S.line([(72, y), (78, y + 2)], leather[1], 1)
    metal(S, S.ell(75, 99, 5.4, 4.8), gold)


def daggers(S):
    g = np.array([120, 255, 170.0])
    for sgn in (-1, 1):
        with S.xf((75, 62), 1.25, (sgn * 3, 4), sgn * 0.62):
            _dagger(S, g)


def flame(S, x, y, h):
    for dx, hh, c in ((-3, h * .7, "#ff5a1e"), (0, h, "#ff8a2e"), (3, h * .6, "#ffb347")):
        S.paint(S.poly([(x + dx - 3, y), (x + dx, y - hh), (x + dx + 3, y)], 1), ramp(c), flat=True, ol=False, rim=False, bias=.2)


def claws(S):
    for k, y in enumerate((100, 112, 124)):                                                         # segmented bracer, narrowing to the wrist
        hw = 27 - k * 3
        metal(S, S.poly([(75 - hw, y), (75 + hw, y), (75 + hw - 2, y + 14), (75 - hw + 2, y + 14)], 1), steel_d if k % 2 else steel, -.02)
        S.line([(75 - hw + 3, y + 1), (75 + hw - 3, y + 1)], gold[4], 1)
    metal(S, S.poly([(52, 136), (98, 136), (97, 146), (53, 146)]), gold)
    for sgn in (-1, 1): metal(S, S.poly([(75 + sgn * 26, 102), (75 + sgn * 38, 96), (75 + sgn * 30, 114)]), steel)       # elbow spikes
    metal(S, S.poly([(42, 70), (108, 70), (114, 102), (36, 102)], 1), steel, .0)                    # back of hand
    S.specks(S.poly([(42, 70), (108, 70), (114, 102), (36, 102)]), [gold[5], gold[4], FIRE], 26, 6)
    gem(S, 75, 87, 6, "#ff6a2e")
    for i, (x0, lean) in enumerate(((46, -28), (62, -11), (80, 9), (97, 28))):                     # four curved claws
        pts = [(x0, 74), (x0 + lean * .25, 46), (x0 + lean * .6, 20), (x0 + lean, 0 + abs(i - 1.5) * 5)]
        metal(S, S.chain(pts, [10, 8.5, 5.5, 1.6]), steel, .05)
        S.line([(pts[0][0] - 2, pts[0][1]), (pts[1][0] - 2, pts[1][1]), (pts[2][0] - 1, pts[2][1])], steel[5], 1)
        S.glow(pts[2][0], pts[2][1], 18, FIRE, 0.9, 0.3)
        flame(S, pts[3][0], pts[3][1] + 4, 12)
        metal(S, S.ell(x0, 78, 7.5, 5.5), gold)
    S.paint(S.chain([(108, 84), (124, 72), (136, 52)], [10, 6.5, 1.8]), steel, flat=True, bias=.0)


MAKERS = {"sword": sword, "spear": spear, "hammer": hammer, "bow": bow, "gun": gun, "daggers": daggers, "claws": claws}


def embers(S, col, n=26, seed=0):
    """Small glowing motes floating around the weapon, in its own colour."""
    r = np.random.default_rng(seed)
    ys, xs = np.where(S.a)
    x0, x1, y0, y1 = xs.min() / S.z - 10, xs.max() / S.z + 10, ys.min() / S.z - 10, ys.max() / S.z + 10   # motes stay near the weapon
    for _ in range(n * 3):
        x, y = r.uniform(x0, x1), r.uniform(y0, y1)
        if 2 < x < W - 2 and 2 < y < H - 2 and not S.a[int(y * S.z), int(x * S.z)] and n > 0:
            n -= 1
            S.px(x, y, np.clip(np.array(col, float) * (0.7 + r.random() * .6), 0, 255))


COL = {"sword": CYAN, "spear": CYAN, "hammer": FIRE, "bow": CYAN, "gun": FIRE, "daggers": np.array([120, 255, 170.0]), "claws": FIRE}


def bake(only=None):
    os.makedirs(OUT, exist_ok=True)
    for i, (wid, fn) in enumerate(MAKERS.items()):
        if only and wid not in only: continue
        S = new(10 + i); fn(S); embers(S, COL[wid], seed=i)
        im = S.finish(1); im = im.crop(im.getbbox())
        im.save(os.path.join(OUT, f"pick_{wid}.png")); print(wid, im.size)


if __name__ == "__main__":
    bake(sys.argv[1:] or None)
