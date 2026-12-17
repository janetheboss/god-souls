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


def ferryman(near):
    """The hero's body regraded to teal oilskin + a wide hat, white beard, ghost-lantern and oar: same anatomy and paint as the hero."""
    S = Sprite(HW, HH, seed=3, zoom=1.0)
    hero_base(S, 188, 0.62, 196, 0.5, (178, 0.2))
    hx, hy = 100 + OX, 17 + OY
    hat = ramp("#40382a"); beard = ramp("#d8d3c4"); rope = ramp("#b39666"); iron = ramp("#3a3f48"); leather = ramp("#5b3a22")
    cyan = np.array([150, 242, 255.0]); cyan_d = np.array([40, 150, 190.0]); cloth = S.noise(0.8, 3, 1) * 0.6 + S.noise(2, 2, 2) * 0.3
    # oar planted on the right: wet blade, plank seams
    ox = 150 + OX - 12
    S.paint(S.limb((ox, 8 + OY), (ox + 1, 175 + OY), 4, 4), ramp("#5e4328"), tex=S.noise(.5, 5, 7), tamp=.25)
    S.paint(S.poly([(ox - 6, 170 + OY), (ox + 7, 170 + OY), (ox + 9, 186 + OY), (ox + 8, 206 + OY), (ox - 7, 206 + OY), (ox - 8, 186 + OY)], 1), ramp("#5e4328"), tex=S.noise(.5, 4, 8), tamp=.3)
    for x in (ox - 3, ox + 1, ox + 5): S.line([(x, 172 + OY), (x, 205 + OY)], ramp("#5e4328")[0], 1)
    # hat shadow over the brow, then beard, then hat
    for yy in range(hy - 1, hy + 4):
        S.rgb[yy, hx - 14:hx + 12] *= 0.72 if yy < hy + 2 else 0.88
    S.paint(S.poly([(hx - 8, hy + 5), (hx - 9, hy + 14), (hx - 4, hy + 24), (hx + 2, hy + 31), (hx + 8, hy + 24), (hx + 11, hy + 14), (hx + 10, hy + 5), (hx + 7, hy + 11), (hx + 1, hy + 13), (hx - 4, hy + 11)], 2), beard, tex=S.noise(.4, 2.5, 6), tamp=.25, bias=-.05)
    for k in range(7): S.line([(hx - 6 + k * 2.2, hy + 13), (hx - 7 + k * 2.2 + (k - 3) * .3, hy + 22 + (k % 3) * 2)], beard[1 + k % 2], 1)
    S.paint(S.poly([(hx - 12, hy - 6), (hx - 10, hy - 19), (hx - 4, hy - 25), (hx + 6, hy - 25), (hx + 12, hy - 19), (hx + 14, hy - 6)], 1), hat, tex=cloth, tamp=.15)
    S.line([(hx - 11, hy - 11), (hx + 13, hy - 11)], rope[2], 1); S.line([(hx - 11, hy - 9), (hx + 13, hy - 9)], rope[1], 1)
    S.paint(S.poly([(hx - 23, hy - 4), (hx - 14, hy - 8), (hx + 1, hy - 9), (hx + 16, hy - 8), (hx + 24, hy - 4), (hx + 20, hy), (hx + 1, hy - 3), (hx - 19, hy)], 1), hat, tex=cloth, tamp=.15, bias=.04)
    S.line([(hx - 21, hy - 4), (hx, hy - 8), (hx + 22, hy - 4)], hat[5], 1)
    for dx in (-19, 18, -9): S.line([(hx + dx, hy), (hx + dx, hy + 3)], cyan_d, 1, clip=False)
    # lantern hanging from the left fist
    lx, ly = 62 + OX, 104 + OY
    S.line([(lx, ly), (lx, ly + 8)], iron[5], 1, clip=False)
    S.paint(S.poly([(lx - 6, ly + 8), (lx + 6, ly + 8), (lx + 8, ly + 14), (lx + 8, ly + 26), (lx + 5, ly + 31), (lx - 5, ly + 31), (lx - 8, ly + 26), (lx - 8, ly + 14)], 1), iron, flat=True, bias=-.05)
    S.paint(S.ell(lx, ly + 20, 4 + near, 6.5 + near), [cyan_d * .7, cyan_d, cyan * .8, cyan, np.array([235, 255, 255.]), np.array([255, 255, 255.])], sig=2.4, ol=False, rim=False, bias=.15)
    for x in (lx - 4, lx, lx + 4): S.line([(x, ly + 9), (x, ly + 30)], iron[1], 1)
    S.glow(lx, ly + 20, 30 if near else 22, cyan, 1.0 if near else 0.8, 0.4)
    return S


def keeper(near):
    """The hero's body regraded to black and violet with gold kept, plus silver hair, horns, monocle, a coin halo and floating scales."""
    S = Sprite(HW, HH, seed=5, zoom=1.0)
    hero_base(S, 292, 0.78, 280, 0.45, "keep")
    hx, hy = 100 + OX, 17 + OY
    hair = ramp("#e2e0ec"); ivory = ramp("#e0d6bd"); gold = ramp("#dba63c"); glow_c = np.array([255, 214, 110.0])
    # coin halo behind the head is drawn first? the base is already pasted, so ring coins sit in front but away from the face
    ring = [(hx + 27 * math.cos(t / 24 * 6.2832), hy - 6 + 27 * math.sin(t / 24 * 6.2832)) for t in range(25)]
    S.line(ring, gold[2], 1, clip=False)
    for k in range(9):
        a_ = k / 9 * 6.2832 - 1.5708
        cx, cy = hx + 27 * math.cos(a_), hy - 6 + 27 * math.sin(a_)
        S.paint(S.ell(cx, cy, 3.1, 3.1), gold, flat=True, bias=.05); S.px(cx - 1, cy - 1, gold[5])
    S.glow(hx, hy - 6, 36, glow_c, 0.5 if not near else 0.85, 0.2)
    # horns and slicked silver hair
    for sd in (-1, 1):
        S.paint(S.limb((hx + sd * 8, hy - 9), (hx + sd * 15, hy - 19), 5, 4), ivory, tex=S.noise(.5, 3, 8), tamp=.15)
        S.paint(S.limb((hx + sd * 15, hy - 19), (hx + sd * 14, hy - 29), 4, 2.6), ivory, tex=S.noise(.5, 3, 8), tamp=.15)
        S.paint(S.limb((hx + sd * 14, hy - 29), (hx + sd * 8, hy - 36), 2.6, 1), ivory, tex=S.noise(.5, 3, 8), tamp=.15)
        for t in (.3, .6): S.line([(hx + sd * (14 + t * 2) - 2, hy - 19 - t * 12), (hx + sd * (14 + t * 2) + 2, hy - 19 - t * 12 + 2)], ivory[1], 1)
    S.paint(S.poly([(hx - 15, hy + 3), (hx - 17, hy - 9), (hx - 11, hy - 17), (hx, hy - 19), (hx + 11, hy - 17), (hx + 16, hy - 9), (hx + 15, hy + 3), (hx + 12, hy - 7), (hx + 6, hy - 10), (hx, hy - 8), (hx - 8, hy - 10), (hx - 12, hy - 5)], 2), hair, tex=S.noise(.4, 3, 4), tamp=.28)
    for k in range(7): S.line([(hx - 12 + k * 4, hy - 16 + k % 2), (hx - 13 + k * 4, hy - 6 + k % 3)], hair[1 + k % 3], 1)
    S.paint(S.poly([(hx - 13, hy + 1), (hx - 24, hy + 12), (hx - 29, hy + 40), (hx - 24, hy + 42), (hx - 19, hy + 16), (hx - 11, hy + 5)], 2), hair, tex=S.noise(.4, 4, 5), tamp=.28, bias=-.05)
    # monocle on a gold chain
    S.draw(S.ell(hx + 6, hy + 2, 4.6, 4.6) & ~S.ell(hx + 6, hy + 2, 3.3, 3.3), gold[4])
    S.line([(hx + 9, hy + 6), (hx + 12, hy + 22), (hx + 9, hy + 36)], gold[3], 1, clip=False)
    # floating scales to the right of the body
    sx, sy = 160 + OX - 12, 60 + OY - (3 if near else 0)
    S.paint(S.limb((sx, sy + 4), (sx, sy + 30), 2, 2), gold, flat=True, rim=False)
    S.paint(S.limb((sx - 17, sy + 3), (sx + 17, sy + 1), 2, 2), gold, flat=True, rim=False)
    S.paint(S.ell(sx, sy + 2, 3, 3), gold, flat=True, bias=.1)
    for (px_, py_, dy_) in ((sx - 17, sy + 3, 12), (sx + 17, sy + 1, 8)):
        S.line([(px_, py_), (px_ - 4, py_ + dy_)], gold[2], 1, clip=False); S.line([(px_, py_), (px_ + 4, py_ + dy_)], gold[2], 1, clip=False)
        S.paint(S.poly([(px_ - 6, py_ + dy_), (px_ + 6, py_ + dy_), (px_ + 4, py_ + dy_ + 3), (px_ - 4, py_ + dy_ + 3)], 1), gold, flat=True, bias=.05)
        S.paint(S.ell(px_, py_ + dy_ - 1.4, 3.4, 1.5), ramp("#ffe9a0"), flat=True, ol=False, rim=False)
    S.glow(sx, sy + 12, 24 if near else 17, glow_c, 0.8, 0.3)
    for (cx_, cy_) in (((24, 70), (30, 150), (170, 150)) if not near else ((22, 66), (30, 148), (172, 150), (16, 110), (176, 100))):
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
