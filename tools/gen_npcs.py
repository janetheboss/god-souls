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


def glove_hand(S, x, y, pal, k=1.0, grip=False):
    """Gloved human fist: knuckle block + finger lines."""
    S.paint(S.ell(x, y, 5.2 * k, 5 * k), pal, tex=S.noise(.6, .6, 5), tamp=0.12, bias=-0.05)
    for i in range(4):
        if grip: S.line([(x - 5 * k, y - 3 * k + i * 2.1 * k), (x + 5 * k, y - 3 * k + i * 2.1 * k)], pal[0], 1)
        else: S.line([(x - 3.6 * k + i * 2.4 * k, y + 1.5 * k), (x - 3.6 * k + i * 2.4 * k + .3, y + 5 * k)], pal[0], 1)
    S.px(x - 3 * k, y - 3 * k, pal[5])


def ferryman(near):
    """Old human boatman: sodden wide hat, grey beard, oilskin coat, red scarf, oar and a ghost-lantern."""
    S = Sprite(W, H, seed=3, zoom=Z)
    coat = ramp("#34505a"); coat_d = ramp("#1b2c32"); skin = ramp("#b88e6c"); beard = ramp("#d2cdbf"); leather = ramp("#5b3a22")
    hat = ramp("#40382a"); scarf = ramp("#9a2230"); brass = ramp("#cf9d3c"); wood = ramp("#5e4328"); rope = ramp("#b39666"); iron = ramp("#3a3f48"); shirt = ramp("#bdb08e")
    cyan = np.array([150, 242, 255.0]); cyan_d = np.array([40, 150, 190.0])
    cloth = S.noise(0.8, 4, 1) * 0.6 + S.noise(2, 2, 2) * 0.3; fine = S.noise(0.7, 0.7, 12) * 0.5
    # legs and tall wet boots
    S.paint(S.poly([(42, 100), (37, 150), (46, 154), (60, 150), (74, 154), (83, 150), (79, 100)]), coat_d, tex=cloth, tamp=0.14, bias=-0.15)
    for lx in (46, 66):
        S.paint(S.limb((lx + 4, 144), (lx + 4, 158), 12, 11), coat_d, tex=cloth, tamp=0.1)
        S.paint(S.poly([(lx - 2, 152), (lx + 11, 152), (lx + 12, 160), (lx + 16, 166), (lx + 15, 169), (lx - 5, 169), (lx - 4, 160)], 1), leather, tex=S.noise(1, 1, lx), tamp=0.2)
        for k in range(3): S.line([(lx - 2, 154 + k * 2.2), (lx + 11, 153.5 + k * 2.2)], leather[0], 1)
        S.line([(lx + 8, 152), (lx + 9, 166)], leather[5], 1)
        S.paint(S.poly([(lx - 3, 152), (lx + 12, 152), (lx + 12, 155), (lx - 3, 155)]), leather, flat=True, bias=-0.2, rim=False)
        S.px(lx + 4, 154, brass[4])
    # oar planted by the right foot: shaft + wet blade with plank seams and barnacles
    S.paint(S.limb((89, 12), (90, 140), 3.6, 3.6), wood, tex=S.noise(0.6, 5, 7), tamp=0.25)
    S.paint(S.poly([(84, 128), (96, 128), (99, 146), (98, 168), (82, 168), (81, 146)], 1), wood, tex=S.noise(0.6, 4, 8), tamp=0.3)
    for x in (86, 90, 94): S.line([(x, 130), (x + (x - 90) * .3, 166)], wood[0], 1)
    for (bx, by) in ((85, 160), (95, 156), (90, 164)): S.paint(S.ell(bx, by, 1.6, 1.3), ramp("#cfc3a6"), flat=True, rim=False)
    # coat body, turned-up collar, shirt opening
    body = [(41, 58), (47, 51), (60, 49), (73, 51), (79, 58), (83, 80), (84, 110), (87, 148), (79, 153), (70, 148), (60, 153), (50, 148), (41, 153), (34, 148), (37, 110), (38, 80)]
    S.paint(S.poly(body, 1), coat, tex=cloth + fine, tamp=0.17)
    for i in range(12):
        x0 = 38 + i * 4; sw = (x0 - 60) * 0.2
        S.line([(x0, 108), (x0 + sw * .5, 130), (x0 + sw, 150)], coat[0], 1)
        if i % 2: S.line([(x0 + 1, 112), (x0 + sw * .5 + 1, 130)], coat[4], 1)
    for i in range(6): S.line([(44 + i * 6, 62 + i % 2 * 2), (44 + i * 6 + (i - 3), 80 + i % 3 * 2)], coat[1], 1)
    S.line([(42, 58), (48, 52), (60, 50), (72, 52), (78, 58)], coat[5], 1)       # wet sheen along the shoulders
    S.paint(S.poly([(54, 54), (66, 54), (63, 82), (60, 98), (57, 82)], 1), shirt, tex=cloth, tamp=0.15, bias=-0.15)
    S.paint(S.poly([(48, 52), (56, 54), (58, 76), (52, 80), (46, 62)], 1), coat_d, tex=cloth, tamp=0.12, bias=-0.1)
    S.paint(S.poly([(72, 52), (64, 54), (62, 76), (68, 80), (74, 62)], 1), coat_d, tex=cloth, tamp=0.12, bias=-0.1)
    for k in range(5): S.paint(S.ell(70, 84 + k * 5.5, 1.5, 1.5), brass, flat=True, ol=False, rim=False)
    # rope bandolier with knots + patched shoulder
    S.paint(S.limb((43, 60), (79, 100), 3.2, 3.2), rope, tex=S.noise(3, .5, 4), tamp=0.25)
    for t in (.15, .4, .65, .88): S.paint(S.ell(43 + 36 * t, 60 + 40 * t, 2.4, 2.4), rope, flat=True, bias=-.1)
    S.paint(S.poly([(66, 62), (75, 61), (76, 70), (68, 72)], 1), coat, tex=cloth, tamp=0.1, bias=0.12, rim=False)
    S.line([(66, 62), (75, 61), (76, 70), (68, 72), (66, 62)], rope[3], 1)
    # belt, buckle, knife, hooks, rope coil, pouch
    S.paint(S.poly([(37, 104), (60, 109), (84, 104), (84, 111), (60, 116), (37, 111)]), leather, tex=S.noise(3, .5, 3), tamp=0.2)
    S.paint(S.ell(60, 111.5, 5, 4.3), brass, flat=True, bias=.05); S.paint(S.ell(60, 111.5, 2.2, 1.6), leather, flat=True, ol=False, rim=False)
    S.paint(S.poly([(43, 108), (47, 109), (48, 130), (45, 134), (42, 130)], 1), leather, tex=cloth, tamp=0.1)
    S.paint(S.poly([(43, 105), (48, 106), (48, 110), (43, 109)]), iron, flat=True)
    S.paint(S.ell(75, 126, 7, 8), rope, flat=True); S.paint(S.ell(75, 126, 4, 5), coat_d, flat=True, rim=False)
    S.line([(75, 112), (75, 118)], rope[2], 1, clip=False)
    S.paint(S.poly([(52, 112), (60, 115), (58, 128), (52, 130), (49, 122)], 1), leather, tex=cloth, tamp=0.12)
    S.paint(S.ell(54, 121, 1.7, 1.7), brass, flat=True, ol=False, rim=False)
    for hx in (64, 67): S.line([(hx, 113), (hx, 122), (hx + 2, 125), (hx, 127)], iron[5], 1, clip=False)
    # left arm: bent, gloved fist, hanging ghost-lantern
    S.paint(S.limb((42, 61), (33, 80), 13, 11), coat, tex=cloth + fine, tamp=0.15, bias=-0.06)
    S.paint(S.limb((33, 80), (36, 97), 11, 9), coat, tex=cloth + fine, tamp=0.15, bias=-0.1)
    for (a_, b_) in (((28, 78), (35, 82)), ((29, 81), (36, 85)), ((30, 84), (35, 87))): S.line([a_, b_], coat[0], 1)
    S.line([(38, 64), (34, 82)], coat[4], 1)
    S.paint(S.poly([(30, 95), (42, 95), (42, 100), (30, 100)]), leather, tex=cloth, tamp=0.1, rim=False)
    glove_hand(S, 36, 104, leather, 1.0)
    S.line([(36, 108), (36, 116)], iron[5], 1, clip=False)
    cage = [(30, 116), (42, 116), (44, 122), (44, 134), (41, 139), (31, 139), (28, 134), (28, 122)]
    S.paint(S.poly(cage, 1), iron, flat=True, bias=-0.05)
    fl = S.ell(36, 128, 4 if not near else 5, 6.5 if not near else 7.5)
    S.paint(fl, [cyan_d * .7, cyan_d, cyan * .8, cyan, np.array([235, 255, 255.]), np.array([255, 255, 255.])], sig=2.4, ol=False, rim=False, bias=.15)
    for x in (31, 36, 41): S.line([(x, 117), (x, 138)], iron[1], 1)
    S.line([(29, 116), (43, 116)], iron[4], 1); S.line([(30, 139), (42, 139)], iron[1], 1)
    S.glow(36, 128, 30 if near else 23, cyan, 1.0 if near else 0.8, 0.38)
    # right arm gripping the oar
    S.paint(S.limb((78, 61), (88, 78), 13, 11), coat, tex=cloth + fine, tamp=0.15, bias=-0.06)
    S.paint(S.limb((88, 78), (89, 96), 11, 9), coat, tex=cloth + fine, tamp=0.15, bias=-0.1)
    for (a_, b_) in (((84, 78), (92, 81)), ((85, 81), (93, 84))): S.line([a_, b_], coat[0], 1)
    S.paint(S.poly([(83, 94), (95, 94), (95, 99), (83, 99)]), leather, tex=cloth, tamp=0.1, rim=False)
    glove_hand(S, 89.5, 103, leather, 1.0, grip=True)
    # neck, beard, face
    S.paint(S.poly([(54, 42), (66, 42), (66, 56), (54, 56)]), skin, bias=-0.3, rim=False)
    face = [(52, 28), (50.5, 38), (54, 47), (60, 50), (66, 47), (69.5, 38), (68, 28)]
    S.paint(S.poly(face, 2), skin, tex=S.noise(1, 1, 2), tamp=0.12, sig=3)
    S.paint(S.poly([(51, 28), (69, 28), (69, 34), (51, 34)]), skin, flat=True, bias=-0.42, ol=False, rim=False)           # hat-brim shadow over the eyes
    S.paint(S.ell(52, 41, 2.5, 4), skin, flat=True, bias=-.2, ol=False, rim=False); S.paint(S.ell(68, 41, 2.5, 4), skin, flat=True, bias=-.2, ol=False, rim=False)
    S.line([(54, 33), (58, 32.4)], ramp("#3a342c")[1], 1); S.line([(62, 32.4), (66, 33)], ramp("#3a342c")[1], 1)      # heavy brows
    for ex in (56, 63): S.px(ex, 35, ramp("#0d0a08")[0]); S.px(ex + 1, 35, ramp("#0d0a08")[0]); S.px(ex + .6, 34.4, cyan if near else beard[5])
    S.line([(60, 36), (59, 40), (61, 41.5)], skin[1], 1); S.px(58.5, 41.8, skin[0]); S.px(62, 41.8, skin[0])             # nose
    S.line([(52, 37), (53, 41)], skin[5], 1); S.line([(68, 37), (67, 41)], skin[5], 1)                                     # cheek light
    beard_p = [(51, 38), (49.5, 50), (52, 63), (58, 73), (60, 76), (62, 73), (68, 63), (70.5, 50), (69, 38), (65, 44), (60, 46), (55, 44)]
    S.paint(S.poly(beard_p, 2), beard, tex=S.noise(.5, 3, 6), tamp=0.28, bias=-0.05)
    for k in range(9): S.line([(53 + k * 1.7, 48 + (k % 3)), (52.5 + k * 1.8 + (k - 4) * .3, 62 + (k % 4) * 2)], beard[1 + k % 2], 1)
    S.paint(S.poly([(54, 44), (60, 45.5), (66, 44), (64, 47.5), (60, 46.5), (56, 47.5)], 1), beard, flat=True, bias=.05, rim=False)   # moustache
    S.line([(58, 49), (62, 49)], ramp("#5a3a30")[2], 1)
    # sodden wide-brim hat
    S.paint(S.poly([(47, 28), (49, 13), (55, 7), (66, 7), (72, 13), (73, 28)], 1), hat, tex=cloth, tamp=0.15)
    S.line([(48, 22), (72, 22)], rope[2], 1); S.line([(48, 24), (72, 24)], rope[1], 1); S.line([(52, 9), (60, 11), (68, 9)], hat[0], 1)
    S.paint(S.poly([(36, 29), (45, 25), (60, 24), (75, 25), (84, 29), (80, 33), (60, 31), (40, 33)], 1), hat, tex=cloth, tamp=0.15, bias=0.04)
    S.line([(38, 30), (60, 26), (82, 30)], hat[5], 1)
    for (dx, dy) in ((40, 34), (79, 34), (47, 33)): S.line([(dx, dy), (dx, dy + 3)], cyan_d, 1, clip=False)               # drips
    S.paint(S.limb((76, 18), (84, 10), 3, 1.4), ramp("#7d8b6a"), flat=True, rim=False)                                          # draggled feather
    # red scarf: knot at the throat and two ragged tails
    S.paint(S.poly([(50, 55), (60, 60), (70, 55), (68, 61), (60, 65), (52, 61)], 1), scarf, tex=cloth, tamp=0.2)
    S.paint(S.poly([(52, 60), (58, 62), (55, 92), (51, 100), (50, 92), (46, 96), (47, 76)], 1), scarf, tex=cloth, tamp=0.2)
    S.paint(S.poly([(62, 62), (68, 60), (76, 82), (73, 88), (71, 84), (68, 90), (64, 76)], 1), scarf, tex=cloth, tamp=0.2)
    for x0, y0, x1, y1 in ((53, 62, 51, 92), (66, 62, 72, 84)): S.line([(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2), (x1, y1)], scarf[0], 1)
    S.line([(56, 62), (54, 80)], scarf[5], 1)
    if near:
        for (mx, my) in ((26, 114), (46, 120), (24, 132), (48, 136), (36, 108)): S.px(mx, my, cyan)
    return S


def keeper(near):
    """Keeper of Wagers: silver-haired horned broker in a black-and-gold gown, coin halo, floating scales and a fan of cards."""
    S = Sprite(W, H, seed=5, zoom=Z)
    dress = ramp("#241e2c"); dress_d = ramp("#120f18"); gold = ramp("#dba63c"); skin = ramp("#caa086"); hair = ramp("#dfdde8"); sash = ramp("#a02436"); ivory = ramp("#e0d6bd"); paper = ramp("#e2d3a6")
    glow_c = np.array([255, 214, 110.0])
    cloth = S.noise(0.8, 4, 1) * 0.6 + S.noise(2, 2, 2) * 0.3; fine = S.noise(0.7, 0.7, 12) * 0.5
    # coin halo behind the head
    S.line([(60 + 22 * math.cos(t / 20 * 6.2832), 30 + 22 * math.sin(t / 20 * 6.2832)) for t in range(21)], gold[2], 1, clip=False)
    for k in range(8):
        a_ = k / 8 * 6.2832 - 1.5708
        cx, cy = 60 + 22 * math.cos(a_), 30 + 22 * math.sin(a_)
        S.paint(S.ell(cx, cy, 3.4, 3.4), gold, flat=True, bias=.05); S.px(cx - 1, cy - 1, gold[5]); S.px(cx, cy, gold[1])
    S.glow(60, 30, 30, glow_c, 0.55 if not near else 0.9, 0.25)
    # long hair behind the shoulders
    for sd, hx in ((-1, 0), (1, 0)):
        S.paint(S.poly([(60 + sd * 9, 18), (60 + sd * 16, 32), (60 + sd * 19, 62), (60 + sd * 21, 100), (60 + sd * 15, 118), (60 + sd * 10, 100), (60 + sd * 10, 64), (60 + sd * 8, 36)], 2), hair, tex=S.noise(.5, 4, 3 + sd), tamp=0.25, bias=-0.1)
    # standing collar fans
    for sd in (-1, 1):
        S.paint(S.poly([(60 + sd * 10, 60), (60 + sd * 22, 38), (60 + sd * 26, 46), (60 + sd * 18, 64)], 1), dress_d, tex=cloth, tamp=0.1)
        S.line([(60 + sd * 12, 59), (60 + sd * 22, 38), (60 + sd * 26, 46)], gold[3], 1)
    # gown skirt with embroidery + hem band
    skirt = [(46, 80), (42, 112), (34, 150), (28, 166), (44, 170), (60, 166), (76, 170), (92, 166), (86, 150), (78, 112), (74, 80)]
    S.paint(S.poly(skirt, 1), dress, tex=cloth + fine, tamp=0.15)
    for i in range(15):
        x0 = 38 + i * 3.4; sw = (x0 - 60) * 0.55
        S.line([(x0, 112), (x0 + sw * .4 + math.sin(i) * 1.5, 140), (x0 + sw, 166)], dress[0], 1)
        if i % 3 == 0: S.line([(x0 + 1, 116), (x0 + sw * .4 + 2, 140), (x0 + sw + 1, 162)], dress[4], 1)
    for i in range(6):                                                    # gold vine embroidery up the skirt
        x0 = 41 + i * 7.4; pts = [(x0, 164 - j * 7, ) for j in range(0)]
        S.line([(x0 + math.sin(j * 1.2 + i) * 2.5, 166 - j * 6) for j in range(0, 9)], gold[2], 1)
        for j in range(1, 9, 2): S.px(x0 + math.sin(j * 1.2 + i) * 2.5 + 2, 166 - j * 6, gold[4])
    S.paint(S.poly([(28, 163), (44, 167), (60, 163), (76, 167), (92, 163), (91, 169), (76, 173), (60, 169), (44, 173), (29, 169)]), gold, tex=S.noise(3, .5, 2), tamp=0.2, rim=False)
    # bodice, lacing, sash, gold neckline
    S.paint(S.poly([(46, 58), (74, 58), (77, 76), (72, 100), (60, 108), (48, 100), (43, 76)], 2), dress, tex=cloth, tamp=0.12)
    for k in range(7):
        yy = 64 + k * 5
        S.line([(56, yy), (64, yy + 5)], gold[3], 1); S.line([(64, yy), (56, yy + 5)], gold[2], 1)
    S.line([(46, 59), (60, 68), (74, 59)], gold[4], 1); S.line([(44, 76), (48, 100)], gold[3], 1); S.line([(76, 76), (72, 100)], gold[3], 1)
    S.paint(S.poly([(44, 100), (76, 108), (79, 116), (75, 118), (60, 112), (44, 108)], 1), sash, tex=cloth, tamp=0.2)
    S.paint(S.poly([(70, 112), (78, 114), (84, 150), (80, 160), (76, 152), (72, 158), (68, 130)], 1), sash, tex=cloth, tamp=0.2)
    S.line([(73, 116), (77, 150)], sash[5], 1); S.line([(76, 118), (80, 148)], sash[0], 1)
    S.paint(S.ell(62, 113, 3.4, 3.4), gold, flat=True, bias=.05)
    for k, kx in enumerate((50, 53, 56)):                                  # key ring on the hip
        S.line([(kx, 106), (kx, 112 + k * 2)], gold[2], 1, clip=False); S.paint(S.ell(kx, 114 + k * 2, 1.6, 2.2), gold, flat=True, ol=False, rim=False)
    # choker + neck
    S.paint(S.poly([(55, 48), (65, 48), (65, 60), (55, 60)]), skin, bias=-0.08, rim=False)
    S.paint(S.poly([(54, 56), (66, 56), (65, 60), (55, 60)]), gold, flat=True, bias=.05, rim=False)
    S.paint(S.ell(60, 62, 2.2, 2.4), sash, flat=True, rim=False); S.px(59.3, 61.2, np.array([255, 190, 190.0]))
    # pauldrons
    for sd, ex in ((-1, 41), (1, 79)):
        S.paint(S.poly([(ex - 8, 62), (ex - 2, 54), (ex + 7, 56), (ex + 9, 66), (ex, 70)], 2), gold, tex=S.noise(0.8, 0.8, 5), tamp=0.18)
        S.line([(ex - 6, 62), (ex, 57), (ex + 6, 60)], gold[5], 1)
    # left arm (screen-left): bell sleeve, hand fanning cards
    S.paint(S.limb((42, 66), (34, 84), 10, 8), dress, tex=cloth + fine, tamp=0.14, bias=-0.04)
    S.paint(S.poly([(26, 82), (40, 84), (42, 100), (36, 106), (33, 101), (28, 106), (24, 96)], 1), dress, tex=cloth + fine, tamp=0.14)
    S.line([(30, 86), (29, 100)], dress[0], 1); S.line([(36, 88), (36, 102)], dress[0], 1); S.line([(33, 86), (32, 100)], dress[4], 1)
    S.line([(26, 100), (31, 105), (38, 104), (42, 99)], gold[4], 1)
    for k, (ang, off) in enumerate(((-0.5, -5), (0.0, 0), (0.5, 5))):
        ca, sa = math.cos(ang), math.sin(ang)
        pts = [(32 + off * 0.6 + (dx * ca - dy * sa), 96 + (dx * sa + dy * ca)) for dx, dy in ((-3.4, -3), (3.4, -3), (3.4, 6.5), (-3.4, 6.5))]
        S.paint(S.poly(pts), paper, flat=True, bias=-0.05 + k * .05, rim=False)
        S.px(32 + off * .6 + sa * 1, 94, sash[3])
    bony_hand(S, 33.5, 106, skin, k=1.0)
    S.glow(33, 96, 12 if near else 8, glow_c, 0.7, 0.3)
    # right arm raised, palm up, scales floating above it
    S.paint(S.limb((78, 66), (88, 82), 10, 8), dress, tex=cloth + fine, tamp=0.14, bias=-0.04)
    S.paint(S.poly([(82, 78), (94, 80), (99, 92), (94, 98), (90, 94), (85, 99), (80, 92)], 1), dress, tex=cloth + fine, tamp=0.14)
    S.line([(86, 82), (86, 94)], dress[0], 1); S.line([(91, 83), (92, 93)], dress[4], 1); S.line([(80, 93), (85, 98), (90, 94), (95, 98)], gold[4], 1)
    S.paint(S.poly([(85, 96), (96, 96), (97, 103), (93, 106), (87, 106), (84, 102)], 1), skin, bias=-.05)
    for fx in (86, 89, 92, 95): S.paint(S.limb((fx, 102), (fx + 1.5, 108), 2.1, 1.7), skin, flat=True, rim=False)
    sc_y = 62 if not near else 59
    S.paint(S.limb((90, sc_y + 6), (90, 98), 2.2, 2.2), gold, flat=True, rim=False)
    S.paint(S.limb((74, sc_y + 5), (106, sc_y + 5 - 2), 2.2, 2.2), gold, flat=True, rim=False)
    S.paint(S.ell(90, sc_y + 4, 3, 3), gold, flat=True, bias=.1)
    for (px_, py_, dy_) in ((74, sc_y + 5, 14), (106, sc_y + 3, 9)):
        S.line([(px_, py_), (px_ - 4, py_ + dy_)], gold[2], 1, clip=False); S.line([(px_, py_), (px_ + 4, py_ + dy_)], gold[2], 1, clip=False)
        S.paint(S.poly([(px_ - 6, py_ + dy_), (px_ + 6, py_ + dy_), (px_ + 4, py_ + dy_ + 3), (px_ - 4, py_ + dy_ + 3)], 1), gold, flat=True, bias=.05)
        S.paint(S.ell(px_, py_ + dy_ - 1.5, 3.4, 1.6), ramp("#ffe9a0"), flat=True, ol=False, rim=False)
    S.glow(90, 78, 22 if near else 16, glow_c, 0.8, 0.3)
    # head: ears, horns, face, hair
    for sd in (-1, 1):
        S.paint(S.poly([(60 + sd * 8.5, 34), (60 + sd * 15.5, 30), (60 + sd * 9.5, 40)]), skin, bias=-0.1)
        S.px(60 + sd * 11.5, 34, gold[5])
        S.paint(S.limb((60 + sd * 6, 20), (60 + sd * 10, 12), 4, 3.2), ivory, tex=S.noise(.5, 3, 8), tamp=0.15)
        S.paint(S.limb((60 + sd * 10, 12), (60 + sd * 15, 10), 3.2, 1.2), ivory, tex=S.noise(.5, 3, 8), tamp=0.15)
    face = [(52, 24), (51.5, 36), (54.5, 46), (60, 51), (65.5, 46), (68.5, 36), (68, 24), (60, 20)]
    S.paint(S.poly(face, 2), skin, tex=S.noise(1, 1, 2), tamp=0.1, sig=3, bias=0.2)
    S.paint(S.poly([(51, 20), (69, 20), (70, 27), (64, 25), (60, 22), (56, 25), (50, 27)], 2), hair, tex=S.noise(.5, 3, 4), tamp=0.25)    # parted fringe
    for k in range(6): S.line([(53 + k * 2.4, 21 + k % 2), (52 + k * 2.6, 25 + k % 2)], hair[1 + k % 3], 1)
    ink = ramp("#2a1a22")
    for ex in (56, 63):
        S.line([(ex - 3, 35), (ex + .6, 32.8), (ex + 3.6, 34.8)], ink[1], 1)                                  # kohl liner
        S.paint(S.poly([(ex - 2.4, 35.2), (ex + .4, 33.4), (ex + 3.2, 35), (ex + .6, 36.8)]), ramp("#1a0f12"), flat=True, bias=-.3, ol=False, rim=False)
        for dx in (-0.2, 0.8, 1.8):
            S.px(ex + dx, 34.6, glow_c); S.px(ex + dx, 35.6, glow_c)
        S.px(ex + .8, 34.6, np.array([255, 252, 230.0]))
        S.line([(ex + 0.5, 38.5), (ex + 0.5, 40.5)], sash[2], 1)
    S.line([(54, 31.8), (58.5, 31)], ink[0], 1); S.line([(61.5, 31), (66, 31.8)], ink[0], 1)
    S.line([(60, 36), (59.4, 40), (61, 41)], skin[1], 1); S.px(58.8, 41.4, skin[0]); S.px(61.8, 41.4, skin[0])
    S.paint(S.poly([(56.5, 45), (60, 44.2), (63.5, 45), (60, 47.2)]), sash, flat=True, bias=-.15, ol=False, rim=False)
    S.px(60, 44.5, sash[5]); S.line([(53, 38), (54, 43)], skin[5], 1); S.line([(67, 38), (66, 43)], skin[1], 1)
    for (cx_, cy_) in (((100, 40), (14, 60), (104, 112)) if not near else ((100, 38), (12, 56), (106, 110), (20, 124), (98, 140))):
        S.paint(S.ell(cx_, cy_, 3.6, 3.6), gold, flat=True, bias=.05); S.px(cx_ - 1, cy_ - 1.5, gold[5]); S.glow(cx_, cy_, 8, glow_c, .7, .2)
    for (mx, my) in (((86, 70), (96, 66), (84, 84)) if near else ((88, 72),)): S.px(mx, my, glow_c)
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
