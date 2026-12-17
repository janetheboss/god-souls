"""Cuts the supplied 12-frame run sheet (art/source/hero_run.webp, 6x2 grid on black) into art/hero/sheet/run_00..11.png.
Background is removed (non-black hull, closed + hole-filled, soft glow edge). Frames keep their grid position, so the natural bob/airborne
motion is preserved, then all are cropped to one shared box. Run: python tools/extract_hero_run.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
im = np.array(Image.open(os.path.join(ROOT, "art", "source", "hero_run.webp")).convert("RGB"))
H, W = im.shape[:2]
mx = im.max(axis=2)
solid = ndi.binary_fill_holes(ndi.binary_closing(mx > 16, iterations=2))
solid = ndi.binary_opening(solid, iterations=1)
lab, n = ndi.label(solid)
sizes = ndi.sum(solid, lab, range(1, n + 1))
solid = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 400])          # drop specks between frames
glow = ndi.binary_dilation(solid, iterations=3)
alpha = np.where(solid, 255, np.clip((mx.astype(float) - 12) * 8, 0, 255) * glow).astype(np.uint8)
rgba = np.dstack([im, alpha])
cw, ch = W // 6, H // 2
cells = []
for i in range(12):
    r, c = divmod(i, 6)
    cells.append(rgba[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw])
ys, xs = np.where(np.max([c[..., 3] for c in cells], axis=0) > 0)
y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
out = os.path.join(ROOT, "art", "hero", "sheet"); os.makedirs(out, exist_ok=True)
for i, c in enumerate(cells):
    Image.fromarray(c[y0:y1, x0:x1], "RGBA").save(os.path.join(out, f"run_{i:02d}.png"))
print("run frames", len(cells), "canvas", (x1 - x0, y1 - y0))
