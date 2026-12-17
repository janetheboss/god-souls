"""Hub NPC + training-dummy sprites painted on the native pixel grid with pixel_paint (same recipe as the hero sprite).
Run: python tools/gen_npcs.py   -> art/npcs/<id>_0.png (idle) and <id>_1.png (player near)."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from pixel_paint import Sprite, ramp, hexc

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "npcs")
W, H = 120, 172
Z = 1.75   # pixel density: 210x301 native pixels per sprite


def bony_hand(S, x, y, bone, grip=False, k=1.45):
    """Skeletal hand built from shaded bone segments: palm, knuckles, jointed fingers, thumb. grip=True wraps them across a pole."""
    S.paint(S.poly([(x - 4.2 * k, y), (x + 4.2 * k, y), (x + 4.8 * k, y + 4.5 * k), (x, y + 6 * k), (x - 4.8 * k, y + 4.5 * k)], 1), bone, bias=-0.1, tex=S.noise(.6, .6, 4), tamp=0.12)
    for i in range(4):
        fx = x - 3.3 * k + i * 2.2 * k
        S.px(fx, y + 0.5, bone[5])                      # knuckle
        if grip:
            yy = y + 1.2 + i * 1.9 * k * .85
            S.paint(S.limb((x - 4.4 * k, yy), (x + 4.6 * k, yy + .3), 2.0, 2.0), bone, flat=True, bias=-0.05 - 0.04 * i, rim=False)
            S.px(x - 1 + i, yy, bone[0])
        else:
            a1 = (fx, y + 4.5 * k); a2 = (fx + .3, y + 9 * k); a3 = (fx + .9 * k, y + 13.5 * k)
            S.paint(S.limb(a1, a2, 2.1, 1.9), bone, flat=True, bias=-0.04 * i, rim=False)
            S.paint(S.limb(a2, a3, 1.9, 1.4), bone, flat=True, bias=-0.1 - 0.03 * i, rim=False)
            S.px(a2[0], a2[1], bone[5])
    t0 = (x - 4.4 * k, y + 2) if not grip else (x + 3 * k, y + 1); t1 = (x - 7.5 * k, y + 6 * k) if not grip else (x + 4.4 * k, y + 5 * k)
    S.paint(S.limb(t0, t1, 2.4, 1.8), bone, flat=True, bias=-0.02, rim=False)


def ferryman(near):
    S = Sprite(W, H, seed=3, zoom=Z)
    cloak = ramp("#3d5a66"); cloak_d = ramp("#1b2b33"); bone = ramp("#aebfb6"); leather = ramp("#5e3f27"); rope = ramp("#b09060"); wood = ramp("#5a4026"); iron = ramp("#3a3f48")
    kelp = ramp("#3f5a32"); shell = ramp("#cfc3a6"); gold = ramp("#d2a640")
    cyan = np.array([150, 242, 255.0]); cyan_d = np.array([40, 150, 190.0])
    cloth = S.noise(0.8, 4.5, 1) * 0.6 + S.noise(2, 2, 2) * 0.3
    fine = S.noise(0.7, 0.7, 12) * 0.5
    # billowing tail of the cloak, torn into strips
    tail = [(44, 56), (30, 70), (14, 96), (4, 128), (2, 152), (9, 146), (10, 160), (18, 150), (22, 164), (30, 154), (36, 166), (44, 158), (50, 150), (46, 110)]
    S.paint(S.poly(tail, 1), cloak_d, tex=cloth, tamp=0.16, bias=-0.15)
    for k in range(7): S.line([(40 - k * 4, 70 + k * 5), (26 - k * 3.4, 112 + k * 5), (12 - k * 1.2, 150 + (k % 2) * 4)], cloak_d[0], 1)
    back = [(40, 54), (33, 82), (28, 120), (24, 150), (28, 160), (31, 166), (38, 158), (44, 167), (52, 159), (58, 166), (66, 158), (73, 167), (80, 158), (87, 166), (93, 157), (98, 163), (101, 150), (96, 118), (89, 82), (80, 54)]
    S.paint(S.poly(back), cloak_d, tex=cloth, tamp=0.14, bias=-0.1)
    for bx in (44, 64):
        S.paint(S.poly([(bx, 157), (bx + 11, 157), (bx + 14, 166), (bx - 3, 166)]), leather, tex=cloth, tamp=0.1, bias=-0.1)
        S.line([(bx - 1, 164), (bx + 12, 164)], leather[4], 1)
    robe = [(44, 60), (40, 84), (35, 120), (31, 152), (34, 160), (39, 154), (45, 163), (51, 155), (58, 162), (65, 155), (72, 163), (78, 154), (84, 160), (88, 152), (84, 118), (80, 84), (76, 60)]
    S.paint(S.poly(robe), cloak, tex=cloth + fine, tamp=0.17)
    # many flowing folds, each a dark crease with a lit lip beside it
    for i in range(17):
        x0 = 38 + i * 2.75; y0 = 104 + (i * 5) % 9
        sway = (x0 - 60) * 0.5 + math.sin(i * 1.3) * 2
        S.line([(x0, y0), (x0 + sway * .35 + math.sin(i) * 1.5, (y0 + 156) / 2), (x0 + sway, 152 + (i * 3) % 6)], cloak[0], 1)
        if i % 2 == 0: S.line([(x0 + 1, y0 + 3), (x0 + sway * .35 + 1.6, (y0 + 156) / 2), (x0 + sway + 1, 148)], cloak[4], 1)
    for i in range(8):                                   # short secondary creases below the chest
        x0 = 44 + i * 4.2; S.line([(x0, 70 + (i * 7) % 11), (x0 + (x0 - 60) * .1, 92 + (i * 5) % 8)], cloak[1], 1)
    # wet, algae-stained hem: darken the bottom band and drip
    ys = np.arange(S.h)[:, None] / S.z; wet = np.clip((ys - 140) / 22.0, 0, 1)
    S.rgb[:] = np.where(S.a[..., None], S.rgb * (1 - 0.35 * wet[..., None]) + np.array([14, 30, 28]) * 0.35 * wet[..., None], S.rgb)
    for x in range(33, 90, 3): S.px(x, 156 + (x % 5 == 0) * 2, cloak[4])
    for (kx, ky) in ((38, 150), (52, 153), (66, 152), (80, 150), (47, 140), (74, 143)):
        S.line([(kx, ky), (kx + 1, ky + 4), (kx, ky + 7)], kelp[3], 1); S.px(kx, ky + 7, kelp[5])
    for (dx, dy) in ((40, 167), (62, 168), (84, 167)): S.px(dx, dy, cyan_d * 1.3)
    # fishing net slung across the chest, with cork floats
    for off in range(-5, 6, 2):
        S.line([(46, 62 + off * .5), (62, 80 + off * .5), (80, 106 + off * .5)], rope[1 + (off % 2)], 1)
    for t in range(0, 14):
        cxn = 47 + t * 2.4; cyn = 62 + t * 3.2
        S.line([(cxn - 3.5, cyn + 3), (cxn + 3.5, cyn - 3)], rope[0], 1)
    for (fx, fy) in ((50, 66), (62, 82), (73, 97)): S.paint(S.ell(fx, fy, 1.8, 1.8), shell, flat=True, ol=True, rim=False)
    # belt, knot, pouch, dagger, bone charms, key ring
    S.paint(S.poly([(38, 98), (60, 103), (82, 98), (82, 104), (60, 109), (38, 104)]), rope, tex=S.noise(3, 0.6, 4), tamp=0.25)
    for x in range(40, 82, 3): S.px(x, 101 + (1 if 52 < x < 68 else 0), rope[0])
    S.paint(S.limb((61, 106), (58, 128), 3, 2), rope, rim=False); S.paint(S.limb((64, 106), (68, 124), 3, 2), rope, rim=False)
    S.paint(S.poly([(69, 105), (80, 105), (81, 118), (75, 122), (69, 118)], 1), leather, tex=cloth, tamp=0.12)
    S.line([(70, 109), (80, 109)], leather[0], 1); S.paint(S.ell(75, 113, 1.6, 1.6), gold, flat=True, ol=False, rim=False)
    S.paint(S.poly([(46, 104), (49, 104), (50, 122), (48, 126), (46, 122)]), leather, flat=True, bias=-.05)      # dagger sheath
    S.paint(S.poly([(45, 103), (50, 103), (50, 106), (45, 106)]), iron, flat=True)
    for k, cx in enumerate((52, 55)):
        S.line([(cx, 106), (cx + 0.5, 112 + k * 3)], rope[1], 1, clip=False)
        S.paint(S.poly([(cx - 1.4, 112 + k * 3), (cx + 2, 112 + k * 3), (cx + 1.2, 118 + k * 3), (cx - .6, 118 + k * 3)]), bone, flat=True, rim=False)
    # shoulder mantle: ragged, with barnacles and kelp
    mantle = [(34, 62), (38, 53), (50, 47), (60, 46), (70, 47), (82, 53), (86, 62), (87, 70), (80, 66), (76, 73), (70, 67), (64, 74), (58, 67), (52, 74), (46, 67), (40, 73), (36, 68)]
    S.paint(S.poly(mantle, 1), cloak, tex=cloth + fine, tamp=0.16, bias=0.04)
    for x in (42, 48, 54, 66, 72, 78): S.line([(x, 54), (x + (x - 60) * .2, 70)], cloak[1], 1)
    for (bx, by) in ((38, 60), (41, 62), (78, 58), (82, 61), (75, 62)):
        S.paint(S.ell(bx, by, 2.1, 1.7), shell, flat=True, ol=True, rim=False); S.px(bx, by, shell[0])
    for k in range(4): S.line([(36 + k * 2, 66), (35 + k * 2, 74 + k * 2), (36 + k * 2, 80 + k * 3)], kelp[2 + k % 2], 1, clip=False)
    for k in range(3): S.line([(37 + k, 58 + k * 3), (48 + k, 64 + k * 3), (58 + k, 66 + k * 3)], rope[2 + (k % 2)], 1, clip=False)
    # open chest: dark tunic, ribs, a faint soul light
    S.paint(S.poly([(52, 58), (68, 58), (65, 70), (62, 84), (60, 90), (58, 84), (55, 70)], 1), cloak_d, flat=True, bias=-0.35, rim=False)
    for k in range(5):
        yy = 64 + k * 4.4; w_ = 6.5 - k * 0.6
        S.line([(60 - w_, yy + 2.4), (60 - w_ * .45, yy), (60, yy + 1)], bone[2 + (k % 2)], 1)
        S.line([(60 + w_, yy + 2.4), (60 + w_ * .45, yy), (60, yy + 1)], bone[1 + (k % 2)], 1)
    S.line([(60, 60), (60, 86)], bone[0], 1)
    S.glow(60, 74, 13, cyan, 0.55 if not near else 0.9, 0.4)
    # obol medallion on a chain
    S.line([(53, 56), (57, 66), (60, 70), (63, 66), (67, 56)], gold[2], 1, clip=False)
    S.paint(S.ell(60, 72.5, 3, 3), gold, flat=True, bias=0.05); S.px(59, 71, gold[5]); S.px(60, 74, gold[1])
    # left arm: bell sleeve, torn cuff, bony hand holding a rope coil
    S.paint(S.limb((41, 64), (36, 82), 10, 9), cloak, tex=cloth + fine, tamp=0.15, bias=-0.1)
    S.paint(S.poly([(31, 79), (41, 80), (43, 96), (40, 102), (36, 99), (33, 104), (28, 100), (26, 104), (24, 98)], 1), cloak, tex=cloth + fine, tamp=0.15, bias=-0.12)
    for x0, x1 in ((35, 33), (39, 37), (31, 28)): S.line([(x0, 82), ((x0 + x1) / 2, 92), (x1, 100)], cloak[0], 1)
    S.line([(37, 84), (36, 96)], cloak[4], 1); S.line([(33, 86), (30, 97)], cloak[4], 1)
    S.paint(S.poly([(27, 100), (40, 100), (38, 104), (33, 102), (29, 105)]), cloak_d, flat=True, bias=-.3, rim=False)
    bony_hand(S, 33.5, 101, bone)
    S.line([(30, 114), (30, 119)], rope[1], 1, clip=False)
    S.paint(S.ell(33, 122, 8, 5), rope, flat=True); S.paint(S.ell(33, 122, 4.5, 2.4), cloak_d, flat=True, rim=False)
    S.paint(S.ell(33, 120, 6.5, 3.7), rope, flat=True, ol=False, rim=False, bias=-.1) if False else None
    # boat pole: carved notches, cloth charms
    S.paint(S.limb((90, 22), (92, 168), 4, 4), wood, tex=S.noise(0.6, 5, 7), tamp=0.25)
    for y in range(40, 160, 9): S.line([(89, y), (93, y + 1)], wood[0], 1)
    for y in (66, 70, 128): S.line([(89, y), (93, y)], rope[2], 1)
    for k, (cy, col) in enumerate(((52, "#6a2030"), (60, "#2b4a52"))):
        S.line([(92, cy), (96 + k, cy + 5), (95, cy + 10)], ramp(col)[3], 1, clip=False)
    # right arm gripping the pole
    S.paint(S.limb((79, 64), (86, 80), 10, 9), cloak, tex=cloth + fine, tamp=0.15, bias=-0.1)
    S.paint(S.poly([(81, 78), (92, 79), (95, 96), (92, 102), (88, 99), (85, 104), (81, 99), (79, 92)], 1), cloak, tex=cloth + fine, tamp=0.15, bias=-0.12)
    for x0, x1 in ((84, 83), (88, 88), (91, 92)): S.line([(x0, 81), ((x0 + x1) / 2, 91), (x1, 99)], cloak[0], 1)
    S.line([(86, 83), (85, 95)], cloak[4], 1)
    S.paint(S.poly([(81, 100), (94, 100), (92, 104), (87, 102), (83, 105)]), cloak_d, flat=True, bias=-.3, rim=False)
    bony_hand(S, 90.5, 101, bone, grip=True, k=1.2)
    # hood with drape folds and a lighter frayed rim
    hood = [(46, 54), (41, 42), (43, 29), (49, 18), (57, 10), (63, 8), (68, 13), (73, 23), (76, 36), (75, 48), (72, 55), (66, 49), (60, 52), (54, 49)]
    S.paint(S.poly(hood, 2), cloak, tex=cloth + fine, tamp=0.12)
    for pts in ([(50, 24), (47, 40), (50, 52)], [(70, 22), (73, 38), (71, 50)], [(54, 16), (48, 30), (46, 44)], [(66, 14), (72, 28), (74, 42)]):
        S.line(pts, cloak[1], 1)
    S.line([(57, 12), (52, 22), (50, 32)], cloak[5], 1); S.line([(62, 9), (66, 12), (70, 18)], cloak[4], 1)
    for x in range(44, 52, 2): S.px(x, 50 + (x % 4) // 2, cloak[4])
    opening = S.ell(59, 38, 10.5, 14)
    S.paint(opening, ramp("#0b1418"), flat=True, ol=False, rim=False, bias=-0.3)
    S.paint(opening & ~S.ell(59, 38, 8.5, 12), ramp("#17353d"), flat=True, ol=False, rim=False, bias=-0.1)     # lit hood lining
    skull = S.ell(59, 33, 7.5, 8.5) | S.poly([(53, 38), (54, 46), (59, 50), (64, 46), (65, 38)])
    S.paint(skull & opening, bone, tex=S.noise(1, 1, 9), tamp=0.14, bias=-0.2, ol=False, rim=False)
    S.line([(56, 27), (58, 31), (57, 34)], bone[0], 1); S.line([(63, 26), (61, 29)], bone[0], 1)               # cracks
    S.line([(53, 31), (65, 31)], bone[1], 1)                                                                     # brow ridge
    S.paint((S.ell(54.2, 43, 2.6, 4) | S.ell(64.8, 43, 2.6, 4)) & skull & opening, bone, flat=True, bias=-0.5, ol=False, rim=False)   # hollow cheeks
    S.paint(S.poly([(59, 36.5), (56.8, 41.5), (61.2, 41.5)]), ramp("#05090c"), flat=True, ol=False, rim=False, bias=-0.4)           # nasal cavity
    S.paint(S.ell(55.8, 35, 2.5, 2.7) | S.ell(62.8, 35, 2.5, 2.7), ramp("#05090c"), flat=True, ol=False, rim=False, bias=-0.4)
    ec = cyan if near else cyan * 0.85
    for ex in (55, 62):
        for dx in (0, 1):
            for dy in (0, 1): S.px(ex + dx, 34 + dy, ec)
        S.px(ex, 33, cyan_d); S.px(ex + 1, 32, cyan_d * 0.8)
    S.line([(56, 41), (57, 44)], bone[1], 1); S.line([(63, 41), (62, 44)], bone[1], 1)
    for tx in range(55, 64): S.px(tx, 46, bone[4] if tx % 2 == 0 else bone[0]); S.px(tx, 47, bone[1] if tx % 2 else bone[3])
    S.line([(55, 45), (63, 45)], bone[2], 1)
    S.glow(55.5, 34.5, 7, cyan, 0.9 if near else 0.55, 0.2); S.glow(62.5, 34.5, 7, cyan, 0.9 if near else 0.55, 0.2)
    # lantern: hook, chain, cage, flame, reflections
    S.paint(S.poly([(88, 18), (94, 12), (101, 13), (103, 19), (101, 20), (99, 16), (95, 16), (91, 21)]), iron, ol=True)
    S.line([(97, 17), (97, 23)], iron[3], 1)
    cage = [(92, 24), (103, 24), (105, 30), (105, 42), (103, 47), (92, 47), (90, 42), (90, 30)]
    S.paint(S.poly(cage, 1), iron, flat=True, bias=-0.05)
    flame = S.ell(97.5, 36, 4.2 if not near else 5, 7 if not near else 8)
    S.paint(flame, [cyan_d * 0.7, cyan_d, cyan * 0.8, cyan, np.array([235, 255, 255.0]), np.array([255, 255, 255.0])], sig=2.5, ol=False, rim=False, bias=0.15)
    for x in (93, 97, 102): S.line([(x, 25), (x, 46)], iron[1], 1)
    S.line([(91, 24), (104, 24)], iron[4], 1); S.line([(92, 47), (103, 47)], iron[1], 1)
    S.px(94, 28, np.array([255, 255, 255.0])); S.px(94, 29, cyan)
    S.glow(97.5, 36, 30 if near else 24, cyan, 1.0 if near else 0.8, 0.35)
    if near:
        for (mx, my) in ((86, 22), (108, 30), (84, 40), (107, 50), (92, 8), (50, 22), (68, 24)): S.px(mx, my, cyan)
    return S


def keeper(near):
    S = Sprite(W, H, seed=5, zoom=Z)
    wine = ramp("#74273d"); wine_d = ramp("#2c1020"); gold = ramp("#d9a63c"); skin = ramp("#8f7c99"); ivory = ramp("#d8cfb6"); ink = ramp("#221a2a"); paper = ramp("#d9c99a")
    glow_c = np.array([255, 214, 110.0])
    cloth = S.noise(0.8, 4.5, 1) * 0.6 + S.noise(2, 2, 2) * 0.3
    # long tailcoat behind
    back = [(40, 58), (34, 96), (28, 140), (25, 165), (34, 160), (40, 167), (48, 160), (56, 167), (64, 160), (72, 167), (80, 160), (88, 166), (94, 162), (92, 140), (86, 96), (80, 58)]
    S.paint(S.poly(back), wine_d, tex=cloth, tamp=0.14, bias=-0.1)
    for bx in (42, 63):
        S.paint(S.poly([(bx, 158), (bx + 12, 158), (bx + 15, 167), (bx - 3, 167)]), ink, tex=cloth, tamp=0.1)
        S.line([(bx + 1, 163), (bx + 12, 163)], ink[4], 1)
    # coat panels + waistcoat
    lp = [(42, 62), (38, 100), (33, 150), (39, 160), (52, 163), (55, 122), (57, 70)]
    rp = [(78, 62), (82, 100), (87, 150), (81, 160), (68, 163), (65, 122), (63, 70)]
    S.paint(S.poly(lp, 1), wine, tex=cloth, tamp=0.17)
    S.paint(S.poly(rp, 1), wine, tex=cloth, tamp=0.17)
    S.paint(S.poly([(55, 66), (65, 66), (65, 120), (60, 164), (55, 120)]), ink, tex=cloth, tamp=0.1, rim=False)
    for k in range(5):
        S.px(60, 78 + k * 8, gold[4]); S.px(60, 79 + k * 8, gold[2])
    for i, x0 in enumerate((40, 45, 50, 70, 75, 81)):
        x1 = x0 + (x0 - 60) * 0.18
        S.line([(x0, 108), (x1, 135), (x1 - 1, 158 - (i % 2) * 2)], wine[0], 1)
        S.line([(x0 + 1, 110), (x1 + 1, 135)], wine[4], 1)
    for pts in ([(42, 63), (38, 100), (33, 150), (39, 160), (52, 163)], [(78, 63), (82, 100), (87, 150), (81, 160), (68, 163)]):
        S.line(pts, gold[3], 1)
    for x in range(36, 86, 2): S.px(x, 160 + (x % 4 == 0) * 2 - (x // 20 % 2), gold[2])
    inside = S.poly(lp, 1) | S.poly(rp, 1)
    def dot(x, y, c):
        xi, yi = int(x * S.z), int(y * S.z)
        if 0 <= yi < S.h and 0 <= xi < S.w and inside[yi, xi]: S.px(x, y, c)
    for row, y in enumerate(range(80, 156, 5)):               # brocade: gold diamonds on the coat skirts
        for x in range(36 + (row % 2) * 3, 86, 6):
            if 54 < x < 66: continue
            dot(x, y, gold[1]); dot(x - 1, y + 1, wine[0]); dot(x + 1, y + 1, wine[0]); dot(x, y + 2, gold[1]); dot(x, y + 1, gold[3] if row % 3 == 0 else wine[4])
    for sd in (-1, 1):                                          # lapels with piping, double-breasted buttons
        S.paint(S.poly([(60 + sd * 4, 66), (60 + sd * 12, 74), (60 + sd * 7, 104), (60 + sd * 4.5, 104)]), wine_d, flat=True, bias=-.1, rim=False)
        S.line([(60 + sd * 4, 66), (60 + sd * 12, 74), (60 + sd * 7, 104)], gold[3], 1)
        for k in range(5): S.paint(S.ell(60 + sd * 8.5, 80 + k * 5.2, 1.5, 1.5), gold, flat=True, ol=False, rim=False)
    for i in range(14):
        x0 = 37 + i * 3.5; sway = (x0 - 60) * 0.22
        if 53 < x0 < 67: continue
        S.line([(x0, 118), (x0 + sway * .5, 138), (x0 + sway, 158)], wine[0], 1)
    # belt with buckle and coin purse chain
    S.paint(S.poly([(38, 106), (60, 110), (82, 106), (82, 111), (60, 115), (38, 111)]), ink, tex=S.noise(3, 0.6, 4), tamp=0.1)
    S.paint(S.poly([(55, 108), (65, 108), (65, 116), (55, 116)], 1), gold, flat=True)
    S.px(60, 112, ink[1]); S.px(59, 112, ink[1])
    S.line([(70, 113), (74, 124), (72, 132)], gold[3], 1, clip=False)
    S.paint(S.ell(72, 136, 5, 5), ink, tex=cloth, tamp=0.1)
    S.px(72, 134, gold[4]); S.px(71, 135, gold[3])
    S.line([(46, 112), (45, 124)], gold[3], 1, clip=False)
    for k in range(5): S.line([(45, 124), (43 + k * 1.2, 132 + (k % 2))], gold[2 + k % 2], 1, clip=False)
    S.paint(S.ell(45, 124, 1.8, 1.8), gold, flat=True, ol=False, rim=False)
    # high collar, cravat
    S.paint(S.poly([(46, 60), (43, 38), (50, 45), (56, 51), (64, 51), (70, 45), (77, 38), (74, 60), (60, 66)], 1), wine, tex=cloth, tamp=0.12)
    S.paint(S.poly([(56, 58), (64, 58), (62, 72), (60, 76), (58, 72)]), ivory, flat=True, bias=-0.1)
    S.px(60, 66, gold[5]); S.px(60, 67, gold[3])
    S.line([(58, 60), (60, 64)], ivory[1], 1)
    # epaulettes
    for ex, sd in ((38, -1), (82, 1)):
        S.paint(S.ell(ex, 62, 8, 4), gold, tex=S.noise(0.6, 0.6, 5), tamp=0.2)
        for k in range(5): S.line([(ex - 6 + k * 3, 64), (ex - 6 + k * 3 + sd, 70 + (k % 2))], gold[2], 1, clip=False)
    # left arm (hangs, flips a coin)
    S.paint(S.limb((40, 64), (35, 80), 11, 9), wine, tex=cloth, tamp=0.15, bias=-0.06)
    S.paint(S.limb((35, 80), (34, 92), 9.5, 8), wine, tex=cloth, tamp=0.15, bias=-0.1)
    for (a_, b_) in (((31, 76), (36, 80)), ((32, 79), (37, 83)), ((33, 82), (37, 85))): S.line([a_, b_], wine[0], 1)
    S.line([(38, 68), (35, 88)], wine[4], 1)
    S.paint(S.poly([(28, 89), (40, 89), (39, 95), (29, 95)]), gold, flat=True, bias=-0.05)
    bony_hand(S, 34.5, 96, skin, k=1.15)
    for fx in (31, 33.5, 36, 38.5): S.px(fx, 108.5, ink[1])
    coin_y = 92 if near else 100
    S.paint(S.ell(34, coin_y - 6, 4.5, 4.5), gold, flat=True, bias=0.05)
    S.px(33, coin_y - 8, gold[5]); S.px(35, coin_y - 4, gold[1])
    S.glow(34, coin_y - 6, 12 if near else 8, glow_c, 0.9, 0.3)
    # right arm holding the ledger
    S.paint(S.limb((80, 63), (88, 80), 11, 9), wine, tex=cloth, tamp=0.15, bias=-0.06)
    S.paint(S.limb((88, 80), (86, 94), 9.5, 8), wine, tex=cloth, tamp=0.15, bias=-0.1)
    for (a_, b_) in (((83, 76), (89, 79)), ((84, 79), (90, 82)), ((85, 82), (89, 85))): S.line([a_, b_], wine[0], 1)
    S.line([(84, 68), (87, 88)], wine[4], 1)
    S.paint(S.poly([(80, 92), (92, 92), (91, 98), (81, 98)]), gold, flat=True, bias=-0.05)
    book = [(72, 96), (84, 93), (97, 96), (97, 117), (84, 115), (72, 117)]
    S.paint(S.poly(book), wine_d, flat=True, rim=False)
    S.paint(S.poly([(74, 97), (84, 95), (84, 114), (74, 115)]), paper, tex=S.noise(2, 0.5, 3), tamp=0.12, bias=0.02, ol=False, rim=False)
    S.paint(S.poly([(85, 95), (95, 97), (95, 115), (85, 114)]), paper, tex=S.noise(2, 0.5, 6), tamp=0.12, bias=-0.04, ol=False, rim=False)
    for k in range(6):
        S.line([(76, 99 + k * 2.6), (83, 98 + k * 2.6)], gold[1], 1); S.line([(87, 98 + k * 2.6), (94, 99 + k * 2.6)], gold[1], 1)
    S.line([(84, 95), (84, 115)], wine_d[0], 1)
    S.line([(80, 115), (79, 124), (80, 128)], red_r[3] if False else wine[4], 1, clip=False)
    for (cx_, cy_) in ((73, 97), (96, 97), (73, 116), (96, 116)): S.px(cx_, cy_, gold[5])
    S.paint(S.poly([(80, 112), (91, 112), (92, 118), (81, 119)], 1), skin, bias=-0.05)
    S.glow(84, 100, 22 if near else 16, glow_c, 0.9, 0.3)
    for (mx, my) in (((80, 80), (90, 76), (76, 88), (95, 84)) if near else ((82, 82), (92, 80))): S.px(mx, my, glow_c)
    # horns, ears, head
    with S.xf((60, 57), 1.2, (0, 6.5)):
        for sd in (-1, 1):
            cx = 60
            S.paint(S.limb((cx + sd * 6, 20), (cx + sd * 14, 11), 6, 5), ivory, tex=S.noise(0.5, 3, 8), tamp=0.15)
            S.paint(S.limb((cx + sd * 14, 11), (cx + sd * 22, 14), 5, 3.5), ivory, tex=S.noise(0.5, 3, 8), tamp=0.15)
            S.paint(S.limb((cx + sd * 22, 14), (cx + sd * 24, 24), 3.5, 1.2), ivory, tex=S.noise(0.5, 3, 8), tamp=0.15)
            S.paint(S.poly([(cx + sd * 7, 30), (cx + sd * 13, 25), (cx + sd * 9, 36)]), skin, bias=-0.12)
        S.paint(S.poly([(55.5, 44), (64.5, 44), (64, 57), (56, 57)]), skin, bias=-0.12, rim=False)
        S.paint(S.poly([(51.5, 26), (53.5, 42), (60, 52), (66.5, 42), (68.5, 26), (63, 20), (57, 20)], 1), skin, tex=S.noise(1, 1, 2), tamp=0.1, sig=3)
        S.paint(S.poly([(52, 30), (51, 19), (56, 12), (64, 12), (69, 19), (68, 30), (66, 22), (60, 19), (54, 24)], 1), ink, tex=S.noise(0.5, 3, 10), tamp=0.2)
        for k in range(4): S.line([(54 + k * 3, 14 + k % 2), (52 + k * 4, 22)], ink[4], 1)
        S.paint(S.poly([(58, 47), (62, 47), (61, 52), (60, 55), (59, 52)]), ink, flat=True, ol=False, rim=False)
        S.line([(56, 31), (59, 32)], ink[0], 1); S.line([(61, 32), (64, 31)], ink[0], 1)
        for ex in (56, 61):
            for dx in (0, 1):
                S.px(ex + dx, 34, glow_c); S.px(ex + dx, 35, glow_c * 0.8)
        S.glow(58, 34, 6, glow_c, 0.7 if near else 0.45, 0.15); S.glow(63, 34, 6, glow_c, 0.7 if near else 0.45, 0.15)
        S.px(60, 38, skin[1]); S.px(60, 39, skin[0]); S.line([(58, 44), (62, 44)], ink[1], 1, clip=True)
        S.line([(54, 36), (55, 41)], skin[4], 1)
        ring = S.ell(63, 34, 4.5, 4.5) & ~S.ell(63, 34, 3.2, 3.2)
        S.draw(ring, gold[4])
        S.line([(66, 38), (69, 52), (66, 66)], gold[3], 1, clip=False)
        for sd in (-1, 1):
            for k in range(4):                                       # horn growth ridges
                t = (k + 1) / 5.0
                hx_ = 60 + sd * (6 + t * 16); hy_ = 20 - 9 * math.sin(t * 2.4) + t * 4
                S.line([(hx_ - sd * 1.2, hy_ - 2.6), (hx_ + sd * 0.8, hy_ + 2.6)], ivory[1], 1)
            for o in (0, 1.6): S.line([(60 + sd * (9 + o * .3) - 1.5, 12.2 + o), (60 + sd * (9 + o * .3) + 1.5, 17.8 + o)], gold[4], 1)   # gold horn bands
            S.px(60 + sd * 7.4, 33, gold[5]); S.px(60 + sd * 7.4, 35, gold[3])                         # ear studs
        for k in range(7): S.line([(53 + k * 2.2, 13 + (k % 2)), (51 + k * 2.7, 24 + (k % 3))], ink[3 + k % 2], 1)   # hair strands
        S.px(58, 38, skin[0]); S.px(62, 38, skin[0])                 # nostrils
        S.line([(56, 41), (57, 44)], skin[1], 1); S.line([(64, 41), (63, 44)], skin[1], 1)           # cheek creases
        S.line([(57, 31), (59, 29)], ink[0], 1); S.line([(61, 30), (64, 29)], ink[0], 1)             # brows
        S.px(58, 44, ivory[5]); S.px(62, 44, ivory[5])                                                # fangs
        for k in range(3): S.line([(59 + (k - 1) * 1.2, 50), (59 + (k - 1) * 2, 55)], ink[3], 1)       # goatee strands
        for ex in (55.5, 61.5):                                  # eyes last so nothing paints over them
            S.paint(S.poly([(ex - 1.2, 34.8), (ex + 1.5, 33.2), (ex + 3.2, 34.4), (ex + 1.4, 35.9)]), ink, flat=True, bias=-.3, ol=False, rim=False)
            for dx in (0.6, 1.6, 2.4): S.px(ex + dx, 34.4, glow_c)
            S.px(ex + 1.6, 34.9, np.array([255, 245, 200.0]))
        S.glow(57.5, 34.4, 6, glow_c, 0.8 if near else 0.55, 0.25); S.glow(63.5, 34.4, 6, glow_c, 0.8 if near else 0.55, 0.25)
    # floating coins
    for (cx_, cy_) in ((102, 70), (14, 80), (100, 130)) if not near else ((102, 66), (12, 76), (104, 124), (18, 130), (96, 40)):
        S.paint(S.ell(cx_, cy_, 4, 4), gold, flat=True, bias=0.05)
        S.px(cx_ - 1, cy_ - 2, gold[5]); S.glow(cx_, cy_, 8, glow_c, 0.7, 0.2)
    return S


def dummy(hurt):
    S = Sprite(W, H, seed=9, zoom=Z)
    tl = 4 if hurt else 0                                  # whole upper body rocks when struck
    wood = ramp("#6b4a2a"); stone = ramp("#6e6a62"); burlap = ramp("#a88c5a"); straw = ramp("#d2b45a"); rope = ramp("#b39666"); red = ramp("#a52b2b"); cream = ramp("#dccaa0"); iron = ramp("#4a4e58")
    grain = S.noise(0.6, 6, 1) * 0.7 + S.noise(1.5, 3, 2) * 0.3
    cloth = S.noise(0.9, 0.9, 3) * 0.5 + S.noise(2.5, 2.5, 4) * 0.4
    for (cx, cy, rx, ry) in ((42, 162, 15, 6), (78, 162, 15, 6), (60, 158, 13, 7), (30, 164, 6, 3), (92, 164, 7, 3)):
        S.paint(S.poly([(cx - rx, cy + 1), (cx - rx * 0.7, cy - ry), (cx + rx * 0.3, cy - ry - 1), (cx + rx, cy - 1), (cx + rx * 0.8, cy + ry * 0.6), (cx - rx * 0.4, cy + ry * 0.7)]), stone, tex=S.noise(1, 1, int(cx)), tamp=0.22)
    S.paint(S.limb((60, 160), (60 + tl * 0.3, 70), 12, 10), wood, tex=grain, tamp=0.3)
    for (x, y0, y1) in ((57, 90, 112), (63, 120, 148), (59, 76, 86)):
        S.line([(x + tl * 0.1, y0), (x + 1 + tl * 0.1, (y0 + y1) / 2), (x, y1)], wood[0], 1)
    S.paint(S.limb((26 + tl, 73), (94 + tl, 73), 8, 8), wood, tex=S.noise(5, 0.6, 5), tamp=0.3)
    for ex in (26 + tl, 94 + tl): S.paint(S.ell(ex, 73, 3, 4.5), wood, tex=grain, tamp=0.2)
    for k in range(4):
        S.line([(54 + tl * 0.3, 69 + k * 2), (66 + tl * 0.3, 76 - k * 0.5)], rope[1 + (k % 3)], 1, clip=False)
    for sd, hx in ((-1, 25 + tl), (1, 95 + tl)):
        for k in range(9):
            a = (k - 4) * 0.28
            S.line([(hx, 76), (hx + sd * 4 + math.sin(a) * 7 * sd, 76 + 11 + math.cos(a) * 3 + (k % 3))], straw[2 + (k % 3)], 1, clip=False)
        S.line([(hx - 3, 77), (hx + 3, 77)], rope[2], 1, clip=False)
    # burlap torso, seam, patch, spilled straw
    body = [(44 + tl * .4, 66), (76 + tl * .4, 66), (80 + tl * .2, 92), (75, 113), (60, 119), (45, 113), (40 + tl * .2, 92)]
    S.paint(S.poly(body, 2), burlap, tex=cloth, tamp=0.2)
    for y in range(70, 114, 3): S.px(60 + tl * .3, y, burlap[0]); S.px(61 + tl * .3, y + 1, burlap[4])
    S.paint(S.poly([(46, 96), (55, 95), (56, 104), (47, 105)]), burlap, tex=cloth, tamp=0.1, bias=-0.15, rim=False)
    S.line([(46, 96), (55, 95), (56, 104), (47, 105), (46, 96)], rope[1], 1)
    for k in range(12):
        x = 47 + k * 2.2; S.line([(x, 113), (x + math.sin(k * 1.7) * 4, 120 + (k % 3) * 2)], straw[1 + (k % 4)], 1, clip=False)
    for (sx, sy, sd) in ((42, 70, -1), (78, 70, 1), (44, 100, -1), (76, 104, 1)):
        for k in range(4): S.line([(sx, sy), (sx + sd * (4 + k * 2), sy - 3 + k * 2)], straw[2 + (k % 3)], 1, clip=False)
    # painted target plate, nicked and pierced
    cx, cy = 60 + tl * .3, 88
    S.paint(S.ell(cx, cy, 15, 15), wood, tex=grain, tamp=0.15)
    for r, pal in ((13, cream), (10.5, red), (8, cream), (5.5, red), (3, cream)):
        S.paint(S.ell(cx, cy, r, r), pal, ol=False, rim=False, sig=2, dith=0.4)
    S.paint(S.ell(cx, cy, 1.5, 1.5), red, flat=True, ol=False, rim=False)
    for (a, b) in (((54, 80), (59, 86)), ((66, 92), (71, 97)), ((52, 94), (56, 91))): S.line([a, b], wood[0], 1)
    S.line([(70 + tl * .3, 80), (63 + tl * .3, 86)], wood[3], 1, clip=False)
    S.line([(72 + tl * .3, 78), (70 + tl * .3, 80)], red[3], 1, clip=False); S.px(73 + tl * .3, 79, cream[4])
    # sack head, neck tie, stitched face, straw tuft
    hx, hy = 60 + tl * .6, 50
    for k in range(9): S.line([(hx - 4 + k, 41), (hx - 9 + k * 2.2, 32 - (k % 3) * 2)], straw[2 + (k % 3)], 1, clip=False)
    S.paint(S.ell(hx, hy, 12, 13), burlap, tex=cloth, tamp=0.2)
    S.paint(S.poly([(hx - 5, 38), (hx + 5, 38), (hx + 3, 42), (hx - 3, 42)]), rope, tex=cloth, tamp=0.1)
    S.paint(S.poly([(hx - 9, 62), (hx + 9, 62), (hx + 8, 66), (hx - 8, 66)]), rope, tex=S.noise(3, .5, 8), tamp=0.25)
    for ex in (hx - 5, hx + 5):
        S.line([(ex - 2, 47), (ex + 2, 52)], burlap[0], 1); S.line([(ex + 2, 47), (ex - 2, 52)], burlap[0], 1)
        S.px(ex, 49, red[2])
    for k in range(7): S.px(hx - 6 + k * 2, 58 + (k % 2), burlap[0]); S.px(hx - 5 + k * 2, 58 + ((k + 1) % 2), burlap[0])
    S.line([(hx - 12, 52), (hx - 9, 54)], burlap[0], 1)
    # battle damage + extra craft: sword gashes, stuffed-in rags, rope whipping, dried blood, bolts, moss on the stones
    for (a, b) in (((46, 72), (52, 80)), ((70, 70), (76, 78)), ((44, 104), (52, 110)), ((66, 106), (73, 100))):
        S.line([a, b], burlap[0], 1); S.line([(a[0] + 1, a[1]), (b[0] + 1, b[1])], burlap[5], 1)
    for k in range(5): S.line([(hx - 7, 38 + k * 3), (hx + 7, 36 + k * 3)], burlap[1], 1)                  # head sack weave
    for y in range(68, 112, 4): S.line([(43 + (y % 3), y), (47 + (y % 3), y)], burlap[1], 1)
    for (bx, by) in ((49, 75), (71, 75), (49, 101), (71, 101)): S.paint(S.ell(bx, by, 1.6, 1.6), iron, flat=True, ol=True, rim=False); S.px(bx - 0.4, by - 0.4, iron[5])
    for (a, b) in (((74, 100), (76, 108)), ((51, 108), (52, 114))): S.line([a, b], red[1], 1, clip=False)    # old blood
    for (mx, my) in ((36, 162), (48, 163), (70, 160), (84, 163), (56, 156)): S.px(mx, my, ramp("#4f6a3a")[3]); S.px(mx + 1, my, ramp("#4f6a3a")[2])
    for k in range(6): S.line([(18 + k * 14, 168), (21 + k * 14, 166 - (k % 2))], straw[2], 1, clip=False)      # loose straw on the ground
    S.paint(S.poly([(56, 112), (64, 112), (66, 119), (54, 119)], 1), wood, flat=True, bias=-0.1)               # bracket under the torso
    return S


NPCS = {"ferryman": ferryman, "keeper": keeper, "dummy": dummy}


def bake(only=None):
    os.makedirs(OUT, exist_ok=True)
    for nid, fn in NPCS.items():
        if only and nid not in only: continue
        for i, near in enumerate((False, True)):
            im = fn(near).finish(2)
            im.save(os.path.join(OUT, f"{nid}_{i}.png"))
            print(nid, i, im.size)


if __name__ == "__main__":
    bake(sys.argv[1:] or None)
