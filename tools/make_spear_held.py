"""Held spear sprite, painted in the hero's own palette and pixel size (one sprite pixel = one hero-sheet pixel on screen).

Dark navy steel shaft with a light rim, crimson-wrapped grips where the hands sit, a steel collar with a crimson gem and
backswept wings, a leaf blade with a crimson fuller, and a crimson tassel like his scarf. Tip on the right, the shaft's
axis on row AXIS. player.gd draws it at HERO_H / SHEET_H with the front hand on column GRIP (SPEAR_GRIP_PX).
Writes art/hero/spear/held.png. Run alone or from the full hero rebuild (tools/deadcells_hero.py).
"""
import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "hero", "spear", "held.png")
L, H, AXIS = 570, 60, 26
GRIP = 230                   # front hand column (the rear hand is 44 px back, tools/rig_spear.py GRIP_GAP)
BLADE = 478                  # blade starts here

INK = (6, 14, 31)
NAVY = [(15, 25, 47), (21, 34, 63), (36, 50, 86), (63, 70, 114), (75, 89, 137), (106, 125, 173), (150, 172, 218)]
CRIM = [(66, 11, 23), (86, 14, 29), (157, 20, 49), (205, 38, 70)]


def paint():
    a = np.zeros((H, L, 4), np.uint8)

    def px(x, y, c):
        if 0 <= x < L and 0 <= y < H:
            a[y, x] = (*c, 255)

    # shaft: ink edges, light rim on top, darker underside
    for x in range(12, BLADE):
        for dy, c in ((-5, INK), (-4, NAVY[5]), (-3, NAVY[4]), (-2, NAVY[3]), (-1, NAVY[2]), (0, NAVY[1]), (1, NAVY[1]), (2, NAVY[0]), (3, NAVY[0]), (4, INK)):
            px(x, AXIS + dy, c)
    # crimson wraps around both grips (diagonal bands), a little thicker than the shaft
    for x0, x1 in ((GRIP - 66, GRIP - 18), (GRIP - 6, GRIP + 22)):
        for x in range(x0, x1):
            for dy in range(-7, 7):
                c = INK if dy in (-7, 6) else (CRIM[2] if (x + dy) % 6 < 3 else CRIM[1])
                if dy in (-6, -5) and (x + dy) % 6 < 3:
                    c = CRIM[3]
                px(x, AXIS + dy, c)
    # butt spike
    for x in range(0, 14):
        h = int(round((x / 13.0) * 5))
        for dy in range(-h - 1, h + 2):
            px(x, AXIS + dy, INK if abs(dy) == h + 1 or x == 0 else (NAVY[5] if dy < 0 else NAVY[3]))
    # tassel: three crimson strips hanging back from just above the butt, like the scarf
    for sx, len_, sway in ((22, 20, 8), (26, 22, 12), (30, 18, 5)):
        for t in range(len_):
            x = sx - int(sway * (t / len_) ** 1.3)
            y = AXIS + 3 + t
            for w in range(-2, 3):
                c = INK if abs(w) == 2 or t > len_ - 2 else (CRIM[3] if w == -1 else (CRIM[2] if w == 0 else CRIM[1]))
                px(x + w, y + 3, c)
    for x in range(18, 34):
        for dy in range(-7, 7):
            px(x, AXIS + dy, INK if dy in (-7, 6) else (CRIM[3] if dy < -3 else CRIM[2]))
    # collar with gem
    for x in range(BLADE - 16, BLADE):
        for dy in range(-9, 9):
            edge = dy in (-9, 8) or x in (BLADE - 16, BLADE - 1)
            px(x, AXIS + dy, INK if edge else (NAVY[6] if dy < -5 else (NAVY[4] if dy < 0 else (NAVY[3] if dy < 4 else NAVY[1]))))
    for dy in range(-3, 3):
        for x in range(BLADE - 10, BLADE - 6):
            px(x, AXIS + dy, CRIM[3] if dy < 0 else CRIM[2])
    # backswept wings above and below the collar
    for side in (-1, 1):
        for t in range(12):
            x = BLADE - 4 - t
            y = AXIS + side * (9 + int(t * 0.9))
            for w in (0, 1, 2):
                px(x + w, y, NAVY[5] if side < 0 and w < 2 else NAVY[3])
            px(x - 1, y, INK)
            px(x + 3, y, INK)
            for w in range(-1, 4):
                px(x + w, y + side, INK)
    # leaf blade
    n = L - BLADE
    for i in range(n):
        u = i / (n - 1)
        hw = max(17.0 * math.sin(math.pi * u) ** 0.7 * (1.0 - 0.3 * u), 1.0)   # leaf: narrow neck, wide belly, sharp tip
        top, bot = int(round(-hw)), int(round(hw))
        x = BLADE + i
        for dy in range(top, bot + 1):
            if dy in (top, bot):
                c = INK
            elif dy == top + 1:
                c = NAVY[6]
            elif dy < 0:
                c = NAVY[5]
            elif abs(dy) <= 1 and 0.06 < u < 0.62:
                c = CRIM[2]
            else:
                c = NAVY[3] if dy < bot - 1 else NAVY[2]
            px(x, AXIS + dy, c)
    return Image.fromarray(a)


def run():
    out = paint()
    out.save(OUT)
    return out


if __name__ == "__main__":
    out = run()
    a = np.array(out)
    assert out.size == (L, H)
    assert a[AXIS, GRIP, 3] and a[AXIS, L - 2, 3] and a[AXIS, 2, 3], "shaft not continuous from butt to tip"
    rgb = a[..., :3][a[..., 3] > 0].astype(int)
    assert not ((rgb[:, 0] > 200) & (rgb[:, 1] > 150) & (rgb[:, 2] < 120)).any(), "no gold: the hero has none"
    print("ok", out.size)
