"""Bow aim body: the hero's standing bow pose (art/hero/bow/light_00.png) with the old muddy bow cut away
(everything in front of the bow hand above the legs). The game draws a crisp bow, string and arrow over it (player.gd _draw_bow).
Writes art/hero/bow/aim_00.png. Runs at the end of a full hero rebuild (tools/deadcells_hero.py with no arguments)."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GRIP_X, LEG_Y = 101, 86   # bow hand column, top of the legs (frame px); player.gd BOW_GRIP must match


def aim_body(im):
    a = np.array(im.convert("RGBA"))
    a[:LEG_Y, GRIP_X:, 3] = 0
    lab, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    sizes = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    for i, sz in enumerate(sizes):
        if sz < 12:   # crumbs left floating by the cut
            a[lab == i + 1, 3] = 0
    return Image.fromarray(a)


def run():
    src = os.path.join(ROOT, "art", "hero", "bow", "light_00.png")
    aim_body(Image.open(src)).save(os.path.join(ROOT, "art", "hero", "bow", "aim_00.png"))
    print("bow aim body written")


if __name__ == "__main__":
    run()
