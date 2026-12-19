"""Held gun sprite (the Godslayer: a long six-chamber revolver-rifle), painted in the hero's palette at his pixel size.

Muzzle on the right, the barrel's line on row AXIS. The front hand holds the wrapped foregrip (column FORE), the rear hand
the crimson grip (HANDLE: 28 px back and 7 below the barrel line, tools/rig_spear.py GUN_READY gap / drop).
player.gd draws it from the rig's hand and uses MUZZLE / PORT for the blast and the spent shells.
Writes art/hero/gun/held.png. Run alone or from the full hero rebuild (tools/deadcells_hero.py).
"""
import os

import numpy as np
from PIL import Image

from make_spear_held import CRIM, INK, NAVY

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "hero", "gun", "held.png")
L, H, AXIS = 124, 40, 14
FORE, HANDLE = 74, 46
MUZZLE = (123, AXIS)
PORT = (52, AXIS - 7)


def paint():
    a = np.zeros((H, L, 4), np.uint8)

    def px(x, y, c):
        if 0 <= x < L and 0 <= y < H:
            a[y, x] = (*c, 255)

    def box(x0, x1, y0, y1, shade):
        for x in range(x0, x1):
            for y in range(y0, y1):
                px(x, y, INK if x in (x0, x1 - 1) or y in (y0, y1 - 1) else shade(x, y))

    # stock: tapers back, crimson inlay line
    for x in range(0, 32):
        top = AXIS - 3 + int((32 - x) * 0.05)
        bot = AXIS + 4 + int((32 - x) * 0.28)
        for y in range(top, bot + 1):
            c = INK if y in (top, bot) or x == 0 else (NAVY[3] if y == top + 1 else (CRIM[2] if y == (top + bot) // 2 and 3 < x < 28 else NAVY[1]))
            px(x, AXIS + (y - AXIS), c)
    # receiver and hammer spur
    box(30, 46, AXIS - 6, AXIS + 4, lambda x, y: NAVY[4] if y < AXIS - 3 else NAVY[2])
    box(32, 37, AXIS - 10, AXIS - 5, lambda x, y: NAVY[5])
    # grip: slants down and back, crimson with a dark edge
    for t in range(0, 18):
        y = AXIS + 3 + t
        x0 = HANDLE - 6 - int(t * 0.45)
        for x in range(x0, x0 + 11):
            c = INK if x in (x0, x0 + 10) or t == 17 else (CRIM[3] if x == x0 + 2 else (CRIM[2] if (x + t) % 5 else CRIM[1]))
            px(x, y, c)
    # trigger guard
    for x in range(HANDLE + 4, HANDLE + 12):
        px(x, AXIS + 9, INK)
    for y in range(AXIS + 4, AXIS + 10):
        px(HANDLE + 12, y, INK)
    # cylinder with crimson chambers
    box(46, 64, AXIS - 8, AXIS + 6, lambda x, y: NAVY[5] if y < AXIS - 5 else (NAVY[3] if y < AXIS + 2 else NAVY[1]))
    for cx in (50, 55, 60):
        for dy in (-3, 2):
            px(cx, AXIS + dy, CRIM[3] if dy < 0 else CRIM[2])
            px(cx + 1, AXIS + dy, CRIM[2])
    # barrel: long, rimmed on top
    for x in range(64, L - 5):
        for dy, c in ((-5, INK), (-4, NAVY[5]), (-3, NAVY[4]), (-2, NAVY[3]), (-1, NAVY[2]), (0, NAVY[1]), (1, NAVY[1]), (2, NAVY[0]), (3, INK)):
            px(x, AXIS + dy, c)
    # under-barrel foregrip, crimson wrapped
    box(FORE - 8, FORE + 8, AXIS + 3, AXIS + 9, lambda x, y: CRIM[2] if (x + y) % 4 < 2 else CRIM[1])
    # muzzle ring and front sight
    box(L - 7, L, AXIS - 7, AXIS + 5, lambda x, y: NAVY[5] if y < AXIS - 2 else NAVY[2])
    box(L - 16, L - 12, AXIS - 8, AXIS - 4, lambda x, y: CRIM[3])
    return Image.fromarray(a)


def run():
    out = paint()
    out.save(OUT)
    return out


if __name__ == "__main__":
    out = run()
    a = np.array(out)
    assert out.size == (L, H)
    assert a[AXIS, MUZZLE[0], 3] and a[AXIS + 7, HANDLE, 3] and a[AXIS + 5, FORE, 3], "muzzle, grip and foregrip must be solid"
    print("ok", out.size)
