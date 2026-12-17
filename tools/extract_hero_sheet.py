"""Cuts the supplied idle/walk sheet (art/source/hero_idle_walk.webp, alpha already clean) into art/hero/sheet/idle_00..07.png and walk_00..11.png.
Frames keep a shared canvas per set with feet on the bottom edge and body centred, so swapping frames never jitters. Run: python tools/extract_hero_sheet.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
im = Image.open(os.path.join(ROOT, "art", "source", "hero_idle_walk.webp")).convert("RGBA")
a = np.array(im)[..., 3] > 40
lab, n = ndi.label(ndi.binary_dilation(a, iterations=3))
boxes = []
for i, sl in enumerate(ndi.find_objects(lab)):
    h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
    if h < 120 or w < 50: continue            # banners are short; sprites are tall
    cy = (sl[0].start + sl[0].stop) / 2
    boxes.append((cy, sl[1].start, sl[0], sl[1], i + 1))
rows = {"idle": [], "walk": []}
for b in boxes:
    rows["idle" if b[0] < 380 else "walk"].append(b)
out = os.path.join(ROOT, "art", "hero", "sheet"); os.makedirs(out, exist_ok=True)
for name, bl in rows.items():
    bl.sort(key=lambda b: (round(b[0] / 150), b[1]))
    frames = []
    for cy, x, sy, sx, lb in bl:
        m = (lab[sy, sx] == lb) | ndi.binary_dilation(a[sy, sx], iterations=1)
        rgba = np.array(im)[sy, sx].copy(); rgba[~(a[sy, sx])] = 0
        frames.append(Image.fromarray(rgba, "RGBA"))
    cw = max(f.width for f in frames) + 8; ch = max(f.height for f in frames) + 8
    for i, f in enumerate(frames):
        cv = Image.new("RGBA", (cw, ch), (0, 0, 0, 0)); cv.alpha_composite(f, ((cw - f.width) // 2, ch - 4 - f.height)); cv.save(os.path.join(out, f"{name}_{i:02d}.png"))
    print(name, len(frames), (cw, ch))
