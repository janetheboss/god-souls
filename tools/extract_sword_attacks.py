"""Cuts the supplied sword attack sheet (art/source/sword_attacks.webp) into aligned frames art/hero/sword/<attack>_NN.png.
Each attack panel is split at hand-measured slot boundaries (the figures overlap with their effects, so automatic splitting merges them); inside a slot the
black background is removed (non-black hull, closed + hole-filled, soft glow edge, stray bits from neighbouring slots dropped). All frames of one attack
share a canvas whose bottom edge is the panel's ground line and whose centre is the slot centre, so the hero never jitters between frames.
Run: python tools/extract_sword_attacks.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import sys
sys.path.insert(0, os.path.dirname(__file__))
import hero_cut

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "hero", "sword")
# attack -> (panel top y, bottom y, [slot x boundaries])
ATT = {
    "light": (40, 252, [10, 120, 235, 350, 490, 615, 740, 855]),
    "heavy": (40, 252, [872, 1000, 1120, 1340, 1430, 1530]),
    "upward": (300, 510, [10, 150, 310, 450, 690, 815]),
    "downward": (300, 510, [830, 970, 1120, 1375, 1530]),
    "spin": (556, 735, [8, 170, 325, 470, 630, 725, 830]),
    "dash": (556, 735, [842, 985, 1105, 1250, 1385, 1530]),
    "air": (778, 1008, [8, 160, 300, 460, 620, 790]),
    "special": (778, 1008, [805, 960, 1135, 1330, 1530]),
}
im = np.array(Image.open(os.path.join(ROOT, "art", "source", "sword_attacks.webp")).convert("RGB"))
os.makedirs(OUT, exist_ok=True)
for name, (y0, y1, xs) in ATT.items():
    a = im[y0:y1]
    mx = a.max(axis=2)
    solid = ndi.binary_opening(ndi.binary_fill_holes(ndi.binary_closing(mx > 18, iterations=2)), iterations=1)
    solid &= ndi.binary_dilation(ndi.binary_fill_holes(ndi.binary_closing(mx > 45, iterations=5)), iterations=10)   # drop background haze far from the figure's lit detail
    alpha_full = np.where(solid, 255, np.clip((mx.astype(float) - 30) * 6, 0, 255) * ndi.binary_dilation(solid, iterations=3)).astype(np.uint8)
    hero_cut.cut_panel(a, xs, solid, alpha_full, y1 - y0, OUT, name)   # whole figures, no slot clipping, no ground line
