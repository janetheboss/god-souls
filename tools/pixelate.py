"""Pixel-art pass for the Hades-style renders so they sit with the hero's pixel look: each image is reduced to a coarse pixel grid
(block = source px per art pixel), its colours quantised to a small palette without dithering, alpha made hard, a 1-art-pixel dark
outline added, then scaled back up with nearest-neighbour so the game draws it at the same size. Works in place; run it after the
install scripts (running it twice re-quantises an already pixelated image, which is harmless but not needed).
Usage: python tools/pixelate.py <block> <file.png> [...]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

INK = (20, 10, 16)


def pixelate(im, block, colors=40):
    im = im.convert("RGBA")
    w, h = im.size
    sw, sh = max(1, round(w / block)), max(1, round(h / block))
    small = im.resize((sw, sh), Image.BOX)
    a = np.array(small)
    solid = a[..., 3] > 110
    rgb = Image.fromarray(a[..., :3]).quantize(colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = np.dstack([np.array(rgb), np.where(solid, 255, 0)]).astype(np.uint8)
    ring = ndi.binary_dilation(solid) & ~solid          # 1-art-pixel ink outline, like the hero's
    out[ring] = (*INK, 255)
    return Image.fromarray(out, "RGBA").resize((sw * block, sh * block), Image.NEAREST).resize((w, h), Image.NEAREST)


if __name__ == "__main__":
    b = int(sys.argv[1])
    for f in sys.argv[2:]:
        pixelate(Image.open(f), b).save(f)
    print(len(sys.argv) - 2, "images pixelated, block", b)
