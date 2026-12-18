"""Cleans ComfyUI renders (tools/_gen) into game sprites: removes the flat background (colour sampled from the border), keeps the main
object (largest pieces, holes filled, soft 2 px edge), trims, and scales so the longest side is `size` px.
Usage: python tools/cut_generated.py <render.png> <out.png> <size> [noblack]"""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi


def cut(src, size, drop_black=False, trim=True):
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
    fg &= d > 14                                   # enclosed background (e.g. between a bow and its string) stays transparent
    if drop_black:                                 # no black pixels: near-black areas are lifted to a dark steel tone, shapes kept whole
        v = a.max(-1, keepdims=True)
        t = np.clip(1.0 - v / 70.0, 0, 1)
        a = a + (np.array([86.0, 78.0, 84.0]) - a) * t
    soft = ndi.gaussian_filter(fg.astype(float), 0.8)
    alpha = (np.clip(soft * 1.6 - 0.3, 0, 1) * 255).astype(np.uint8)
    rgba = Image.fromarray(np.dstack([a.astype(np.uint8), alpha]), "RGBA")
    if trim:
        rgba = rgba.crop(rgba.getbbox())
    if size <= 0:                                  # native size (callers that need several frames at one scale)
        return rgba
    k = size / max(rgba.size)
    out = rgba.resize((max(1, round(rgba.width * k)), max(1, round(rgba.height * k))), Image.LANCZOS)
    out = out.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))
    if drop_black:                                 # resizing and sharpening re-darken edges: lift them again, drop faint black fringe
        o = np.array(out).astype(float)
        dark = o[..., :3].max(-1) < 50
        o[..., 3] = np.where(dark & (o[..., 3] < 200), 0, o[..., 3])
        o[..., :3] = np.where(dark[..., None], np.maximum(o[..., :3], [62.0, 56.0, 60.0]), o[..., :3])
        out = Image.fromarray(o.astype(np.uint8), "RGBA")
        assert not ((np.array(out)[..., :3].max(-1) < 50) & (np.array(out)[..., 3] > 0)).any()
    return out


if __name__ == "__main__":
    cut(sys.argv[1], int(sys.argv[3]), len(sys.argv) > 4 and sys.argv[4] == "noblack").save(sys.argv[2])
