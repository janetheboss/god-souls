"""Wager Tree prop (art/props/tree.png): the old crimson-leaf tree redrawn as a gnarled blood-tree with exposed roots, glowing veins,
dense leaf clusters and hanging wager-coins, painted with pixel_paint at 2x density. Run: python tools/gen_tree.py"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from pixel_paint import Sprite, ramp

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "props", "tree.png")


def leaves(S, cx, cy, rx, ry, n, pal, seed):
    """Cluster of lance-shaped leaves, lit from the upper left, darker toward the lower right and the centre."""
    r = np.random.default_rng(seed)
    for _ in range(n):
        a = r.random() * 6.2832; d = math.sqrt(r.random())
        x, y = cx + math.cos(a) * rx * d, cy + math.sin(a) * ry * d
        light = (-(x - cx) / rx * 0.55 - (y - cy) / ry * 0.83)
        idx = int(np.clip(round(2.4 + light * 2.6 + r.normal(0, .8)), 0, 6))
        ang = r.random() * 6.2832; L = 3.6 + r.random() * 2.6; w = 1.5 + r.random() * .8
        ca, sa = math.cos(ang), math.sin(ang)
        pts = [(x + px * ca - py * sa, y + px * sa + py * ca) for px, py in ((0, -L), (w, 0), (0, L * .6), (-w, 0))]
        S.draw(S.poly(pts), pal[idx])
        if r.random() < .12: S.px(x, y, pal[6])
    return


def tree():
    S = Sprite(150, 230, seed=12, zoom=2.0); S.cs = 0.3
    bark = ramp("#4a2522"); bark_d = ramp("#241012"); leaf = ramp("#c4222f", 7); ember = np.array([255, 120, 60.0]); gold = ramp("#e0ad43")
    wood = S.noise(0.7, 5, 1) * 0.7 + S.noise(2, 2, 2) * 0.3
    # ground glow and roots
    S.glow(75, 220, 46, ember, .45, 0.0)
    for (pts, wd) in (([(75, 212), (58, 218), (40, 222), (22, 226)], [20, 13, 8, 3]), ([(75, 212), (92, 219), (110, 222), (130, 226)], [20, 13, 8, 3]),
                      ([(72, 214), (62, 224), (52, 230)], [16, 8, 3]), ([(78, 214), (88, 224), (100, 230)], [16, 8, 3])):
        S.paint(S.chain(pts, wd), bark_d, tex=wood, tamp=.2)
        S.line([(p[0], p[1] - 1) for p in pts[1:]], ember * .8, 1, clip=True)
    # trunk: twisting column with a flared base
    trunk = [(75, 218), (69, 196), (78, 168), (70, 138), (77, 108), (75, 90)]
    S.paint(S.chain(trunk, [40, 29, 24, 20, 16, 12]), bark, tex=wood + S.noise(.6, .6, 3) * .3, tamp=.24)
    for k in range(5):                                           # spiral grooves + glowing blood-veins
        pts = [(75 + 12 * math.sin(t * .9 + k * 1.3) * (1 - t * .05), 214 - t * 12) for t in range(10)]
        S.line(pts, bark_d[0], 1)
        if k % 2 == 0: S.line([(x + 1, y) for x, y in pts], ember * (.7 + .1 * k), 1)
    for (kx, ky) in ((72, 190), (79, 150), (73, 122)): S.paint(S.ell(kx, ky, 4, 5), bark_d, flat=True, bias=-.1); S.px(kx - 1, ky - 1, ember)
    # major branches reaching out, each with twigs
    branches = [([(76, 112), (60, 98), (44, 86), (26, 70)], [14, 11, 8, 4]), ([(72, 140), (54, 132), (36, 124), (18, 112)], [13, 10, 7, 3]),
                ([(77, 110), (94, 96), (112, 84), (128, 66)], [14, 11, 8, 4]), ([(76, 142), (94, 134), (114, 126), (132, 112)], [13, 10, 7, 3]),
                ([(76, 100), (72, 78), (78, 56), (74, 34)], [14, 11, 8, 4])]
    for pts, wd in branches:
        S.paint(S.chain(pts, wd), bark, tex=wood, tamp=.22)
        S.line([(p[0] + 1, p[1]) for p in pts[:-1]], ember * .75, 1)
        for i, (x, y) in enumerate(pts[1:], 1):
            sd = -1 if pts[-1][0] < 75 else 1
            S.line([(x, y), (x + sd * 7, y - 7 - i), (x + sd * 11, y - 10 - 2 * i)], bark[3], 1, clip=False)
            S.line([(x, y), (x - sd * 3, y - 8), (x - sd * 6, y - 12 - i)], bark[2], 1, clip=False)
    # dense foliage clusters: a dark under-mass, then lit leaves on top
    clumps = [(26, 62, 22, 15, 3), (44, 40, 20, 14, 4), (74, 26, 24, 16, 5), (106, 44, 22, 15, 6), (128, 60, 20, 14, 7), (18, 108, 20, 13, 8),
              (132, 106, 20, 13, 9), (52, 78, 18, 12, 10), (98, 76, 18, 12, 11), (75, 56, 18, 12, 12)]
    for (cx, cy, rx, ry, sd) in clumps:
        S.paint(S.ell(cx, cy, rx * .9, ry * .9), ramp("#5e1018"), tex=S.noise(1, 1, sd) * .3, tamp=.2, bias=-.1)
    for (cx, cy, rx, ry, sd) in clumps:
        leaves(S, cx, cy, rx, ry, 150, leaf, sd * 31)
    # hanging wager-coins on threads, glowing embers, falling petals
    for (hx, hy, ln) in ((44, 84, 22), (108, 82, 26), (76, 100, 20), (22, 112, 16), (130, 110, 18)):
        S.line([(hx, hy), (hx + 1, hy + ln)], gold[2], 1, clip=False)
        S.paint(S.ell(hx + 1, hy + ln + 3, 3.4, 3.4), gold, flat=True, bias=.05); S.px(hx, hy + ln + 1.4, gold[5]); S.glow(hx + 1, hy + ln + 3, 10, np.array([255, 190, 90.0]), .8, .3)
    S.glow(75, 60, 70, np.array([255, 60, 70.0]), .5, .0)
    r = np.random.default_rng(5)
    for _ in range(26):
        x, y = 15 + r.random() * 120, 70 + r.random() * 150
        S.px(x, y, leaf[5] if r.random() < .6 else ember)
    S.specks(S.a, [ember, leaf[6], gold[4]], 40, seed=2)
    return S


if __name__ == "__main__":
    im = tree().finish(1)
    im.save(OUT)
    print(im.size)
