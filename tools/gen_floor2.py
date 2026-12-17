"""Floor 2 (Drowned Reliquary) enemies painted on the native pixel grid with pixel_paint, the same recipe as the hero and the hub NPCs.
Run: python tools/gen_floor2.py [id ...]  -> art/enemies/<id>_0..3.png (idle, walk, windup, hit). Sprites face right, feet on the bottom edge."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from pixel_paint import Sprite, ramp

OUT = os.environ.get("F2_OUT") or os.path.join(os.path.dirname(__file__), "..", "art", "enemies")
POSES = [dict(bob=0, lean=0.0, step=0, raise_=0.0), dict(bob=-2, lean=0.05, step=1, raise_=0.0),
         dict(bob=2, lean=-0.10, step=0, raise_=1.0), dict(bob=0, lean=0.13, step=0, raise_=-0.4)]
Z = 2.0


def _tex(S):
    return S.noise(.8, 3, 1) * .6 + S.noise(2, 2, 2) * .3 + S.noise(.6, .6, 9) * .5


def acolyte(po):
    """Hooded drowned cultist: tattered tide-robe, kelp beard, glowing eyes, barnacled trident."""
    S = Sprite(130, 190, seed=5, zoom=Z); S.cs = 0.3
    robe, dark, skin = ramp("#2b5a5a"), ramp("#12302f"), ramp("#7aa8a0")
    kelp, bone, rust = ramp("#3a8a5a"), ramp("#c9d2c0"), ramp("#6a5a46")
    glow = np.array([170, 255, 240.0]); t = _tex(S)
    with S.xf((65, 182), 1.0, (0, po["bob"]), po["lean"]):
        with S.xf((98, 100), 1.0, (0, 0), -0.5 * po["raise_"]):          # trident: pole, crossbar, three prongs
            S.paint(S.limb((100, 180), (96, 26), 3.4, 2.8), rust, tex=S.noise(.5, 3, 3), tamp=.2)
            S.paint(S.limb((89, 28), (103, 28), 2.6, 2.6), bone, flat=True)
            for x, tip in ((90, 10), (96, 4), (102, 10)):
                S.paint(S.poly([(x - 1.6, 28), (x + 1.6, 28), (x, tip)]), bone, flat=True, bias=.05)
            for (bx, by) in ((97, 60), (98, 80), (99, 120), (98, 150)): S.px(bx, by, bone[4]); S.px(bx + 1, by + 1, kelp[3])
            if po["raise_"] > 0: S.glow(96, 8, 24, glow, .9 * po["raise_"], .1)
        S.paint(S.poly([(50, 56), (80, 56), (90, 90), (100, 140), (104, 176), (96, 172), (90, 182), (80, 174), (72, 184), (62, 175), (52, 183), (44, 174), (34, 180), (30, 150), (40, 100)], 1, rag=1.0), robe, tex=t, tamp=.2)
        for i in range(9):
            x0 = 46 + i * 4.2
            S.line([(x0, 70), (x0 + (i - 4) * 2.6, 130), (x0 + (i - 4) * 3.4, 174 + (i % 3) * 3)], dark[1], 1)
            if i % 2: S.line([(x0 + 1, 76), (x0 + (i - 4) * 2.6 + 1, 128)], robe[4], 1)
        for k in range(10): S.line([(34 + k * 7, 176 + (k % 2) * 3), (36 + k * 7, 181 - (k % 3))], kelp[2], 1, clip=False)
        S.paint(S.poly([(46, 62), (54, 46), (76, 46), (86, 62), (78, 68), (54, 68)], 2), robe, tex=t, tamp=.18, bias=.04)
        S.paint(S.poly([(50, 52), (48, 38), (55, 22), (66, 12), (78, 24), (84, 40), (82, 54), (66, 58)], 2), robe, tex=t, tamp=.2, bias=.02)
        S.paint(S.ell(68, 40, 9, 11), ramp("#04100f"), flat=True, ol=False, rim=False)
        for ex in (64, 72): S.px(ex, 38, glow); S.px(ex + 1, 38, glow)
        S.glow(68, 38, 16, glow, .7, .15)
        for i, bx in enumerate((62, 67, 72)):
            S.paint(S.chain([(bx, 48), (bx - 2 + i, 58), (bx + 1, 68 + i * 2)], [3.4, 2.6, 1.4]), kelp, tex=S.noise(.5, 2, 6 + i), tamp=.2)
        S.paint(S.chain([(80, 62), (92, 80), (98, 98)], [12, 10, 8]), robe, tex=t, tamp=.2)
        S.paint(S.ell(98, 100, 4.6, 4.6), skin, tex=S.noise(.5, .5, 4), tamp=.15)
        for fx in (-2.5, 0, 2.5): S.line([(98 + fx, 102), (98 + fx * 1.3, 107)], skin[2], 1)
        S.paint(S.chain([(52, 62), (42, 84), (40, 104 + 2 * po["step"])], [12, 10, 7]), robe, tex=t, tamp=.2)
        S.paint(S.ell(40, 107 + 2 * po["step"], 4, 5), skin, tex=S.noise(.5, .5, 5), tamp=.15)
        for fx in (-2.5, 0, 2.5): S.line([(40 + fx, 109 + 2 * po["step"]), (40 + fx * 1.2, 115 + 2 * po["step"])], skin[2], 1)
        for k in range(4): S.line([(44 - k, 90 + k * 4), (40 - k * 2, 100 + k * 5)], kelp[3], 1)
        S.specks(S.a, [bone[4], kelp[4]], 22, seed=3)
    return S


def spitter(po):
    """Bloated fish-headed ghoul: pot belly, gill fins, wide fanged mouth that glows with brine."""
    S = Sprite(130, 180, seed=7, zoom=Z); S.cs = 0.3
    skin, belly, fin = ramp("#5f8f72"), ramp("#a8c49a"), ramp("#2f6a58")
    cloth, rag = ramp("#34483e"), ramp("#7a6a4a")
    acid = np.array([150, 255, 190.0]); t = _tex(S)
    st = po["step"]
    with S.xf((65, 176), 1.0, (0, po["bob"]), po["lean"]):
        for (hip, knee, ank, sd) in (((54, 110), (50 + st * 3, 142), (46 + st * 5, 172), -1), ((76, 110), (80 - st * 3, 142), (84 - st * 4, 172), 1)):
            S.paint(S.chain([hip, knee, ank], [16, 12, 9]), skin, tex=t, tamp=.18)
            S.paint(S.poly([(ank[0] - 8, ank[1] - 2), (ank[0] + 9, ank[1] - 2), (ank[0] + 16, ank[1] + 3), (ank[0] + 14, ank[1] + 5), (ank[0] - 8, ank[1] + 5)], 1), fin, tex=t, tamp=.15)
            for j in range(3): S.line([(ank[0] + 6 + j * 3, ank[1] + 1), (ank[0] + 7 + j * 3, ank[1] + 5)], skin[0], 1)
        S.paint(S.ell(65, 92, 28, 30), skin, tex=t, tamp=.2)
        S.paint(S.ell(66, 98, 19, 22), belly, tex=S.noise(1, 1, 8), tamp=.2)
        for k in range(5): S.line([(52 + k * 6, 84 + abs(k - 2) * 2), (53 + k * 6, 112 - abs(k - 2) * 2)], belly[1], 1)
        S.paint(S.poly([(40, 108), (90, 108), (96, 134), (86, 130), (80, 142), (68, 128), (58, 144), (48, 130), (36, 134)], 1, rag=1.1), cloth, tex=t, tamp=.2)
        S.paint(S.poly([(40, 74), (62, 70), (60, 112), (48, 118)], 1), rag, tex=t, tamp=.15, bias=-.1)          # sodden sash across the chest
        S.paint(S.chain([(44, 70), (30, 88), (28 - st * 2, 112)], [13, 11, 9]), skin, tex=t, tamp=.18)
        S.paint(S.ell(28 - st * 2, 116, 5, 6), skin, tex=S.noise(.5, .5, 4), tamp=.15)
        for fx in (-2.5, 0, 2.5): S.line([(28 - st * 2 + fx, 119), (28 - st * 2 + fx * 1.4, 126)], belly[1], 1)
        S.paint(S.chain([(86, 70), (100, 88 - 10 * po["raise_"]), (108, 96 - 22 * po["raise_"])], [13, 11, 9]), skin, tex=t, tamp=.18)
        S.paint(S.ell(109, 98 - 22 * po["raise_"], 5.4, 5.4), skin, tex=S.noise(.5, .5, 5), tamp=.15)
        if po["raise_"] > 0: S.glow(112, 92 - 22 * po["raise_"], 18, acid, .8 * po["raise_"], .1)
        S.paint(S.chain([(60, 62), (64, 52), (68, 46)], [20, 16, 14]), skin, tex=t, tamp=.18)                  # neck
        for k in range(3):                                                                            # dorsal fin crest
            S.paint(S.poly([(50 + k * 7, 40), (52 + k * 7, 18 - k * 2), (58 + k * 7, 40)], 1), fin, tex=S.noise(.4, 2, 4 + k), tamp=.2, bias=.04 * k)
        S.paint(S.ell(68, 38, 21, 17), skin, tex=t, tamp=.18)                                           # head
        S.paint(S.poly([(78, 40), (98, 36), (100, 46), (92, 56), (78, 54)], 2), skin, tex=t, tamp=.15, bias=-.05)   # snout
        S.paint(S.poly([(79, 47), (97, 44), (97, 49), (88, 55), (79, 53)]), ramp("#1a0d12"), flat=True, ol=False, rim=False)
        for k in range(5): S.paint(S.poly([(81 + k * 3.4, 46 - k * .3), (83 + k * 3.4, 46 - k * .3), (82 + k * 3.4, 51)]), ramp("#e8e8d0"), flat=True, ol=False, rim=False, bias=.1)
        S.glow(92, 51, 14, acid, .75 + .25 * po["raise_"], .12)
        S.paint(S.ell(66, 31, 6.5, 6.5), ramp("#e8ffa0"), flat=True, ol=True, rim=False)
        S.px(67, 31, (10, 10, 10)); S.px(68, 31, (10, 10, 10)); S.px(66, 29, (255, 255, 255))
        S.paint(S.poly([(50, 36), (42, 28), (46, 44)], 1), fin, tex=S.noise(.4, 2, 8), tamp=.2)
        S.paint(S.poly([(50, 46), (40, 44), (46, 56)], 1), fin, tex=S.noise(.4, 2, 9), tamp=.2)
        for (gx_, gy_) in ((58, 38), (58, 43), (59, 48)): S.line([(gx_, gy_), (gx_ + 4, gy_ + 1)], skin[0], 1)
        S.specks(S.a, [belly[5], acid * .7], 24, seed=4)
    return S


def lurker(po):
    """Deep-water anglerfish beast on four clawed legs, lure lantern swinging over its fanged mouth. Faces right."""
    S = Sprite(210, 120, seed=9, zoom=Z); S.cs = 0.3
    body, belly, fin = ramp("#244a66"), ramp("#6a98b2"), ramp("#2f7a96")
    bone = ramp("#d6e4e0"); lure = np.array([150, 255, 235.0]); t = _tex(S); st = po["step"]
    with S.xf((105, 112), 1.0, (0, po["bob"]), po["lean"]):
        for (x0, ph, back) in ((58, 1, True), (132, -1, True), (80, -1, False), (150, 1, False)):
            hip = (x0, 76); foot = (x0 - 6 + ph * st * 7, 112)
            kn = (x0 + 8, 96)
            S.paint(S.chain([hip, kn, foot], [13, 9, 6]), ramp("#16344a") if back else body, tex=t, tamp=.18)
            S.paint(S.poly([(foot[0] - 5, foot[1] - 2), (foot[0] + 9, foot[1] - 1), (foot[0] + 12, foot[1] + 3), (foot[0] - 6, foot[1] + 3)], 1), body, flat=True, bias=-.05)
            for j in range(3): S.paint(S.poly([(foot[0] + 4 + j * 3, foot[1] + 2), (foot[0] + 6 + j * 3, foot[1] + 2), (foot[0] + 8 + j * 3, foot[1] + 6)]), bone, flat=True, ol=False, rim=False)
        S.paint(S.poly([(30, 70), (40, 44), (70, 34), (110, 36), (140, 44), (160, 62), (150, 90), (110, 100), (60, 98), (36, 90)], 2), body, tex=t, tamp=.22)
        S.paint(S.poly([(46, 88), (110, 100), (150, 90), (138, 84), (80, 88)], 2), belly, tex=S.noise(1, 1, 8), tamp=.2)
        for k in range(7):                                                      # dorsal spines
            x = 44 + k * 14
            S.paint(S.poly([(x, 46 - abs(k - 3) * 2), (x + 6, 22 - (3 - abs(k - 3)) * 3 + abs(k - 3) * 2), (x + 12, 40)], 1), fin, tex=S.noise(.4, 2, 5 + k), tamp=.2, bias=.03 * k)
        S.paint(S.poly([(30, 70), (12, 82 - 4 * st), (6, 100), (20, 94), (34, 88)], 2), fin, tex=S.noise(.5, 2, 3), tamp=.2)       # tail
        S.paint(S.ell(158, 66, 32, 30), body, tex=t, tamp=.2, bias=.03)                                          # head
        S.paint(S.poly([(170, 72), (196, 70), (200, 86), (184, 100), (166, 94)], 2), body, tex=t, tamp=.15, bias=-.04)
        S.paint(S.poly([(170, 82), (198, 80), (198, 86), (182, 98), (168, 92)]), ramp("#12060c"), flat=True, ol=False, rim=False)
        for k in range(7): S.paint(S.poly([(172 + k * 3.8, 80), (174.5 + k * 3.8, 80), (173 + k * 3.8, 89 - (k % 2) * 2)]), bone, flat=True, ol=False, rim=False, bias=.1)
        for k in range(5): S.paint(S.poly([(172 + k * 4.8, 94 - k), (175 + k * 4.8, 94 - k), (173.5 + k * 4.8, 88 - k)]), bone, flat=True, ol=False, rim=False)
        S.paint(S.ell(166, 56, 7.5, 7.5), ramp("#f0ffa8"), flat=True, ol=True, rim=False)
        S.px(168, 56, (12, 12, 12)); S.px(169, 56, (12, 12, 12)); S.px(165, 54, (255, 255, 255))
        sway = math.sin(st * 1.4) * 4
        stalk = [(150, 38), (164, 14 - po["raise_"] * 6), (186 + sway, 8 - po["raise_"] * 6), (196 + sway, 28 + po["raise_"] * 14)]
        S.paint(S.chain(stalk, [4, 3, 2.4, 2]), fin, flat=True)
        S.paint(S.ell(*stalk[-1], 7, 7), ramp("#7affe6"), flat=True, ol=True, rim=False)
        S.glow(stalk[-1][0], stalk[-1][1], 30, lure, 1.0, .1)
        for k in range(3): S.px(176 + k * 5, 44 + k * 4, bone[4])
        S.specks(S.a, [belly[5], bone[3]], 28, seed=6)
    return S


def guard(po):
    """Sunken reliquary knight: barnacled plate, tower shield with a reliquary seal, glowing staff, gold trim."""
    S = Sprite(140, 190, seed=11, zoom=Z); S.cs = 0.34
    pl, pl_d, gold = ramp("#5f8184"), ramp("#27404a"), ramp("#c9a64e")
    cloth, glow = ramp("#1f3a40"), np.array([170, 255, 240.0]); t = _tex(S); st = po["step"]
    with S.xf((70, 184), 1.0, (0, po["bob"]), po["lean"]):
        with S.xf((108, 110), 1.0, (0, 0), -0.45 * po["raise_"]):
            S.paint(S.limb((110, 184), (108, 16), 3.2, 3.2), ramp("#3a2f22"), tex=S.noise(.5, 3, 2), tamp=.2)
            S.paint(S.ell(108, 14, 6.5, 6.5), ramp("#7affe6"), flat=True, ol=True, rim=False)
            S.glow(108, 14, 28, glow, .8 + .3 * po["raise_"], .1)
        S.paint(S.poly([(46, 70), (88, 70), (96, 130), (92, 168), (80, 160), (70, 176), (58, 160), (46, 168), (44, 130)], 1, rag=1.0), cloth, tex=t, tamp=.2)
        for (hip, knee, ank, sd) in (((56, 112), (52 - st * 3, 146), (50 - st * 5, 178), -1), ((84, 112), (88 + st * 3, 146), (92 + st * 4, 178), 1)):
            S.paint(S.chain([hip, knee, ank], [18, 14, 11]), pl_d, tex=t, tamp=.15)
            S.paint(S.ell(knee[0], knee[1], 9, 8), pl, tex=S.noise(.6, .6, 6), tamp=.2)
            S.px(knee[0] - 2, knee[1] - 2, pl[5]); S.px(knee[0] + 2, knee[1] + 2, gold[4])
            S.paint(S.poly([(ank[0] - 9, ank[1] - 4), (ank[0] + 10, ank[1] - 4), (ank[0] + 18, ank[1] + 2), (ank[0] + 14, ank[1] + 6), (ank[0] - 9, ank[1] + 6)], 1), pl_d, tex=t, tamp=.15)
        S.paint(S.poly([(46, 56), (94, 56), (90, 92), (82, 116), (58, 116), (50, 92)], 2), pl, tex=t, tamp=.2)
        for k in range(4):
            y0 = 76 + k * 8
            S.line([(52 + k, y0), (88 - k, y0)], pl[5], 1); S.line([(52 + k, y0 + 1), (88 - k, y0 + 1)], pl_d[1], 1)
        S.line([(70, 58), (70, 112)], gold[3], 1); S.px(70, 90, gold[5]); S.px(69, 90, gold[4]); S.px(71, 90, gold[4])
        S.paint(S.poly([(56, 112), (84, 112), (88, 124), (70, 130), (52, 124)], 1), pl_d, tex=t, tamp=.15)
        S.paint(S.chain([(88, 60), (104, 80), (108, 104)], [13, 11, 9]), pl_d, tex=t, tamp=.15)        # staff arm
        S.paint(S.ell(108, 108, 5.4, 5.4), pl, flat=True)
        S.paint(S.ell(92, 58, 14, 12), pl, tex=S.noise(.6, .6, 7), tamp=.2, bias=.03)                    # pauldrons
        S.paint(S.ell(48, 58, 14, 12), pl, tex=S.noise(.6, .6, 8), tamp=.2, bias=.03)
        S.line([(40, 52), (56, 52)], gold[4], 1); S.line([(84, 52), (100, 52)], gold[4], 1)
        S.paint(S.chain([(48, 62), (40, 84), (42, 104)], [13, 11, 9]), pl_d, tex=t, tamp=.15)          # shield arm
        S.paint(S.poly([(22, 66), (50, 62), (52, 120), (38, 150), (24, 124)], 2), pl, tex=t, tamp=.22, bias=-.04)   # tower shield
        S.paint(S.poly([(26, 72), (46, 69), (47, 118), (37, 140), (28, 120)], 1), pl_d, tex=S.noise(.6, 2, 9), tamp=.18, ol=False)
        S.paint(S.ell(37, 96, 7.5, 7.5), gold, tex=S.noise(.5, .5, 10), tamp=.15)
        S.paint(S.ell(37, 96, 3.5, 3.5), ramp("#143a40"), flat=True, ol=False, rim=False)
        S.glow(37, 96, 12, glow, .5, .1)
        S.paint(S.ell(68, 38, 13, 15), pl, tex=S.noise(.6, .6, 11), tamp=.2, bias=.04)                   # helm
        S.paint(S.poly([(58, 40), (80, 40), (80, 46), (58, 46)]), ramp("#04100f"), flat=True, ol=False, rim=False)
        S.px(63, 42, glow); S.px(64, 42, glow); S.px(73, 42, glow); S.px(74, 42, glow)
        S.paint(S.poly([(64, 24), (72, 24), (70, 6), (66, 6)]), gold, flat=True, bias=.05)                # crest
        S.line([(68, 26), (68, 56)], gold[3], 1)
        S.specks(S.a, [pl[5], gold[4]], 30, seed=7)
        for (bx, by) in ((50, 64), (96, 62), (60, 128), (84, 150)): S.paint(S.ell(bx, by, 2.2, 1.8), ramp("#b4c4bc"), flat=True, ol=False, rim=False)   # barnacles
    return S


ENEMIES = {"drowned_acolyte": acolyte, "brine_spitter": spitter, "tide_lurker": lurker, "reliquary_guard": guard}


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
