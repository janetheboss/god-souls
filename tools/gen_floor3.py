"""Floor 3 (Thornwild Expanse) enemies painted with pixel_paint, same recipe as gen_floor2.py.
Run: python tools/gen_floor3.py [id ...]  -> art/enemies/<id>_0..3.png (idle, walk, windup, hit). Sprites face right."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from pixel_paint import Sprite, ramp
from gen_floor2 import POSES, Z, _tex

OUT = os.environ.get("F3_OUT") or os.path.join(os.path.dirname(__file__), "..", "art", "enemies")


def crawler(po):
    """Thorn-backed wolf-lizard of living bark: spiked spine, bone horns, yellow eyes. Faces right."""
    S = Sprite(210, 120, seed=21, zoom=Z); S.cs = 0.3
    bark, dark, belly = ramp("#4f5f2a"), ramp("#2c3a18"), ramp("#8a9a48")
    thorn, bone = ramp("#8a6a38"), ramp("#d8c88a"); t = _tex(S); st = po["step"]
    with S.xf((105, 112), 1.0, (0, po["bob"]), po["lean"]):
        for (x0, ph, back) in ((56, 1, True), (130, -1, True), (80, -1, False), (150, 1, False)):
            hip = (x0, 74); foot = (x0 - 4 + ph * st * 8, 112); kn = (x0 + 10, 94)
            S.paint(S.chain([hip, kn, foot], [14, 9, 6]), dark if back else bark, tex=t, tamp=.2)
            S.paint(S.poly([(foot[0] - 4, foot[1] - 2), (foot[0] + 9, foot[1] - 1), (foot[0] + 13, foot[1] + 3), (foot[0] - 5, foot[1] + 3)], 1), bark, flat=True, bias=-.06)
            for j in range(3): S.paint(S.poly([(foot[0] + 5 + j * 3, foot[1] + 2), (foot[0] + 7 + j * 3, foot[1] + 2), (foot[0] + 9 + j * 3, foot[1] + 6)]), bone, flat=True, ol=False, rim=False)
        S.paint(S.poly([(28, 66), (42, 42), (72, 34), (112, 36), (142, 44), (162, 62), (152, 90), (112, 98), (62, 96), (38, 88)], 2), bark, tex=t, tamp=.24)
        S.paint(S.poly([(44, 86), (110, 98), (150, 88), (136, 82), (80, 86)], 2), belly, tex=S.noise(1, 1, 8), tamp=.2)
        for k in range(8):                                                       # spine thorns, tall in the middle
            x = 40 + k * 13; hgt = 16 + (4 - abs(k - 3.5)) * 6
            S.paint(S.poly([(x, 46), (x + 5, 46 - hgt), (x + 11, 44)], 1), thorn, tex=S.noise(.4, 2, 5 + k), tamp=.2, bias=.03 * k)
            S.line([(x + 5, 44 - hgt + 4), (x + 5, 44)], thorn[5], 1)
        S.paint(S.poly([(28, 66), (10, 78 - 5 * st), (2, 96), (18, 90), (32, 84)], 2), dark, tex=S.noise(.5, 2, 3), tamp=.2)    # tail
        for k in range(3): S.paint(S.poly([(14 - k * 3, 84 - 4 * st + k * 3), (8 - k * 3, 80 - 4 * st + k * 3), (14 - k * 3, 90 - 4 * st + k * 3)]), thorn, flat=True)
        S.paint(S.ell(158, 64, 31, 28), bark, tex=t, tamp=.22, bias=.03)
        S.paint(S.poly([(170, 66), (196, 66), (200, 82), (184, 96), (166, 90)], 2), bark, tex=t, tamp=.15, bias=-.04)
        S.paint(S.poly([(170, 78), (198, 76), (198, 82), (182, 94), (168, 88)]), ramp("#12060c"), flat=True, ol=False, rim=False)
        for k in range(6): S.paint(S.poly([(173 + k * 4, 77), (175.5 + k * 4, 77), (174 + k * 4, 86 - (k % 2) * 2)]), bone, flat=True, ol=False, rim=False, bias=.1)
        for (hx, hy, d) in ((142, 40, -1), (156, 36, 1)):                         # horns
            S.paint(S.poly([(hx, hy + 6), (hx + d * 3, hy - 22), (hx + 7, hy + 6)], 1), bone, tex=S.noise(.4, 2, 9), tamp=.2)
        S.paint(S.ell(166, 56, 7, 7), ramp("#fff070"), flat=True, ol=True, rim=False)
        S.px(168, 56, (12, 12, 12)); S.px(169, 56, (12, 12, 12)); S.px(165, 54, (255, 255, 255))
        S.glow(166, 56, 16, np.array([255, 230, 90.0]), .5 + .5 * po["raise_"], .1)
        for k in range(3): S.line([(60 + k * 30, 40), (66 + k * 30, 60), (62 + k * 30, 74)], dark[1], 1)
        S.specks(S.a, [belly[5], thorn[5]], 22, seed=8)
    return S


def shaman(po):
    """Mushroom-headed sporecaller: ragged moss robe, huge red cap with pale spots, glowing spore staff."""
    S = Sprite(130, 190, seed=23, zoom=Z); S.cs = 0.3
    robe, dark, skin = ramp("#4f6030"), ramp("#232e14"), ramp("#b8a886")
    cap, wood = ramp("#a8402e"), ramp("#5a4328")
    spore = np.array([200, 255, 110.0]); t = _tex(S)
    with S.xf((65, 182), 1.0, (0, po["bob"]), po["lean"]):
        with S.xf((98, 104), 1.0, (0, 0), -0.5 * po["raise_"]):
            S.paint(S.limb((100, 180), (98, 36), 3.4, 3.0), wood, tex=S.noise(.5, 3, 3), tamp=.22)
            S.paint(S.chain([(98, 40), (92, 26), (100, 14)], [3, 3, 2.4]), wood, flat=True)
            S.paint(S.ell(100, 12, 6, 6), ramp("#b8ff60"), flat=True, ol=True, rim=False)
            S.glow(100, 12, 30, spore, .8 + .4 * po["raise_"], .1)
            for k in range(5): S.px(92 + k * 4, 24 - (k % 3) * 5, spore)
        S.paint(S.poly([(50, 62), (80, 62), (92, 100), (98, 146), (100, 176), (90, 170), (84, 182), (74, 172), (66, 184), (56, 172), (46, 182), (40, 170), (30, 176), (34, 140), (42, 98)], 1, rag=1.1), robe, tex=t, tamp=.22)
        for i in range(8):
            x0 = 46 + i * 4.6
            S.line([(x0, 74), (x0 + (i - 3.5) * 3, 130), (x0 + (i - 3.5) * 4, 172 + (i % 3) * 3)], dark[1], 1)
            if i % 2: S.line([(x0 + 1, 80), (x0 + (i - 3.5) * 3 + 1, 128)], robe[4], 1)
        for k in range(9): S.line([(32 + k * 8, 172 + (k % 2) * 3), (34 + k * 8, 180 - (k % 3))], ramp("#7aa040")[3], 1, clip=False)
        S.paint(S.poly([(46, 64), (54, 54), (78, 54), (88, 64), (80, 70), (54, 70)], 2), robe, tex=t, tamp=.2, bias=.05)
        for (mx, my) in ((52, 100), (74, 118), (60, 142), (80, 90)): S.paint(S.ell(mx, my, 4, 3), ramp("#c8d880"), tex=S.noise(.5, .5, 4), tamp=.2)    # moss patches
        S.paint(S.chain([(64, 52), (66, 46), (66, 40)], [10, 9, 8]), skin, tex=t, tamp=.15)
        S.paint(S.ell(66, 40, 9, 10), skin, tex=t, tamp=.15)
        S.paint(S.poly([(58, 40), (74, 40), (73, 45), (59, 45)]), ramp("#1a0d08"), flat=True, ol=False, rim=False)
        S.px(61, 40, spore); S.px(62, 40, spore); S.px(70, 40, spore); S.px(71, 40, spore)
        S.glow(66, 40, 14, spore, .55, .1)
        S.paint(S.poly([(30, 34), (36, 16), (52, 4), (68, 2), (84, 6), (98, 18), (102, 34), (90, 38), (66, 34), (42, 38)], 2), cap, tex=S.noise(1, 1, 12) * .8 + t * .3, tamp=.22)     # the cap
        for (cx_, cy_, r_) in ((44, 22, 4.5), (62, 12, 5.5), (82, 16, 4), (92, 28, 3.2), (54, 30, 3)):
            S.paint(S.ell(cx_, cy_, r_, r_ * .8), ramp("#f0e8c8"), flat=True, ol=False, rim=False, bias=.1)
        S.paint(S.poly([(34, 34), (98, 34), (92, 41), (66, 38), (40, 41)], 1), ramp("#d8c9a4"), tex=S.noise(.4, 2, 6), tamp=.2, bias=-.05)    # gills under the cap
        S.paint(S.chain([(80, 66), (92, 84), (98, 102)], [12, 10, 8]), robe, tex=t, tamp=.2)
        S.paint(S.ell(98, 105, 4.4, 4.4), skin, tex=S.noise(.5, .5, 4), tamp=.15)
        S.paint(S.chain([(52, 66), (42, 88), (40, 108 + 2 * po["step"])], [12, 10, 7]), robe, tex=t, tamp=.2)
        S.paint(S.ell(40, 111 + 2 * po["step"], 4, 4.6), skin, tex=S.noise(.5, .5, 5), tamp=.15)
        for k in range(10): S.px(30 + (k * 37) % 70, 60 + (k * 53) % 100, spore * .85)
        S.specks(S.a, [spore * .7, robe[5]], 16, seed=5)
    return S


def stalker(po):
    """Root stalker: a hunched man-shaped knot of roots with a crooked wooden head, moss shoulders and a gnarled club."""
    S = Sprite(140, 190, seed=25, zoom=Z); S.cs = 0.3
    wood, dark, moss = ramp("#6a4a2a"), ramp("#2e1e10"), ramp("#4f7a2a")
    eye = np.array([255, 225, 70.0]); t = _tex(S); st = po["step"]
    with S.xf((70, 184), 1.0, (0, po["bob"]), po["lean"]):
        for (hip, knee, ank) in (((58, 116), (50 - st * 3, 150), (46 - st * 6, 180)), ((82, 116), (90 + st * 3, 150), (96 + st * 5, 180))):
            S.paint(S.chain([hip, knee, ank], [16, 12, 9]), wood, tex=S.noise(.6, 3, 4) + t * .3, tamp=.24)
            for j in range(4): S.line([(hip[0] + (j - 1.5) * 3, hip[1] + 6), (knee[0] + (j - 1.5) * 2, knee[1]), (ank[0] + (j - 1.5) * 2.4, ank[1] - 4)], dark[1], 1)
            for j in range(4): S.line([(ank[0] - 4, ank[1]), (ank[0] + 4 + j * 4, ank[1] + 3 - (j % 2)), (ank[0] + 9 + j * 5, ank[1] + 5)], wood[2], 2, clip=False)
        S.paint(S.poly([(44, 62), (96, 62), (100, 98), (92, 124), (48, 124), (40, 98)], 2), wood, tex=S.noise(.6, 3, 4) + t * .3, tamp=.26)
        for k in range(7): S.line([(48 + k * 7, 70), (46 + k * 7.5, 98), (50 + k * 7, 122)], dark[1], 1)
        for k in range(5): S.line([(50 + k * 9, 80 + (k % 2) * 8), (58 + k * 9, 92)], wood[5], 1)
        S.paint(S.poly([(40, 126), (100, 126), (96, 144), (84, 138), (70, 148), (56, 138), (44, 144)], 1, rag=1.0), moss, tex=t, tamp=.22)       # leaf kilt
        S.paint(S.ell(46, 64, 14, 11), moss, tex=S.noise(.8, .8, 6), tamp=.25)                          # moss shoulders
        S.paint(S.ell(96, 64, 14, 11), moss, tex=S.noise(.8, .8, 7), tamp=.25)
        S.paint(S.chain([(48, 68), (38, 94), (42 + st, 116)], [14, 11, 9]), wood, tex=S.noise(.5, 3, 8), tamp=.24)
        S.paint(S.ell(42 + st, 120, 5, 6), wood, tex=S.noise(.5, .5, 4), tamp=.15)
        for fx in (-2.6, 0, 2.6): S.line([(42 + st + fx, 123), (42 + st + fx * 1.5, 131)], wood[3], 2)
        with S.xf((106, 106), 1.0, (0, 0), -0.7 * po["raise_"]):
            S.paint(S.chain([(94, 68), (108, 88), (112, 106)], [14, 11, 9]), wood, tex=S.noise(.5, 3, 9), tamp=.24)
            S.paint(S.limb((110, 126), (112, 56), 5.6, 5.0), ramp("#4a3018"), tex=S.noise(.5, 3, 2), tamp=.24)
            S.paint(S.poly([(100, 52), (122, 52), (126, 22), (118, 10), (106, 12), (98, 26)], 2), ramp("#4a3018"), tex=S.noise(.5, 2, 3), tamp=.26)   # club head
            for (bx, by, d) in ((100, 30, -1), (124, 30, 1), (112, 12, 0), (104, 46, -1), (122, 46, 1)):
                S.paint(S.poly([(bx - 2, by), (bx + 2, by), (bx + d * 8, by - 6 + abs(d) * 3)]), ramp("#cdb782"), flat=True, ol=False, rim=False)
            S.paint(S.ell(112, 108, 5, 5), wood, flat=True)
        S.paint(S.chain([(70, 62), (72, 52), (74, 46)], [18, 15, 12]), wood, tex=t, tamp=.2)
        S.paint(S.poly([(58, 28), (62, 10), (78, 4), (90, 14), (92, 34), (80, 52), (66, 50)], 2), wood, tex=S.noise(.6, 2, 3) + t * .3, tamp=.28, bias=.03)
        for k in range(4): S.line([(62 + k * 6, 14 + k), (66 + k * 5, 46)], dark[1], 1)
        S.paint(S.poly([(66, 22), (80, 22), (78, 30), (68, 30)]), ramp("#0d0804"), flat=True, ol=False, rim=False)
        S.px(69, 26, eye); S.px(70, 26, eye); S.px(76, 26, eye); S.px(77, 26, eye)
        S.glow(73, 26, 14, eye, .6, .1)
        for k in range(4): S.line([(66 + k * 7, 40), (64 + k * 7, 50 + (k % 2) * 3)], dark[0], 1)
        for k in range(3): S.paint(S.poly([(60 + k * 12, 10 - k % 2 * 3), (64 + k * 12, -2 + k % 2 * 4), (68 + k * 12, 10)], 1), moss, flat=True)
        S.specks(S.a, [wood[5], moss[4]], 24, seed=6)
    return S


def brute(po):
    """Bramble brute: hulking moss-and-bark giant, thorn-armoured shoulders, huge fists, spiked log club."""
    S = Sprite(170, 190, seed=27, zoom=Z); S.cs = 0.34
    bark, dark, moss = ramp("#4f6a2e"), ramp("#1e2c12"), ramp("#6f9a3a")
    wood, thorn = ramp("#5a3a1e"), ramp("#cdb782")
    eye = np.array([255, 190, 50.0]); t = _tex(S); st = po["step"]
    with S.xf((85, 184), 1.0, (0, po["bob"]), po["lean"]):
        for (hip, knee, ank) in (((64, 114), (58 - st * 3, 150), (54 - st * 5, 180)), ((104, 114), (110 + st * 3, 150), (114 + st * 4, 180))):
            S.paint(S.chain([hip, knee, ank], [24, 19, 15]), bark, tex=S.noise(.6, 3, 4) + t * .3, tamp=.24)
            S.paint(S.poly([(ank[0] - 12, ank[1] - 6), (ank[0] + 14, ank[1] - 6), (ank[0] + 24, ank[1] + 2), (ank[0] + 20, ank[1] + 5), (ank[0] - 12, ank[1] + 5)], 1), dark, tex=t, tamp=.2)
            for j in range(3): S.paint(S.poly([(ank[0] + 22 + j * 0, ank[1] - 2 + j * 2), (ank[0] + 30, ank[1] + j * 2), (ank[0] + 22, ank[1] + 3 + j * 2)]), thorn, flat=True, ol=False, rim=False)
        S.paint(S.poly([(40, 60), (130, 60), (140, 96), (126, 128), (44, 128), (30, 96)], 2), bark, tex=S.noise(.6, 3, 4) + t * .3, tamp=.26)
        S.paint(S.poly([(54, 80), (116, 80), (112, 120), (60, 120)], 2), moss, tex=S.noise(1, 1, 5), tamp=.28, bias=-.05)
        for k in range(8): S.line([(44 + k * 11, 66), (42 + k * 11.5, 100), (46 + k * 11, 126)], dark[1], 1)
        S.paint(S.poly([(40, 124), (130, 124), (124, 150), (108, 142), (90, 156), (72, 142), (54, 152), (44, 144)], 1, rag=1.0), ramp("#2f4a1c"), tex=t, tamp=.22)
        S.paint(S.ell(42, 64, 22, 17), bark, tex=S.noise(.7, .7, 6), tamp=.26, bias=.03)
        S.paint(S.ell(128, 64, 22, 17), bark, tex=S.noise(.7, .7, 7), tamp=.26, bias=.03)
        for (bx, by, d) in ((30, 54, -1), (42, 46, 0), (54, 52, 1), (118, 52, -1), (130, 46, 0), (142, 54, 1)):      # shoulder thorns
            S.paint(S.poly([(bx - 4, by + 8), (bx + 4, by + 8), (bx + d * 6, by - 14)], 1), thorn, tex=S.noise(.4, 2, 5), tamp=.15)
        S.paint(S.chain([(40, 70), (26, 100), (28 + st * 2, 130)], [24, 20, 17]), bark, tex=S.noise(.5, 3, 8), tamp=.26)
        S.paint(S.ell(28 + st * 2, 138, 12, 11), bark, tex=S.noise(.6, .6, 4), tamp=.22)
        for fx in (-6, 0, 6): S.line([(28 + st * 2 + fx, 134), (28 + st * 2 + fx, 146)], dark[1], 1)
        with S.xf((142, 110), 1.0, (0, 0), -0.7 * po["raise_"]):
            S.paint(S.chain([(130, 70), (144, 94), (146, 116)], [24, 20, 17]), bark, tex=S.noise(.5, 3, 9), tamp=.26)
            S.paint(S.limb((146, 150), (148, 46), 9, 8), wood, tex=S.noise(.5, 3, 2), tamp=.26)
            S.paint(S.ell(148, 40, 15, 22), wood, tex=S.noise(.5, 2, 3), tamp=.28)
            for (bx, by, d) in ((134, 34, -1), (162, 34, 1), (148, 14, 0), (136, 54, -1), (160, 54, 1), (148, 56, 0)):
                S.paint(S.poly([(bx - 3, by), (bx + 3, by), (bx + d * 10, by - 8 + abs(d) * 4)]), thorn, flat=True, ol=False, rim=False)
            S.paint(S.ell(146, 120, 12, 11), bark, tex=S.noise(.6, .6, 5), tamp=.22)
        S.paint(S.chain([(85, 64), (86, 52), (86, 46)], [26, 22, 18]), bark, tex=t, tamp=.2)
        S.paint(S.poly([(66, 30), (70, 10), (86, 4), (102, 10), (106, 30), (98, 52), (74, 52)], 2), bark, tex=S.noise(.6, 2, 3) + t * .3, tamp=.28, bias=.04)
        S.paint(S.poly([(72, 26), (100, 26), (98, 36), (74, 36)]), ramp("#0d0804"), flat=True, ol=False, rim=False)
        S.px(77, 31, eye); S.px(78, 31, eye); S.px(94, 31, eye); S.px(95, 31, eye)
        S.glow(86, 31, 20, eye, .7, .1)
        for k in range(5): S.line([(72 + k * 7, 40), (70 + k * 7.4, 54)], dark[0], 1)
        for k in range(4): S.paint(S.poly([(68 + k * 10, 10), (72 + k * 10, -4 + (k % 2) * 4), (76 + k * 10, 10)], 1), moss, flat=True)
        S.specks(S.a, [moss[5], thorn[4]], 30, seed=9)
    return S


ENEMIES = {"thorn_crawler": crawler, "spore_shaman": shaman, "root_stalker": stalker, "bramble_brute": brute}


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
