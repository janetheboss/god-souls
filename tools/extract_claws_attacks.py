"""Cuts the supplied claws attack sheet (art/source/claws_sheet.webp) into aligned frames art/hero/claws/<attack>_NN.png.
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
OUT = os.path.join(ROOT, "art", "hero", "claws")
# attack -> (panel top y, bottom y, [slot x boundaries])
ATT = {
    "light": (395, 517, [10, 125, 235, 350, 465, 580, 680, 835]),
    "heavy": (395, 517, [850, 975, 1120, 1260, 1385, 1525]),
    "dash": (250, 352, [760, 935, 1115, 1290, 1525]),
    "burst": (700, 822, [1035, 1170, 1525]),
}
im = np.array(Image.open(os.path.join(ROOT, "art", "source", "claws_sheet.webp")).convert("RGB"))
os.makedirs(OUT, exist_ok=True)
for name, (y0, y1, xs) in ATT.items():
    a = im[y0:y1]
    mx = a.max(axis=2)
    closed = ndi.binary_closing(mx > 18, iterations=2)
    holes, hn = ndi.label(ndi.binary_fill_holes(closed) & ~closed)
    big = np.isin(holes, [i + 1 for i, v in enumerate(ndi.sum(holes > 0, holes, range(1, hn + 1))) if v > 1500])   # a big enclosed hole is background inside a slash arc, not armour
    solid = ndi.binary_opening(ndi.binary_fill_holes(closed) & ~big, iterations=1)
    solid &= ndi.binary_dilation(ndi.binary_fill_holes(ndi.binary_closing(mx > 45, iterations=5)), iterations=10)   # drop background haze far from the figure's lit detail
    alpha_full = np.where(solid, 255, np.clip((mx.astype(float) - 30) * 6, 0, 255) * ndi.binary_dilation(solid, iterations=3)).astype(np.uint8)
    hero_cut.cut_panel(a, xs, solid, alpha_full, y1 - y0, OUT, name)   # whole figures, no slot clipping, no ground line
