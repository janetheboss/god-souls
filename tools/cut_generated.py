"""Cleans ComfyUI renders (tools/_gen) into game sprites: removes the flat background (colour sampled from the border), keeps the main
object (largest pieces, holes filled, soft 2 px edge), trims, and scales so the longest side is `size` px.
Usage: python tools/cut_generated.py <render.png> <out.png> <size>"""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi


def cut(src, size):
    im = Image.open(src).convert("RGB"); a = np.array(im).astype(float)
    border = np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)])
    bg = np.median(border, axis=0)
    d = np.sqrt(((a - bg) ** 2).sum(-1))
    fg = ndi.binary_opening(d > 26, iterations=1)
    fg = ndi.binary_fill_holes(ndi.binary_closing(fg, iterations=2))
    lab, n = ndi.label(fg)
    if n == 0: raise ValueError("nothing found in " + src)
    sizes = ndi.sum(fg, lab, range(1, n + 1))
    fg = np.isin(lab, [i + 1 for i, z in enumerate(sizes) if z >= 0.08 * sizes.max()])
    soft = ndi.gaussian_filter(fg.astype(float), 0.8)
    alpha = (np.clip(soft * 1.6 - 0.3, 0, 1) * 255).astype(np.uint8)
    rgba = Image.fromarray(np.dstack([a.astype(np.uint8), alpha]), "RGBA")
    rgba = rgba.crop(rgba.getbbox())
    k = size / max(rgba.size)
    out = rgba.resize((max(1, round(rgba.width * k)), max(1, round(rgba.height * k))), Image.LANCZOS)
    return out.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))


if __name__ == "__main__":
    cut(sys.argv[1], int(sys.argv[3])).save(sys.argv[2])
