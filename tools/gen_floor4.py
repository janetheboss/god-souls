"""Floor 4 (Astral Citadel) enemies painted with pixel_paint, same recipe as gen_floor2.py.
Run: python tools/gen_floor4.py [id ...]  -> art/enemies/<id>_0..3.png (idle, walk, windup, hit). Sprites face right."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from pixel_paint import Sprite, ramp
from gen_floor2 import POSES, Z, _tex

OUT = os.environ.get("F4_OUT") or os.path.join(os.path.dirname(__file__), "..", "art", "enemies")


def halo(S, cx, cy, r, col, n=48, w=1):
    S.line([(cx + r * math.cos(i / n * 6.2832), cy + r * math.sin(i / n * 6.2832)) for i in range(n + 1)], col, w, clip=False)


def sentinel(po):
    """Astral sentinel: a floating gilded-marble construct, hollow robe of plates, a halo ring and a star-lit staff."""
    S = Sprite(140, 190, seed=31, zoom=Z); S.cs = 0.3
    mar, dark, gold = ramp("#d6cfb4"), ramp("#6c6a60"), ramp("#e0b44a")
    sky = np.array([130, 215, 255.0]); t = _tex(S)
    fl = 4 * math.sin(po["step"] * 1.6) + po["bob"]
    S.glow(70, 176, 36, sky, .5, 0.0)
    with S.xf((70, 150), 1.0, (0, fl), po["lean"]):
        halo(S, 70, 34, 24, gold[4] * 1.1, 48, 1); halo(S, 70, 34, 20, gold[2], 48, 1)
        for k in range(12):
            a = k / 12 * 6.2832; S.line([(70 + 20 * math.cos(a), 34 + 20 * math.sin(a)), (70 + 24 * math.cos(a), 34 + 24 * math.sin(a))], gold[5], 1, clip=False)
        S.glow(70, 34, 40, gold[5], .55, 0.0)
        with S.xf((106, 104), 1.0, (0, 0), -0.5 * po["raise_"]):
            S.paint(S.limb((108, 170), (106, 22), 3.4, 3.0), gold, tex=S.noise(.5, 3, 3), tamp=.18)
            S.paint(S.poly([(106, 8), (112, 22), (106, 28), (100, 22)]), ramp("#9be6ff"), flat=True, bias=.1)
            S.glow(106, 18, 28, sky, .9 + .3 * po["raise_"], .1)
        S.paint(S.poly([(48, 62), (92, 62), (100, 110), (94, 150), (80, 168), (60, 168), (46, 150), (40, 110)], 2), mar, tex=t, tamp=.18)
        for k in range(4):
            y0 = 76 + k * 18
            S.paint(S.poly([(50 + k, y0), (90 - k, y0), (88 - k, y0 + 14), (52 + k, y0 + 14)], 1), mar, tex=S.noise(.5, 2, 6 + k), tamp=.18, bias=-.05 * k)
            S.line([(52 + k, y0 + 1), (88 - k, y0 + 1)], mar[5], 1); S.px(70, y0 + 7, gold[5]); S.px(60, y0 + 7, gold[3]); S.px(80, y0 + 7, gold[3])
        S.paint(S.poly([(56, 150), (84, 150), (76, 176), (64, 176)], 1), dark, tex=t, tamp=.2)
        S.paint(S.ell(48, 64, 13, 11), mar, tex=S.noise(.6, .6, 8), tamp=.2, bias=.03); S.paint(S.ell(92, 64, 13, 11), mar, tex=S.noise(.6, .6, 9), tamp=.2, bias=.03)
        S.line([(38, 60), (58, 60)], gold[4], 1); S.line([(82, 60), (102, 60)], gold[4], 1)
        S.paint(S.chain([(88, 66), (102, 84), (106, 104)], [12, 10, 8]), mar, tex=t, tamp=.18)
        S.paint(S.ell(107, 106, 5, 5), gold, flat=True)
        S.paint(S.chain([(52, 66), (42, 88), (46, 110 + 2 * po["step"])], [12, 10, 8]), mar, tex=t, tamp=.18)
        S.paint(S.ell(46, 113 + 2 * po["step"], 4.4, 4.4), gold, flat=True)
        S.paint(S.ell(70, 38, 13, 15), mar, tex=S.noise(.6, .6, 11), tamp=.2, bias=.04)
        S.paint(S.poly([(60, 38), (80, 38), (80, 44), (60, 44)]), ramp("#101820"), flat=True, ol=False, rim=False)
        for ex in (64, 74): S.px(ex, 41, sky); S.px(ex + 1, 41, sky)
        S.glow(70, 41, 12, sky, .6, .1)
        S.line([(70, 24), (70, 50)], gold[3], 1)
        S.specks(S.a, [gold[5], mar[5]], 20, seed=3)
    return S


def wisp(po):
    """Storm wisp: a crackling knot of cloud around a white-hot core, ringed by lightning arcs."""
    S = Sprite(120, 120, seed=33, zoom=Z); S.cs = 0.0
    cloud, core = ramp("#4260b8"), np.array([220, 240, 255.0]); t = S.noise(1.5, 1.5, 4) + S.noise(.7, .7, 5) * .5
    bob = po["bob"] + 3 * math.sin(po["step"] * 1.8)
    with S.xf((60, 66), 1.0, (0, bob), po["lean"]):
        S.glow(60, 60, 54, np.array([110, 150, 255.0]), .8, 0.0)
        for (cx, cy, rx, ry) in ((60, 62, 26, 22), (44, 58, 16, 14), (78, 58, 17, 15), (60, 44, 18, 14), (52, 78, 18, 12), (72, 78, 16, 11)):
            S.paint(S.ell(cx, cy, rx, ry), cloud, tex=t, tamp=.3, bias=.05, ol=True)
        for k in range(5):
            a = k * 1.26 + po["step"] * .5 + po["raise_"] * .7; r1 = 22; r2 = 40 + 6 * po["raise_"]
            pts = [(60 + math.cos(a) * r1, 60 + math.sin(a) * r1), (60 + math.cos(a + .25) * (r1 + 8), 60 + math.sin(a + .25) * (r1 + 8)),
                   (60 + math.cos(a - .1) * (r2 - 4), 60 + math.sin(a - .1) * (r2 - 4)), (60 + math.cos(a + .2) * r2, 60 + math.sin(a + .2) * r2)]
            S.line(pts, np.array([230, 245, 255.0]), 2, clip=False); S.line(pts, np.array([140, 190, 255.0]), 1, clip=False)
        S.paint(S.ell(60, 60, 11, 11), ramp("#ffffff"), flat=True, ol=False, rim=False, bias=.3)
        S.glow(60, 60, 26, core, 1.0, 0.1)
    return S


def lancer(po):
    """Gilded lancer: armoured golden stag-lizard, barded flanks, a long lance lowered from the brow. Faces right."""
    S = Sprite(240, 130, seed=35, zoom=Z); S.cs = 0.3
    gold, dark, belly = ramp("#d8b040"), ramp("#7a5a20"), ramp("#f0e0a0")
    cream = ramp("#fff0c8"); sky = np.array([130, 215, 255.0]); t = _tex(S); st = po["step"]
    with S.xf((110, 120), 1.0, (8, po["bob"]), po["lean"]):
        for (x0, ph, back) in ((58, 1, True), (130, -1, True), (80, -1, False), (150, 1, False)):
            hip = (x0, 80); foot = (x0 - 4 + ph * st * 8, 120); kn = (x0 + 9, 102)
            S.paint(S.chain([hip, kn, foot], [14, 9, 6]), dark if back else gold, tex=t, tamp=.2)
            S.paint(S.poly([(foot[0] - 4, foot[1] - 2), (foot[0] + 8, foot[1] - 1), (foot[0] + 12, foot[1] + 3), (foot[0] - 5, foot[1] + 3)], 1), dark, flat=True)
        S.paint(S.poly([(30, 72), (44, 48), (76, 40), (112, 42), (142, 48), (162, 66), (152, 96), (112, 106), (62, 104), (38, 94)], 2), gold, tex=t, tamp=.22)
        for k in range(5):                                                         # barding plates
            x = 52 + k * 20
            S.paint(S.poly([(x, 52), (x + 18, 52), (x + 17, 96), (x + 2, 96)], 1), gold, tex=S.noise(.5, 2, 5 + k), tamp=.2, bias=.05 * (k % 2) - .04)
            S.line([(x + 2, 54), (x + 16, 54)], cream[4], 1); S.px(x + 9, 74, cream[5])
        S.paint(S.poly([(46, 92), (112, 104), (150, 94), (136, 88), (80, 92)], 2), belly, tex=S.noise(1, 1, 8), tamp=.18)
        S.paint(S.poly([(30, 72), (12, 84 - 5 * st), (6, 102), (22, 96), (34, 90)], 2), gold, tex=S.noise(.5, 2, 3), tamp=.2)
        S.paint(S.poly([(36, 56), (24, 36), (46, 44), (30, 24), (58, 40)], 1, rag=.6), cream, tex=S.noise(.4, 2, 4), tamp=.2)           # mane flames
        S.paint(S.ell(160, 70, 30, 27), gold, tex=t, tamp=.22, bias=.04)
        S.paint(S.poly([(172, 72), (200, 72), (204, 88), (186, 100), (168, 94)], 2), gold, tex=t, tamp=.15, bias=-.03)
        S.paint(S.poly([(172, 78), (192, 78), (192, 88), (172, 90)]), dark, flat=True, ol=False, rim=False)
        S.paint(S.ell(168, 60, 7, 7), ramp("#c8f0ff"), flat=True, ol=True, rim=False)
        S.px(170, 60, (10, 30, 50)); S.px(171, 60, (10, 30, 50)); S.px(167, 58, (255, 255, 255))
        S.glow(168, 60, 16, sky, .6, .1)
        for (hx, d) in ((144, -1), (156, 1)):
            S.paint(S.poly([(hx, 46), (hx + d * 4, 18), (hx + 8, 46)], 1), cream, tex=S.noise(.4, 2, 9), tamp=.2)
        ly = 42 + 8 * po["raise_"]
        S.paint(S.limb((150, 52), (214, ly), 4.4, 2.2), cream, tex=S.noise(.4, 4, 2), tamp=.15)
        S.paint(S.poly([(210, ly - 4), (224, ly + 2), (210, ly + 6)]), ramp("#ffffff"), flat=True, bias=.2)
        S.glow(222, ly + 2, 22, sky, .6 + .4 * po["raise_"], .1)
        S.specks(S.a, [cream[5], gold[5]], 24, seed=5)
    return S


def seraph(po):
    """Seraph knight: white-gold plate, folded feather wings, broad halo, tall sword and shield with a sun disc."""
    S = Sprite(170, 190, seed=37, zoom=Z); S.cs = 0.34
    pl, pl_d, gold = ramp("#e6e0d0"), ramp("#8a8aa0"), ramp("#e8b840")
    feather = ramp("#f0ecd8"); sun = np.array([255, 235, 140.0]); t = _tex(S); st = po["step"]
    with S.xf((75, 184), 1.0, (10, po["bob"]), po["lean"]):
        for (sd, spread) in ((-1, 0), (1, 0)):                                         # wings behind
            for j in range(7):
                bx, by = 75 + sd * 12, 66
                ln = 66 - j * 4
                tipx, tipy = bx + sd * (26 + ln * .75), by - 40 + j * 15
                S.paint(S.poly([(bx, by + j * 3), (bx + sd * 10, by - 6 + j * 3), (tipx, tipy), (tipx - sd * 4, tipy + 14)], 1), feather, tex=S.noise(.4, 2, 5 + j + (sd > 0) * 9), tamp=.2, bias=-.05 * j)
        halo(S, 75, 30, 22, gold[4] * 1.1, 48, 1); halo(S, 75, 30, 18, gold[2], 48, 1)
        S.glow(75, 30, 40, sun, .5, 0.0)
        for (hip, knee, ank) in (((64, 116), (60 - st * 3, 148), (58 - st * 4, 178)), ((86, 116), (90 + st * 3, 148), (94 + st * 4, 178))):
            S.paint(S.chain([hip, knee, ank], [18, 14, 11]), pl_d, tex=t, tamp=.15)
            S.paint(S.ell(knee[0], knee[1], 9, 8), pl, tex=S.noise(.6, .6, 6), tamp=.2)
            S.px(knee[0] - 2, knee[1] - 2, pl[5]); S.px(knee[0] + 2, knee[1] + 2, gold[4])
            S.paint(S.poly([(ank[0] - 9, ank[1] - 4), (ank[0] + 10, ank[1] - 4), (ank[0] + 18, ank[1] + 2), (ank[0] + 14, ank[1] + 6), (ank[0] - 9, ank[1] + 6)], 1), pl_d, tex=t, tamp=.15)
        S.paint(S.poly([(50, 106), (100, 106), (108, 150), (96, 156), (75, 144), (54, 156), (42, 150)], 1), ramp("#b8b4c8"), tex=t, tamp=.2)       # tabard
        S.line([(75, 110), (75, 150)], gold[4], 1)
        S.paint(S.poly([(52, 58), (98, 58), (94, 94), (86, 114), (64, 114), (56, 94)], 2), pl, tex=t, tamp=.18)
        for k in range(4): y0 = 76 + k * 8; S.line([(58 + k, y0), (92 - k, y0)], pl[5], 1); S.line([(58 + k, y0 + 1), (92 - k, y0 + 1)], pl_d[2], 1)
        S.paint(S.ell(75, 88, 6, 6), gold, tex=S.noise(.5, .5, 10), tamp=.15); S.paint(S.ell(75, 88, 2.6, 2.6), ramp("#fff6c8"), flat=True, ol=False, rim=False)
        with S.xf((112, 110), 1.0, (0, 0), -0.5 * po["raise_"]):
            S.paint(S.chain([(94, 64), (110, 84), (114, 106)], [13, 11, 9]), pl_d, tex=t, tamp=.15)
            S.paint(S.limb((114, 124), (116, 22), 3.4, 2.4), ramp("#f4f6ff"), tex=S.noise(.4, 3, 2), tamp=.12, bias=.1)
            S.paint(S.poly([(106, 120), (124, 120), (124, 126), (106, 126)]), gold, flat=True); S.paint(S.ell(115, 130, 4, 4), gold, flat=True)
            S.glow(116, 28, 24, sun, .5 + .5 * po["raise_"], .1)
        S.paint(S.ell(98, 60, 14, 12), pl, tex=S.noise(.6, .6, 7), tamp=.2, bias=.03); S.paint(S.ell(52, 60, 14, 12), pl, tex=S.noise(.6, .6, 8), tamp=.2, bias=.03)
        S.line([(42, 54), (60, 54)], gold[4], 1); S.line([(88, 54), (106, 54)], gold[4], 1)
        S.paint(S.chain([(54, 64), (44, 86), (46, 106)], [13, 11, 9]), pl_d, tex=t, tamp=.15)
        S.paint(S.poly([(24, 66), (54, 62), (56, 114), (40, 142), (26, 116)], 2), pl, tex=t, tamp=.2, bias=-.03)                 # shield
        S.paint(S.ell(40, 94, 9, 9), gold, tex=S.noise(.5, .5, 10), tamp=.15)
        for k in range(8): a = k / 8 * 6.2832; S.line([(40 + 9 * math.cos(a), 94 + 9 * math.sin(a)), (40 + 13 * math.cos(a), 94 + 13 * math.sin(a))], gold[5], 1)
        S.glow(40, 94, 16, sun, .5, .1)
        S.paint(S.ell(75, 40, 13, 15), pl, tex=S.noise(.6, .6, 11), tamp=.2, bias=.04)
        S.paint(S.poly([(65, 40), (85, 40), (85, 46), (65, 46)]), ramp("#14141c"), flat=True, ol=False, rim=False)
        S.px(70, 43, sun); S.px(71, 43, sun); S.px(79, 43, sun); S.px(80, 43, sun)
        S.paint(S.poly([(70, 26), (80, 26), (78, 8), (72, 8)]), gold, flat=True, bias=.05)
        S.specks(S.a, [pl[5], gold[5]], 26, seed=6)
    return S


ENEMIES = {"astral_sentinel": sentinel, "storm_wisp": wisp, "gilded_lancer": lancer, "seraph_knight": seraph}


def bake(only=None):
    os.makedirs(OUT, exist_ok=True)
    for eid, fn in ENEMIES.items():
        if only and eid not in only: continue
        for i, po in enumerate(POSES):
            im = fn(po).finish(1)
            im.save(os.path.join(OUT, f"{eid}_{i}.png"))
        print(eid, im.size)


if __name__ == "__main__":
    bake(sys.argv[1:] or None)
