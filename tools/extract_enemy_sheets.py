"""Cuts the supplied floor-1 enemy boards (art/source/enemies_sheet1/2.webp, originals untouched) into per-frame transparent PNGs.
Each panel is cropped, the near-black background is removed (hull = non-black pixels closed + hole-filled, soft glow ring), and every separate
figure becomes one frame, numbered left-to-right/top-to-bottom. Output: tools/_x/<enemy>/NN.png plus a numbered contact sheet per enemy.
Run: python tools/extract_enemy_sheets.py"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "art", "source")
OUT = os.path.join(ROOT, "tools", "_x")
# (sheet, enemy id, panel x0,y0,x1,y1) - title bar (top 58 px) is skipped below
PANELS = [
    (1, "ash_thrall", 0, 0, 736, 646), (1, "soul_wraith", 740, 0, 1536, 646), (1, "gate_hound", 0, 650, 1536, 1024),
    (2, "cinder_archer", 0, 0, 696, 416), (2, "abyssal_brute", 700, 0, 1536, 416), (2, "cursed_sentinel", 0, 420, 556, 726),
    (2, "spawnling", 560, 420, 976, 726), (2, "soul_leaper", 980, 420, 1536, 726), (2, "infernal_slime", 0, 730, 656, 1024), (2, "voidbeast", 660, 730, 1536, 1024),
]


def split_gaps(m, minarea=500, gap=3):
    """Recursively split a boolean mask at empty column/row gaps (touching panels' figures); returns list of (y0,y1,x0,x1) boxes."""
    for axis in (1, 0):
        proj = m.any(axis=0) if axis == 1 else m.any(axis=1)
        idx = np.flatnonzero(proj)
        if len(idx) == 0: return []
        cuts = [i for i in range(1, len(idx)) if idx[i] - idx[i - 1] > gap]
        if cuts:
            out = []; start = 0
            for c in cuts + [len(idx)]:
                lo, hi = idx[start], idx[c - 1] + 1; start = c
                sub = m[:, lo:hi] if axis == 1 else m[lo:hi, :]
                for (a, b, cc, d) in split_gaps(sub, minarea, gap):
                    out.append((a, b, cc + lo, d + lo) if axis == 1 else (a + lo, b + lo, cc, d))
            return out
    return [(0, m.shape[0], 0, m.shape[1])] if m.sum() >= minarea else []


def cut(img, box):
    x0, y0, x1, y1 = box
    a = np.array(img.crop((x0 + 6, y0 + 58, x1 - 6, y1 - 6)).convert("RGB"))
    mx = a.max(axis=2)
    solid = mx > 18
    solid = ndi.binary_closing(solid, iterations=2)
    solid = ndi.binary_fill_holes(solid)
    solid = ndi.binary_opening(solid, iterations=1)
    lab, n = ndi.label(ndi.binary_dilation(solid, iterations=5))              # merge weapons/limbs into one figure
    frames = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        if h < 24 or w < 24 or (lab[sl] == i + 1).sum() < 500: continue
        region = (lab[sl] == i + 1)
        for (b0, b1, c0, c1) in split_gaps(solid[sl] & region):
            sub = (slice(sl[0].start + b0, sl[0].start + b1), slice(sl[1].start + c0, sl[1].start + c1))
            add(sub, a, mx, solid, frames)
    frames.sort(key=lambda f: (round(f[0][0] / 90), f[0][1]))
    return [f[1] for f in frames]


def add(sl, a, mx, solid, frames):
    hull = solid[sl]
    glow = ndi.binary_dilation(hull, iterations=4)
    alpha = np.where(hull, 255, np.clip((mx[sl].astype(float) - 14) * 7, 0, 255) * glow).astype(np.uint8)
    frames.append(((sl[0].start, sl[1].start), Image.fromarray(np.dstack([a[sl], alpha]), "RGBA")))


def main():
    sheets = {n: Image.open(os.path.join(SRC, f"enemies_sheet{n}.webp")) for n in (1, 2)}
    for sh, eid, *box in PANELS:
        fr = cut(sheets[sh], box)
        d = os.path.join(OUT, eid); os.makedirs(d, exist_ok=True)
        for i, f in enumerate(fr): f.save(os.path.join(d, f"{i:02d}.png"))
        cols = 8; cw = max(f.width for f in fr) + 8; ch = max(f.height for f in fr) + 20
        cs = Image.new("RGBA", (cw * cols, ch * ((len(fr) + cols - 1) // cols)), (60, 55, 60, 255))
        dr = ImageDraw.Draw(cs)
        for i, f in enumerate(fr):
            x, y = (i % cols) * cw, (i // cols) * ch
            cs.alpha_composite(f, (x + 4, y + 16)); dr.text((x + 4, y + 2), str(i), fill=(255, 255, 0, 255))
        cs.save(os.path.join(OUT, f"{eid}_sheet.png")); print(eid, len(fr), "frames")


if __name__ == "__main__":
    main()
