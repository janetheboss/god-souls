"""Cuts the supplied hammer attack sheet (art/source/hammer_sheet.webp) into aligned frames art/hero/hammer/<attack>_NN.png.
Each attack panel is split at hand-measured slot boundaries (the figures overlap with their effects, so automatic splitting merges them); inside a slot the
black background is removed (non-black hull, closed + hole-filled, soft glow edge, stray bits from neighbouring slots dropped). All frames of one attack
share a canvas whose bottom edge is the panel's ground line and whose centre is the slot centre, so the hero never jitters between frames.
Run: python tools/extract_sword_attacks.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "hero", "hammer")
# attack -> (panel top y, bottom y, [slot x boundaries])
ATT = {
    "basic": (240, 432, [12, 180, 315, 445, 600, 800]),
    "heavy": (240, 432, [815, 975, 1135, 1330, 1525]),
    "spin": (485, 625, [12, 150, 335, 490, 650, 800]),
    "dash": (670, 795, [12, 190, 385, 545, 795]),
    "quake": (845, 1000, [12, 190, 300, 590, 840]),
}
im = np.array(Image.open(os.path.join(ROOT, "art", "source", "hammer_sheet.webp")).convert("RGB"))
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
    slots = list(zip(xs[:-1], xs[1:]))
    cw = max(b - a_ for a_, b in slots)
    bottoms = []
    for (xa, xb) in slots:
        lab, n = ndi.label(solid[:, xa:xb])
        keep = np.isin(lab, [i + 1 for i, s in enumerate(ndi.sum(solid[:, xa:xb], lab, range(1, n + 1))) if s >= 500])
        if keep.any(): bottoms.append(np.where(keep.any(axis=1))[0].max())
    base = int(np.percentile(bottoms, 70)) + 3                 # ground line shared by the whole attack
    base = min(base, y1 - y0 - 1)
    ch = base + 1
    for k, (xa, xb) in enumerate(slots):
        lab, n = ndi.label(solid[:, xa:xb])
        keep = np.isin(lab, [i + 1 for i, s in enumerate(ndi.sum(solid[:, xa:xb], lab, range(1, n + 1))) if s >= 500])
        keep = ndi.binary_dilation(keep, iterations=3)
        rgba = np.dstack([a[:, xa:xb], np.where(keep, alpha_full[:, xa:xb], 0)])[:ch]
        cv = np.zeros((ch, cw, 4), np.uint8)
        ox = (cw - (xb - xa)) // 2
        cv[:, ox:ox + (xb - xa)] = rgba
        Image.fromarray(cv, "RGBA").save(os.path.join(OUT, f"{name}_{k:02d}.png"))
    print(name, len(slots), "frames, canvas", (cw, ch), "ground", base)
