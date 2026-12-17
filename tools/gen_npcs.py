"""Hub NPC + training-dummy sprites painted on the native pixel grid with pixel_paint (same recipe as the hero sprite).
Run: python tools/gen_npcs.py   -> art/npcs/<id>_0.png (idle) and <id>_1.png (player near)."""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from PIL import Image
from pixel_paint import Sprite, ramp, hexc

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "npcs")
W, H = 120, 172
Z = 1.75   # pixel density: 210x301 native pixels per sprite


HERO = os.path.join(os.path.dirname(__file__), "..", "art", "hero", "f00.png")
OX, OY, HW, HH = 22, 16, 195, 223        # hero frame is pasted at (OX, OY) on a bigger canvas so hats, horns and props fit


def hero_base(S, cape_hue, cape_sat, body_hue, body_sat, gold):
    """Paste the hero's own painted frame and regrade it: red cape -> cape_hue, dark armour -> body_hue, gold -> `gold` ('keep' or (hue, sat))."""
    im = Image.open(HERO).convert("RGBA")
    al = np.array(im)[..., 3] > 100
    hsv = np.array(im.convert("RGB").convert("HSV")).astype(float)
    h, sa, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    red = ((h < 22) | (h > 335)) & (sa > 0.5) & (v > 0.2)
    gld = (h >= 22) & (h < 62) & (sa > 0.38) & (v > 0.55)
    skin = (v > 0.55) & (sa < 0.42) & (h > 5) & (h < 45) & ~gld
    skin[12:36, 84:114] |= ~red[12:36, 84:114] & ~gld[12:36, 84:114] & (v[12:36, 84:114] > 0.3)   # the face keeps its own skin tones
    dark = ~red & ~gld & ~skin & (v < 0.62)
    nh, ns, nv = h.copy(), sa.copy(), v.copy()
    nh[red], ns[red] = cape_hue, np.clip(sa[red] * cape_sat, 0, 1)
    nh[dark], ns[dark] = body_hue, np.clip(0.12 + sa[dark] * body_sat, 0, 1)
    if gold != "keep": nh[gld], ns[gld] = gold[0], gold[1]
    out = np.stack([nh * 255 / 360, ns * 255, nv * 255], -1).clip(0, 255).astype(np.uint8)
    rgb = np.array(Image.fromarray(out, "HSV").convert("RGB")).astype(float)
    S.rgb[OY:OY + 207, OX:OX + 135][al] = rgb[al]
    S.a[OY:OY + 207, OX:OX + 135] |= al
    return rgb


def hand_open(S, wx, wy, pal, ang=0.0, k=1.0):
    """Open hand: palm + four tapered fingers + thumb, built from shaded limbs. ang rotates the fingers (radians, 0 = pointing down)."""
    ca, sa = math.cos(ang), math.sin(ang)
    R = lambda dx, dy: (wx + dx * ca - dy * sa, wy + dx * sa + dy * ca)
    S.paint(S.poly([R(-4 * k, 0), R(4 * k, 0), R(4.6 * k, 6 * k), R(0, 8 * k), R(-4.6 * k, 6 * k)], 1), pal, bias=-0.05, tex=S.noise(.5, .5, 4), tamp=.12)
    for i, (fx, ln) in enumerate(((-3.2, 9), (-1.1, 11), (1.1, 10.5), (3.2, 8))):
        a1, a2, a3 = R(fx * k, 6 * k), R(fx * k * 1.05, (6 + ln * .5) * k), R(fx * k * 1.15 + (i - 1.5) * .5, (6 + ln) * k)
        S.paint(S.limb(a1, a2, 2.3 * k, 2.0 * k), pal, flat=True, bias=-.03 * i, rim=False); S.paint(S.limb(a2, a3, 2.0 * k, 1.4 * k), pal, flat=True, bias=-.08, rim=False)
    S.paint(S.limb(R(-4 * k, 2 * k), R(-8.5 * k, 8 * k), 2.8 * k, 1.8 * k), pal, flat=True, rim=False)


def ferryman(near):
    """River-of-the-dead god: tall bone-crowned figure in ribbed teal-black plate, tattered tide-cloak, halo of drowned light,
    soul-lantern staff and a wisp resting on an open palm. Painted at the hero's pixel density with scattered fittings."""
    S = Sprite(150, 225, seed=3, zoom=1.0)
    arm = ramp("#2a4650"); arm_d = ramp("#14262d"); cloak = ramp("#1d3842"); bone = ramp("#bfc9bd"); silver = ramp("#8fa6ab"); gold = ramp("#c79a45")
    wood = ramp("#4d3a26"); cyan = np.array([150, 242, 255.0]); cyan_d = np.array([40, 150, 190.0])
    cloth = S.noise(0.8, 3.5, 1) * 0.6 + S.noise(2, 2, 2) * 0.3; fine = S.noise(0.6, 0.6, 12) * 0.5
    with S.xf((0, 0), 1.0, (0, 12)):
        # halo of drowned light behind the head
        hx, hy = 82, 24
        S.line([(hx + 21 * math.cos(t / 40 * 6.2832), hy + 21 * math.sin(t / 40 * 6.2832)) for t in range(41)], cyan_d * 1.1, 1, clip=False)
        S.line([(hx + 17 * math.cos(t / 40 * 6.2832), hy + 17 * math.sin(t / 40 * 6.2832)) for t in range(41)], cyan_d * .7, 1, clip=False)
        for k in range(12):
            a_ = k / 12 * 6.2832
            S.line([(hx + 17 * math.cos(a_), hy + 17 * math.sin(a_)), (hx + 21 * math.cos(a_), hy + 21 * math.sin(a_))], cyan, 1, clip=False)
        S.glow(hx, hy, 34, cyan, 0.7 if not near else 1.0, 0.0)
        # tattered tide-cloak streaming to the left
        capeP = [(60, 48), (44, 56), (26, 92), (12, 138), (6, 176), (16, 168), (18, 192), (29, 176), (36, 198), (48, 178), (58, 186), (70, 160), (80, 110), (82, 56)]
        S.paint(S.poly(capeP, 2), cloak, tex=cloth + fine, tamp=0.2, bias=-0.05)
        for i in range(9):
            x0 = 66 - i * 5.5
            S.line([(x0, 60 + i * 2), (x0 - 12 - i * 2.4, 110 + i * 3), (x0 - 14 - i * 3, 160 + (i % 3) * 6)], cloak[0], 1)
            if i % 2 == 0: S.line([(x0 + 1, 66 + i * 2), (x0 - 10 - i * 2.4, 112 + i * 3)], cloak[4], 1)
        # legs: relaxed left, weight on right; greaves, knee plates, sea-worn boots
        for (hip, knee, ank, hw, kw, aw) in (((63, 104), (54, 150), (42, 198), 23, 17, 11), ((88, 104), (92, 151), (96, 198), 24, 18, 11)):
            S.paint(S.limb(hip, knee, hw, kw), arm_d, tex=cloth, tamp=.12)
            S.paint(S.limb(knee, ank, kw - 1, aw), arm_d, tex=cloth, tamp=.12)
            kx, ky = knee; ax, ay = ank
            S.paint(S.poly([(kx - 7, ky + 6), (kx + 7, ky + 6), (ax + 5, ay - 6), (ax - 5, ay - 6)], 1), silver, tex=S.noise(.5, 4, 5), tamp=.2)
            S.line([(kx, ky + 8), (ax, ay - 8)], silver[5], 1)
            S.paint(S.ell(kx, ky, 8, 7), bone, tex=S.noise(.8, .8, 6), tamp=.15)
            S.px(kx - 2, ky - 2, bone[5]); S.px(kx + 2, ky + 1, bone[0])
        for (bx, sd) in ((42, -1), (96, 1)):
            S.paint(S.poly([(bx - 9, 194), (bx + 9, 193), (bx + 10, 201), (bx + sd * 18, 205), (bx + sd * 19, 211), (bx - sd * 8, 211), (bx - 10, 203)], 1), arm_d, tex=cloth, tamp=.15)
            S.paint(S.poly([(bx + sd * 8, 203), (bx + sd * 19, 206), (bx + sd * 19, 211), (bx + sd * 9, 211)]), silver, tex=S.noise(.5, .5, 4), tamp=.2)
            S.line([(bx - 9, 197), (bx + 9, 196)], silver[4], 1); S.px(bx, 199, gold[5]); S.px(bx + 3, 199, gold[4])
        # layered tattered tassets over the thighs
        sk2 = [(64, 100), (90, 100), (100, 124), (108, 150), (100, 146), (98, 168), (90, 152), (84, 172), (76, 154), (70, 170), (62, 152), (54, 166), (50, 150), (42, 156), (48, 126)]
        S.paint(S.poly(sk2, 1), cloak, tex=cloth + fine, tamp=.18, bias=.02)
        for i in range(10):
            x0 = 54 + i * 4.6; sw = (x0 - 77) * .25
            S.line([(x0, 112), (x0 + sw * .5, 132), (x0 + sw, 150 + (i % 3) * 3)], cloak[0], 1)
            if i % 2: S.line([(x0 + 1, 116), (x0 + sw * .5 + 1, 134)], cloak[4], 1)
        S.xo = (3, 12)      # the upper body twists a little toward the staff side
        # ribbed bone-plate cuirass, narrowing to the waist
        chest = [(55, 49), (99, 48), (95, 66), (88, 84), (85, 104), (69, 104), (64, 84), (58, 66)]
        S.paint(S.poly(chest, 2), arm, tex=cloth + fine, tamp=.18)
        for k in range(6):
            yy = 56 + k * 7.2; w_ = 17 - k * 2.2
            S.line([(77 - w_, yy + 4), (77 - w_ * .55, yy), (77, yy + 1.5)], bone[2 + k % 2], 1)
            S.line([(77 + w_, yy + 4), (77 + w_ * .55, yy), (77, yy + 1.5)], bone[1 + k % 2], 1)
        S.line([(77, 52), (77, 98)], bone[3], 1)
        S.paint(S.poly([(64, 100), (90, 100), (88, 108), (77, 112), (66, 108)], 1), arm_d, tex=cloth, tamp=.1)
        S.paint(S.ell(77, 104, 5, 4), bone, tex=S.noise(.5, .5, 3), tamp=.15)                  # belt-skull
        S.px(75, 103, arm_d[0]); S.px(79, 103, arm_d[0]); S.px(77, 106, arm_d[0])
        # pauldrons with barnacle crust and spikes
        for sd, sx in ((-1, 48), (1, 106)):
            S.paint(S.poly([(sx - 10, 52), (sx - 6, 41), (sx + 4, 38), (sx + 12, 44), (sx + 10, 58), (sx, 62)], 2), silver, tex=S.noise(.7, .7, 7), tamp=.25)
            S.paint(S.poly([(sx + sd * 4, 40), (sx + sd * 10, 26), (sx + sd * 11, 40)]), bone, tex=S.noise(.4, .4, 8), tamp=.15)
            for (bx, by) in ((sx - 5, 48), (sx + 2, 52), (sx + 6, 46), (sx - 1, 44)): S.paint(S.ell(bx, by, 2.2, 1.8), bone, flat=True, rim=False)
        # arms: dark sleeves, bone bracers; left hand offers a soul-wisp, right grips the staff
        S.paint(S.limb((54, 52), (41, 76), 14, 12), arm_d, tex=cloth + fine, tamp=.16)
        S.paint(S.limb((41, 76), (37, 101), 11, 9), arm_d, tex=cloth + fine, tamp=.16)
        S.paint(S.poly([(31, 88), (44, 88), (43, 101), (32, 101)], 1), silver, tex=S.noise(.5, 4, 9), tamp=.2)
        S.paint(S.limb((100, 51), (108, 74), 14, 12), arm_d, tex=cloth + fine, tamp=.16)
        S.paint(S.limb((108, 74), (111, 98), 11, 9), arm_d, tex=cloth + fine, tamp=.16)
        S.paint(S.poly([(103, 86), (116, 86), (115, 99), (104, 99)], 1), silver, tex=S.noise(.5, 4, 10), tamp=.2)
        hand_open(S, 37.5, 101, bone, ang=0.3, k=1.0)
        wx, wy = 30, 127
        S.paint(S.ell(wx, wy, 5 + near, 5 + near), [cyan_d * .7, cyan_d, cyan * .8, cyan, np.array([235, 255, 255.]), np.array([255, 255, 255.])], sig=1.8, ol=False, rim=False, bias=.2)
        S.glow(wx, wy, 22 if near else 16, cyan, 1.0 if near else .8, .35)
        # staff, drowned-lantern crescent
        S.paint(S.limb((115, 14), (116, 214), 3.4, 3.8), wood, tex=S.noise(.5, 5, 7), tamp=.25)
        for y in (60, 66, 150): S.line([(114, y), (118, y)], gold[3], 1)
        S.line([(113 + 14 * math.cos(t / 14 * 3.1416 + 3.14), 14 + 10 * math.sin(t / 14 * 3.1416 + 3.14)) for t in range(15)], silver[4], 2, clip=False)
        S.paint(S.poly([(121, 12), (132, 12), (134, 18), (134, 32), (132, 36), (121, 36), (119, 32), (119, 18)], 1), arm_d, flat=True, bias=-.1)
        S.paint(S.ell(126.5, 24, 4.6 + near, 7.5 + near), [cyan_d * .7, cyan_d, cyan * .8, cyan, np.array([235, 255, 255.]), np.array([255, 255, 255.])], sig=2.2, ol=False, rim=False, bias=.2)
        S.glow(126.5, 24, 28 if near else 22, cyan, 1.0 if near else .8, .35)
        S.paint(S.ell(115, 97, 5.2, 5), bone, tex=S.noise(.5, .5, 11), tamp=.15)               # gripping fist
        for i in range(4): S.line([(110, 94 + i * 2.1), (120, 94 + i * 2.1)], bone[0], 1)
        S.xo = (6, 12)      # head turned further
        # head: horned skull with a crown of bone tines, glowing sockets, gorget
        S.paint(S.poly([(68, 40), (86, 40), (88, 52), (66, 52)], 1), arm_d, tex=cloth, tamp=.1)
        S.paint(S.ell(77, 22, 9.5, 11), bone, tex=S.noise(.7, .7, 13), tamp=.16, bias=-.08)
        S.paint(S.poly([(69, 28), (70, 37), (77, 42), (84, 37), (85, 28)], 2), bone, tex=S.noise(.6, .6, 14), tamp=.15, bias=-.15, rim=False)
        S.paint(S.ell(73, 25, 3.2, 3.8) | S.ell(81.5, 25, 3.2, 3.8), ramp("#05090c"), flat=True, ol=False, rim=False, bias=-.4)
        for ex in (72, 80.5):
            for dx in (0, 1): S.px(ex + dx, 24.5, cyan if near else cyan * .85); S.px(ex + dx, 25.5, cyan_d)
        S.glow(73, 25, 7, cyan, .85, .1); S.glow(81.5, 25, 7, cyan, .85, .1)
        S.paint(S.poly([(77, 29), (75.2, 34), (78.8, 34)]), ramp("#05090c"), flat=True, ol=False, rim=False, bias=-.4)
        for tx in range(72, 83): S.px(tx, 39, bone[5] if tx % 2 == 0 else bone[0])
        S.line([(70, 15), (74, 12), (80, 12), (84, 15)], bone[5], 1); S.line([(70, 28), (71, 24)], bone[0], 1)
        for (bx, tip, sd) in ((70, (60, 0), -1), (73, (68, -6), -1), (77, (77, -9), 0), (81, (86, -6), 1), (84, (94, 0), 1)):
            S.paint(S.limb((bx, 14), tip, 3.4, 1), bone, tex=S.noise(.4, 3, 15), tamp=.15)
        S.paint(S.limb((72, 6), (63, 8), 2.4, 1), bone, flat=True, rim=False); S.paint(S.limb((82, 6), (92, 8), 2.4, 1), bone, flat=True, rim=False)
    # scattered bright fittings + rim mist
    S.specks(S.a, [bone[5], silver[5], cyan * .8, gold[4]], 70, seed=4)
    for (mx, my) in (((20, 215), (60, 218), (96, 216), (126, 218), (40, 220), (110, 220))): S.glow(mx, my, 14 + near * 3, cyan_d, .35, 0.0)
    return S


def keeper(near):
    """God of fate: serene gold-masked deity under a sunburst halo, wesekh mantle, floor-length black-and-gold robes, a floating
    balance in one hand, a glowing die in the other and rings of fate turning around the body."""
    S = Sprite(150, 225, seed=5, zoom=1.0)
    robe = ramp("#2a1a2e"); robe_d = ramp("#150d19"); gold = ramp("#e0ad43"); wine = ramp("#7a2438"); hair = ramp("#1d1824"); skin = ramp("#d0a589")
    glow_c = np.array([255, 214, 110.0]); cloth = S.noise(0.8, 3.5, 1) * 0.6 + S.noise(2, 2, 2) * 0.3; fine = S.noise(0.6, 0.6, 12) * 0.5
    with S.xf((0, 0), 1.0, (0, 12)):
        hx, hy = 80, 24
        # sunburst halo: long and short rays around a thin ring
        for k in range(20):
            a_ = k / 20 * 6.2832; r0, r1 = 17, (33 if k % 2 == 0 else 26)
            S.paint(S.poly([(hx + r0 * math.cos(a_ - .09), hy + r0 * math.sin(a_ - .09)), (hx + r1 * math.cos(a_), hy + r1 * math.sin(a_)), (hx + r0 * math.cos(a_ + .09), hy + r0 * math.sin(a_ + .09))]), gold, flat=True, bias=-.05 + (k % 2) * .1, rim=False)
        S.line([(hx + 17 * math.cos(t / 40 * 6.2832), hy + 17 * math.sin(t / 40 * 6.2832)) for t in range(41)], gold[4], 1, clip=False)
        S.glow(hx, hy, 40, glow_c, .75 if not near else 1.0, 0.0)
        # cape streaming to the right, edged in gold
        capeP = [(94, 50), (110, 60), (130, 100), (142, 150), (146, 192), (134, 184), (128, 204), (116, 188), (106, 200), (96, 178), (84, 150), (78, 100)]
        S.paint(S.poly(capeP, 2), robe_d, tex=cloth + fine, tamp=.2, bias=-.05)
        for i in range(8):
            x0 = 94 + i * 4.6
            S.line([(x0, 62 + i * 3), (x0 + 12 + i * 2.4, 112 + i * 3), (x0 + 16 + i * 2.8, 170 + (i % 3) * 6)], robe_d[0], 1)
            if i % 2 == 0: S.line([(x0 + 1, 68 + i * 3), (x0 + 11 + i * 2.4, 114 + i * 3)], robe_d[4], 1)
        S.line(capeP[:7] if False else [(94, 50), (110, 60), (130, 100), (142, 150), (146, 192)], gold[3], 1)
        # floor-length robe: taper from the waist, pooled hem, central embroidered panel
        body = [(58, 50), (99, 48), (95, 80), (90, 106), (104, 150), (116, 204), (98, 210), (78, 206), (54, 210), (38, 204), (52, 150), (66, 106), (61, 80)]
        S.paint(S.poly(body, 2), robe, tex=cloth + fine, tamp=.18)
        for i in range(14):
            x0 = 46 + i * 5; sw = (x0 - 78) * .5
            S.line([(x0 + (x0 - 78) * .15, 130), (x0 + sw * .6, 170), (x0 + sw, 204)], robe[0], 1)
            if i % 3 == 0: S.line([(x0 + 1 + (x0 - 78) * .15, 134), (x0 + sw * .6 + 1, 172)], robe[4], 1)
        S.paint(S.poly([(72, 70), (86, 70), (90, 106), (98, 150), (104, 206), (76, 208), (60, 206), (66, 150), (70, 106)], 1), wine, tex=cloth, tamp=.15, rim=False)
        for j in range(14):                                              # embroidered gold lozenges down the panel
            yy = 80 + j * 9
            for xx in (-6, 0, 6): S.px(79 + xx * (1 + (yy - 80) / 200) , yy, gold[4]); S.px(79 + xx * (1 + (yy - 80) / 200), yy + 1, gold[2])
        S.paint(S.poly([(38, 200), (116, 200), (118, 207), (98, 212), (78, 208), (54, 212), (36, 207)]), gold, tex=S.noise(3, .5, 2), tamp=.2, rim=False)
        S.paint(S.poly([(60, 98), (98, 98), (96, 106), (79, 110), (62, 106)], 1), wine, tex=cloth, tamp=.2)
        S.paint(S.ell(79, 103, 4.5, 4), gold, flat=True, bias=.05)
        S.xo = (3, 12)
        # sleeves: bell-mouthed, gold-cuffed; left arm raised under the scales, right arm lowered
        S.paint(S.limb((55, 52), (40, 70), 15, 13), robe, tex=cloth + fine, tamp=.16)
        S.paint(S.poly([(28, 58), (46, 56), (50, 72), (40, 84), (36, 74), (30, 82), (24, 70)], 1), robe, tex=cloth + fine, tamp=.16)
        S.line([(30, 60), (28, 76)], robe[0], 1); S.line([(38, 60), (38, 80)], robe[4], 1); S.line([(26, 72), (32, 82), (40, 84), (48, 72)], gold[4], 1)
        S.paint(S.limb((100, 52), (110, 76), 15, 13), robe, tex=cloth + fine, tamp=.16)
        S.paint(S.poly([(104, 74), (120, 76), (124, 94), (116, 104), (112, 96), (106, 104), (102, 92)], 1), robe, tex=cloth + fine, tamp=.16)
        S.line([(108, 76), (108, 96)], robe[0], 1); S.line([(116, 78), (118, 96)], robe[4], 1); S.line([(102, 94), (108, 104), (116, 104), (124, 94)], gold[4], 1)
        hand_open(S, 34, 36 + 24, skin, ang=3.14, k=0.95)
        hand_open(S, 112, 104, skin, ang=0.0, k=1.0)
        # floating balance above the left hand, glowing die above the right
        sx, sy = 34, 30 - (3 if near else 0)
        S.paint(S.limb((sx, sy + 3), (sx, sy + 24), 2, 2), gold, flat=True, rim=False)
        S.paint(S.limb((sx - 16, sy + 2), (sx + 16, sy), 2, 2), gold, flat=True, rim=False)
        S.paint(S.ell(sx, sy + 1, 3, 3), gold, flat=True, bias=.1)
        for (px_, py_, dy_) in ((sx - 16, sy + 2, 11), (sx + 16, sy, 7)):
            S.line([(px_, py_), (px_ - 4, py_ + dy_)], gold[2], 1, clip=False); S.line([(px_, py_), (px_ + 4, py_ + dy_)], gold[2], 1, clip=False)
            S.paint(S.poly([(px_ - 6, py_ + dy_), (px_ + 6, py_ + dy_), (px_ + 4, py_ + dy_ + 3), (px_ - 4, py_ + dy_ + 3)], 1), gold, flat=True, bias=.05)
            S.paint(S.ell(px_, py_ + dy_ - 1.4, 3.4, 1.5), ramp("#ffe9a0"), flat=True, ol=False, rim=False)
        S.glow(sx, sy + 10, 22 if near else 16, glow_c, .8, .3)
        dx_, dy_ = 112, 118 - (4 if near else 0)
        S.paint(S.poly([(dx_ - 6, dy_ - 2), (dx_, dy_ - 6), (dx_ + 6, dy_ - 2), (dx_ + 6, dy_ + 5), (dx_, dy_ + 9), (dx_ - 6, dy_ + 5)]), ramp("#fff0c0"), flat=True, bias=-.05)
        for (qx, qy) in ((dx_ - 2, dy_ + 1), (dx_ + 3, dy_ - 1), (dx_ + 1, dy_ + 5)): S.px(qx, qy, wine[1])
        S.glow(dx_, dy_ + 2, 20 if near else 14, glow_c, .9, .3)
        # wesekh collar: three beaded gold arcs over the shoulders
        S.xo = (3, 12)
        for r, cb in ((15, 3), (21, 2), (27, 1)):
            pts = [(79 + r * math.cos(3.1416 + t / 16 * 3.1416), 50 + r * .55 * math.sin(3.1416 + t / 16 * 3.1416) * -1 + 6) for t in range(17)]
            S.paint(S.poly(pts + [(79 + (r - 5) * math.cos(t / 16 * 3.1416), 50 + (r - 5) * .5 * math.sin(t / 16 * 3.1416) + 6) for t in range(16, -1, -1)], 1), gold, tex=S.noise(.6, .6, cb), tamp=.2, bias=-.05 + cb * .04)
        S.paint(S.poly([(70, 46), (88, 46), (90, 56), (79, 62), (68, 56)], 1), wine, flat=True, bias=-.05)
        S.paint(S.ell(79, 56, 3, 3), ramp("#ff6a7a"), flat=True, rim=False)
        # head: long dark hair, gold mask, crown of rays
        S.xo = (6, 12)
        for sd in (-1, 1):
            S.paint(S.poly([(79 + sd * 9, 12), (79 + sd * 14, 30), (79 + sd * 17, 58), (79 + sd * 13, 80), (79 + sd * 9, 56), (79 + sd * 8, 30)], 2), hair, tex=S.noise(.4, 4, 3 + sd), tamp=.25)
            for k in range(4): S.px(79 + sd * (13 + (k % 2)), 36 + k * 11, gold[5])
        S.paint(S.poly([(72, 8), (88, 8), (91, 26), (87, 38), (80, 43), (73, 38), (69, 26)], 2), gold, tex=S.noise(.6, .6, 13), tamp=.12, bias=.04)
        S.line([(73, 24), (77, 26), (78, 24)], robe_d[0], 1); S.line([(82, 24), (85, 26), (89, 24)], robe_d[0], 1)
        for ex in (75, 84): S.px(ex, 27.5, glow_c); S.px(ex + 1, 27.5, glow_c)
        S.line([(80, 28), (80, 34)], gold[1], 1); S.line([(77, 38), (83, 38)], wine[1], 1)
        S.paint(S.ell(80, 15, 2.2, 2.6), ramp("#ff6a7a"), flat=True, rim=False)
        for (tx, ty) in ((60, -2), (68, -9), (80, -13), (92, -9), (100, -2)):
            S.paint(S.limb((80 + (tx - 80) * .35, 8), (tx, ty), 5, 1), gold, tex=S.noise(.4, 3, 15), tamp=.15, bias=.04)
        S.paint(S.poly([(70, 8), (90, 8), (91, 12), (69, 12)]), gold, flat=True, bias=.1, rim=False)
    # rings of fate turning around the body (front arcs over the robe)
    for (rr, tilt, ph) in ((44, 0.20, 0.0), (36, -0.26, 1.5)):
        pts = [(80 + rr * math.cos(t / 40 * 6.2832 + ph), 128 + 12 + rr * tilt * math.sin(t / 40 * 6.2832 + ph) + (rr * 0.12 * math.cos(t / 40 * 6.2832 + ph))) for t in range(41)]
        S.line(pts, gold[3], 1, clip=False)
        for i in range(0, 40, 5): S.px(pts[i][0], pts[i][1], gold[5])
    S.specks(S.a, [gold[5], gold[4], glow_c], 70, seed=6)
    for (cx_, cy_) in (((18, 108), (130, 70), (140, 130)) if not near else ((16, 104), (132, 66), (142, 128), (8, 150), (120, 170))):
        S.paint(S.ell(cx_, cy_, 3.2, 3.2), gold, flat=True, bias=.05); S.px(cx_ - 1, cy_ - 1, gold[5]); S.glow(cx_, cy_, 8, glow_c, .7, .2)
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
