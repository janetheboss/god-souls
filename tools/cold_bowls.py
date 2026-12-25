"""The painted fire bowls without their flames, for those that stand at a wall: the game lights a living one over them (Dressing._flame).
Run: python tools/cold_bowls.py   -> art/props/real/f<art>_brazier_cold.png
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import install_world_real as w


def cold(im, hi_, dif):
    a = np.asarray(im.convert("RGBA")).astype(float); hi, lo = a[..., :3].max(-1), a[..., :3].min(-1); H, W = hi.shape
    hot = (hi > hi_) & ((hi - lo) > dif) & (a[..., 3] > 12); wide = np.where((a[..., 3] > 120).sum(1) > W * 0.55)[0]; rim = wide[0] if len(wide) else H // 3     # the first wide row is the bowl's lip
    top = np.zeros_like(hot); top[:rim + int(H * .02)] = True; a[..., 3] = np.where(top & ndi.binary_dilation(hot, iterations=9), 0, a[..., 3])
    lab, n = ndi.label(a[..., 3] > 60); s = ndi.sum(a[..., 3] > 60, lab, range(1, n + 1)); a[..., 3] *= ndi.binary_dilation(lab == int(np.argmax(s)) + 1, iterations=2)
    return Image.fromarray(a.astype("uint8"))


if __name__ == "__main__":
    for i in (0, 1, 4, 6, 7, 10, 11, 13, 15, 16):
        im = cold(w.src("prop", f"f{i}_brazier"), *((70, 38) if i in (6, 7) else (120, 70))); im = im.crop(im.getbbox())
        w.save(w.fit(im, h=360), "props", "real", f"f{i}_brazier_cold.png")
