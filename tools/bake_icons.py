"""Bakes cleaner large weapon images for the weapon picker: base-design icon cropped from art/icons/<id>.png (form 0), trimmed to its alpha box,
upscaled 3x (Lanczos) and unsharp-masked, with edge-bleed from neighbouring sheet rows removed. Writes art/ui/pick_<id>.png.
Run: python tools/bake_icons.py"""
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
CELL = {"claws": (246, 95), "spear": (264, 116), "hammer": (254, 116), "gun": (251, 116), "sword": (188, 88), "bow": (254, 114), "daggers": (253, 116), "whip": (253, 90)}
ICON_W = {"claws": 128, "spear": 74, "hammer": 108, "gun": 136, "sword": 48, "bow": 106, "daggers": 114, "whip": 128}
for wid, (cw, ch) in CELL.items():
    sh = Image.open(os.path.join(ROOT, "art", "icons", wid + ".png")).convert("RGBA")
    ic = sh.crop((0, 0, ICON_W[wid], ch - 14))
    a = np.array(ic)
    solid = a[..., 3] > 40
    lab, n = ndi.label(ndi.binary_dilation(solid, iterations=3))              # keep only the biggest blob: drops bleed from neighbouring rows
    if n > 1:
        sizes = ndi.sum(solid, lab, range(1, n + 1)); a[~np.isin(lab, [i + 1 for i, z in enumerate(sizes) if z >= 0.2 * sizes.max()])] = 0   # drop small bleed, keep paired pieces (daggers)
    ic = Image.fromarray(a, "RGBA")
    ic = ic.crop(ic.getbbox())
    big = ic.resize((ic.width * 3, ic.height * 3), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=2.2, percent=140, threshold=2))
    big.save(os.path.join(ROOT, "art", "ui", f"pick_{wid}.png"))
    print(wid, ic.size, "->", big.size)
