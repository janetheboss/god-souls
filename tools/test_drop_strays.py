"""Self-check for deadcells_hero.drop_strays: a clipped neighbour fragment hanging on a thin neck goes, the hero and a thin blade stay.
Run: python tools/test_drop_strays.py"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from PIL import Image
from deadcells_hero import drop_strays

a = np.zeros((120, 200, 4), np.uint8)
a[30:110, 60:110] = (80, 60, 120, 255)     # hero
a[20:60, 108:111] = (200, 200, 220, 255)   # thin bright blade on him
a[50:80, 185:200] = (80, 60, 120, 255)     # neighbour fragment, straight clipped side
a[60:63, 110:185] = (80, 60, 120, 255)     # thin neck joining them
b = np.array(drop_strays(Image.fromarray(a)))[..., 3] > 0
assert b[70, 80] and b[25, 109] and not b[65, 192], "drop_strays self-check failed"
print("ok")
