"""Hub NPC + training-dummy sprites painted on the native pixel grid with pixel_paint (same recipe as the hero sprite).
Run: python tools/gen_npcs.py   -> art/npcs/<id>_0.png (idle) and <id>_1.png (player near)."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from pixel_paint import Sprite, ramp, hexc

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "npcs")
W, H = 120, 172


def ferryman(near):
    S = Sprite(W, H, seed=3)
    cloak = ramp("#3d5a66"); cloak_d = ramp("#1f3038"); bone = ramp("#a9bdb5"); leather = ramp("#5e3f27"); rope = ramp("#b09060"); wood = ramp("#5a4026"); iron = ramp("#3a3f48")
    cyan = np.array([150, 242, 255.0]); cyan_d = np.array([40, 150, 190.0])
    cloth = S.noise(0.8, 4.5, 1) * 0.6 + S.noise(2, 2, 2) * 0.3
    # tattered back cloak
    back = [(40, 54), (33, 82), (26, 120), (19, 150), (22, 162), (27, 156), (31, 166), (38, 158), (44, 167), (52, 159), (58, 166), (66, 158), (73, 167), (80, 158), (87, 166), (93, 157), (98, 163), (101, 150), (96, 118), (89, 82), (80, 54)]
    S.paint(S.poly(back), cloak_d, tex=cloth, tamp=0.14, bias=-0.12)
    # boots under the hem
    for bx in (44, 64):
        S.paint(S.poly([(bx, 158), (bx + 11, 158), (bx + 14, 166), (bx - 3, 166)]), leather, tex=cloth, tamp=0.1, bias=-0.1)
    # robe
    robe = [(44, 60), (40, 84), (35, 120), (30, 152), (34, 160), (39, 154), (45, 163), (51, 155), (58, 162), (65, 155), (72, 163), (78, 154), (84, 160), (88, 152), (84, 118), (80, 84), (76, 60)]
    S.paint(S.poly(robe), cloak, tex=cloth, tamp=0.17)
    for i, x0 in enumerate((42, 48, 55, 62, 69, 76, 82)):
        x1 = x0 + (x0 - 60) * 0.42 + (i % 2)
        S.line([(x0, 100), ((x0 + x1) / 2, 128), (x1, 156 - (i % 3) * 2)], cloak[0], 1)
        S.line([(x0 + 1, 104), ((x0 + x1) / 2 + 1, 128), (x1 + 1, 150)], cloak[3], 1)
    # wet, frayed hem highlights
    for x in range(34, 88, 3):
        S.px(x, 158 + (x % 5 == 0) * 2, cloak[4])
    # rope belt + knot + pouch
    S.paint(S.poly([(38, 98), (60, 103), (82, 98), (82, 104), (60, 109), (38, 104)]), rope, tex=S.noise(3, 0.6, 4), tamp=0.25)
    for x in range(40, 82, 4): S.px(x, 101 + (1 if 52 < x < 68 else 0), rope[0])
    S.paint(S.limb((61, 106), (58, 128), 3, 2), rope, rim=False)
    S.paint(S.limb((64, 106), (68, 124), 3, 2), rope, rim=False)
    S.paint(S.poly([(69, 105), (80, 105), (81, 118), (75, 122), (69, 118)], 1), leather, tex=cloth, tamp=0.12)
    S.line([(70, 109), (80, 109)], leather[0], 1); S.px(75, 112, rope[4]); S.px(75, 113, rope[3])
    # shoulder mantle with ragged edge
    mantle = [(34, 62), (38, 53), (50, 47), (60, 46), (70, 47), (82, 53), (86, 62), (87, 70), (80, 66), (76, 73), (70, 67), (64, 74), (58, 67), (52, 74), (46, 67), (40, 73), (36, 68)]
    S.paint(S.poly(mantle, 1), cloak, tex=cloth, tamp=0.15, bias=0.04)
    for x in (42, 50, 58, 66, 74): S.line([(x, 56), (x + (x - 60) * 0.2, 70)], cloak[1], 1)
    # rope coil over the left shoulder
    for k in range(3):
        S.line([(37 + k, 58 + k * 3), (48 + k, 64 + k * 3), (58 + k, 66 + k * 3)], rope[2 + (k % 2)], 1, clip=False)
    # left arm (hanging) with a bony hand and a coiled rope
    S.paint(S.limb((40, 64), (34, 94), 11, 9), cloak, tex=cloth, tamp=0.15, bias=-0.1)
    S.paint(S.poly([(29, 92), (39, 92), (38, 99), (30, 99)]), cloak_d, tex=cloth)
    S.paint(S.poly([(30, 99), (38, 99), (39, 106), (36, 111), (33, 108), (31, 111), (29, 105)], 1), bone, bias=-0.1)
    for fx in (30, 33, 36): S.line([(fx, 105), (fx, 111)], bone[0], 1)
    S.line([(32, 108), (33, 114)], rope[1], 1, clip=False)
    S.paint(S.ell(33, 118, 8, 5), rope, flat=True, ol=True)
    S.paint(S.ell(33, 118, 4, 2), cloak, flat=True, ol=True, rim=False)
    # staff / boat pole
    S.paint(S.limb((90, 22), (92, 168), 4, 4), wood, tex=S.noise(0.6, 5, 7), tamp=0.25)
    for y in (70, 74, 130): S.line([(89, y), (93, y)], rope[2], 1)
    # right arm gripping the pole
    S.paint(S.limb((78, 63), (87, 80), 11, 9), cloak, tex=cloth, tamp=0.15, bias=-0.1)
    S.paint(S.limb((87, 80), (89, 94), 10, 8), cloak, tex=cloth, tamp=0.15, bias=-0.1)
    S.paint(S.poly([(84, 92), (94, 92), (95, 98), (83, 98)]), cloak_d, tex=cloth)
    S.paint(S.poly([(84, 98), (95, 98), (96, 105), (93, 108), (86, 108), (83, 104)], 1), bone, bias=-0.05)
    for fy in (99, 101, 103): S.line([(84, fy), (95, fy)], bone[1], 1)
    # hood
    hood = [(46, 54), (41, 42), (43, 29), (49, 18), (57, 10), (63, 8), (68, 13), (73, 23), (76, 36), (75, 48), (72, 55), (66, 49), (60, 52), (54, 49)]
    S.paint(S.poly(hood, 2), cloak, tex=cloth, tamp=0.12)
    S.line([(50, 24), (48, 40), (50, 52)], cloak[1], 1); S.line([(70, 22), (73, 38), (71, 50)], cloak[1], 1)
    S.line([(57, 12), (52, 22), (50, 32)], cloak[4], 1)
    # shadowed skull face
    opening = S.ell(59, 38, 10.5, 14)
    S.paint(opening, ramp("#0b1418"), flat=True, ol=False, rim=False, bias=-0.3)
    skull = S.ell(59, 33, 7.5, 8.5) | S.poly([(53, 38), (54, 46), (59, 50), (64, 46), (65, 38)])
    S.paint(skull & opening, bone, tex=S.noise(1, 1, 9), tamp=0.12, bias=-0.22, ol=False, rim=False)
    S.paint(S.ell(55.5, 35, 2.6, 2.6) | S.ell(63, 35, 2.6, 2.6), ramp("#05090c"), flat=True, ol=False, rim=False, bias=-0.4)
    ec = cyan if near else cyan * 0.82
    for ex in (55, 62):
        for dx in (0, 1):
            for dy in (0, 1): S.px(ex + dx, 34 + dy, ec)
        S.px(ex, 33, cyan_d)
    S.px(59, 39, bone[0]); S.px(58, 40, bone[0]); S.px(60, 40, bone[0])
    for tx in range(55, 64): S.px(tx, 46, bone[3] if tx % 2 == 0 else bone[0])
    S.line([(55, 45), (63, 45)], bone[1], 1)
    S.glow(55.5, 34.5, 7, cyan, 0.9 if near else 0.55, 0.2); S.glow(62.5, 34.5, 7, cyan, 0.9 if near else 0.55, 0.2)
    # lantern on a hook
    S.paint(S.poly([(88, 18), (94, 12), (101, 13), (103, 19), (101, 20), (99, 16), (95, 16), (91, 21)]), iron, ol=True)
    S.line([(97, 17), (97, 23)], iron[3], 1)
    cage = [(92, 24), (103, 24), (105, 30), (105, 42), (103, 47), (92, 47), (90, 42), (90, 30)]
    S.paint(S.poly(cage, 1), iron, flat=True, bias=-0.05)
    flame = S.ell(97.5, 36, 4.2 if not near else 5, 7 if not near else 8)
    S.paint(flame, [cyan_d * 0.7, cyan_d, cyan * 0.8, cyan, np.array([235, 255, 255.0]), np.array([255, 255, 255.0])], sig=2.5, ol=False, rim=False, bias=0.15)
    for x in (93, 97, 102): S.line([(x, 25), (x, 46)], iron[1], 1)
    S.line([(91, 24), (104, 24)], iron[4], 1); S.line([(92, 47), (103, 47)], iron[1], 1)
    S.glow(97.5, 36, 30 if near else 24, cyan, 1.0 if near else 0.8, 0.35)
    if near:
        for (mx, my) in ((86, 22), (108, 30), (84, 40), (107, 50), (92, 8)): S.px(mx, my, cyan)
    return S


def keeper(near):
    S = Sprite(W, H, seed=5)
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
    # belt with buckle and coin purse chain
    S.paint(S.poly([(38, 106), (60, 110), (82, 106), (82, 111), (60, 115), (38, 111)]), ink, tex=S.noise(3, 0.6, 4), tamp=0.1)
    S.paint(S.poly([(55, 108), (65, 108), (65, 116), (55, 116)], 1), gold, flat=True)
    S.px(60, 112, ink[1]); S.px(59, 112, ink[1])
    S.line([(70, 113), (74, 124), (72, 132)], gold[3], 1, clip=False)
    S.paint(S.ell(72, 136, 5, 5), ink, tex=cloth, tamp=0.1)
    S.px(72, 134, gold[4]); S.px(71, 135, gold[3])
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
    S.paint(S.limb((40, 64), (34, 92), 11, 9), wine, tex=cloth, tamp=0.15, bias=-0.06)
    S.paint(S.poly([(28, 89), (40, 89), (39, 95), (29, 95)]), gold, flat=True, bias=-0.05)
    S.paint(S.poly([(29, 95), (39, 95), (40, 103), (37, 108), (33, 107), (30, 103)], 1), skin, bias=-0.05)
    for fx in (30, 33, 36): S.line([(fx, 102), (fx, 107)], skin[1], 1)
    coin_y = 92 if near else 100
    S.paint(S.ell(34, coin_y - 6, 4.5, 4.5), gold, flat=True, bias=0.05)
    S.px(33, coin_y - 8, gold[5]); S.px(35, coin_y - 4, gold[1])
    S.glow(34, coin_y - 6, 12 if near else 8, glow_c, 0.9, 0.3)
    # right arm holding the ledger
    S.paint(S.limb((80, 63), (89, 82), 11, 9), wine, tex=cloth, tamp=0.15, bias=-0.06)
    S.paint(S.limb((89, 82), (86, 95), 10, 8), wine, tex=cloth, tamp=0.15, bias=-0.06)
    S.paint(S.poly([(80, 92), (92, 92), (91, 98), (81, 98)]), gold, flat=True, bias=-0.05)
    book = [(72, 96), (84, 93), (97, 96), (97, 117), (84, 115), (72, 117)]
    S.paint(S.poly(book), wine_d, flat=True, rim=False)
    S.paint(S.poly([(74, 97), (84, 95), (84, 114), (74, 115)]), paper, tex=S.noise(2, 0.5, 3), tamp=0.12, bias=0.02, ol=False, rim=False)
    S.paint(S.poly([(85, 95), (95, 97), (95, 115), (85, 114)]), paper, tex=S.noise(2, 0.5, 6), tamp=0.12, bias=-0.04, ol=False, rim=False)
    for k in range(6):
        S.line([(76, 99 + k * 2.6), (83, 98 + k * 2.6)], gold[1], 1); S.line([(87, 98 + k * 2.6), (94, 99 + k * 2.6)], gold[1], 1)
    S.line([(84, 95), (84, 115)], wine_d[0], 1)
    S.paint(S.poly([(80, 112), (91, 112), (92, 118), (81, 119)], 1), skin, bias=-0.05)
    S.glow(84, 100, 22 if near else 16, glow_c, 0.9, 0.3)
    for (mx, my) in (((80, 80), (90, 76), (76, 88), (95, 84)) if near else ((82, 82), (92, 80))): S.px(mx, my, glow_c)
    # horns, ears, head
    for sd in (-1, 1):
        cx = 60
        S.paint(S.limb((cx + sd * 6, 20), (cx + sd * 14, 11), 6, 5), ivory, tex=S.noise(0.5, 3, 8), tamp=0.15)
        S.paint(S.limb((cx + sd * 14, 11), (cx + sd * 22, 14), 5, 3.5), ivory, tex=S.noise(0.5, 3, 8), tamp=0.15)
        S.paint(S.limb((cx + sd * 22, 14), (cx + sd * 24, 24), 3.5, 1.2), ivory, tex=S.noise(0.5, 3, 8), tamp=0.15)
        S.paint(S.poly([(cx + sd * 7, 30), (cx + sd * 13, 25), (cx + sd * 9, 36)]), skin, bias=-0.12)
    S.paint(S.poly([(56, 44), (64, 44), (65, 60), (55, 60)]), skin, bias=-0.28, rim=False)
    S.paint(S.poly([(53, 26), (55, 42), (60, 51), (65, 42), (67, 26), (63, 20), (57, 20)], 1), skin, tex=S.noise(1, 1, 2), tamp=0.1, sig=3)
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
    # floating coins
    for (cx_, cy_) in ((102, 70), (14, 80), (100, 130)) if not near else ((102, 66), (12, 76), (104, 124), (18, 130), (96, 40)):
        S.paint(S.ell(cx_, cy_, 4, 4), gold, flat=True, bias=0.05)
        S.px(cx_ - 1, cy_ - 2, gold[5]); S.glow(cx_, cy_, 8, glow_c, 0.7, 0.2)
    return S


def dummy(hurt):
    S = Sprite(W, H, seed=9)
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
    return S


NPCS = {"ferryman": ferryman, "keeper": keeper, "dummy": dummy}


def bake(only=None):
    os.makedirs(OUT, exist_ok=True)
    for nid, fn in NPCS.items():
        if only and nid not in only: continue
        for i, near in enumerate((False, True)):
            im = fn(near).finish(3)
            im.save(os.path.join(OUT, f"{nid}_{i}.png"))
            print(nid, i, im.size)


if __name__ == "__main__":
    bake(sys.argv[1:] or None)
