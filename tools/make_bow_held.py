"""Held bow sprite for the hero's bow, made from the picker art (art/ui/pick_bow.png, left untouched).

The baked gold string is removed (player.gd draws a string that pulls), the dark slab under the lower tip is dropped,
and the grey limb is recoloured to the hero's dark navy steel, the gold filigree to light steel trim, and every pixel is snapped
to his palette with an ink outline, so it reads as part of his sprite.
Writes art/hero/bow/held.png at the picker's size, so the anchors below are in its pixels (player.gd BOW_TEX_*).
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

from make_spear_held import CRIM, INK, NAVY   # the hero's palette

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "ui", "pick_bow.png")
OUT = os.path.join(ROOT, "art", "hero", "bow", "held.png")
STRING_X = (29, 41)          # columns of the baked string
STRING_Y = (62, 267)         # its rows, between the tips
TIPS = ((33, 60), (35, 270))  # where the string meets the limb tips (player.gd BOW_TEX_TOP / BOW_TEX_BOT)
GRIP = (88, 165)             # middle of the limb, where the hand holds it (player.gd BOW_TEX_GRIP)


def run():
    a = np.array(Image.open(SRC).convert("RGBA")).astype(float)
    a[STRING_Y[0]:STRING_Y[1], STRING_X[0]:STRING_X[1], 3] = 0
    rgb = a[..., :3]
    mx, mn = rgb.max(-1), rgb.min(-1)
    grey = (mx - mn) < 40                          # the limb's unsaturated grey (crimson and gold are saturated)
    a[298:, 38:][grey[298:, 38:], 3] = 0           # slab under the lower tip
    lum = rgb.mean(-1, keepdims=True) / 255.0
    steel = np.array([0.2, 0.22, 0.38]) * 255.0 * (0.45 + 1.3 * lum)
    gold = (rgb[..., 0] > rgb[..., 2] + 60) & (rgb[..., 1] > rgb[..., 2] + 30)   # gold filigree becomes light steel trim
    a[..., :3] = np.where(grey[..., None], np.clip(steel, 0, 255), rgb)
    a[..., :3] = np.where(gold[..., None], np.array(NAVY[4])[None, None] + (lum * 90.0), a[..., :3])
    # snap every pixel to the hero's palette (no dithering), then a 1 px ink outline like his sprite
    pal = np.array([INK] + NAVY + CRIM, float)
    flat = a[..., :3].reshape(-1, 3)
    idx = ((flat[:, None, :] - pal[None]) ** 2).sum(-1).argmin(1)
    a[..., :3] = pal[idx].reshape(a.shape[:2] + (3,))
    solid = a[..., 3] > 60
    lab, n = ndi.label(solid, structure=np.ones((3, 3)))
    if n:
        sizes = ndi.sum(solid, lab, range(1, n + 1))
        solid &= np.isin(lab, [i + 1 for i, c in enumerate(sizes) if c >= 12])   # loose specks
    a[..., 3] = np.where(solid, 255, 0)
    ring = ndi.binary_dilation(solid) & ~solid
    a[ring] = (*INK, 255)
    a[STRING_Y[0]:STRING_Y[1], STRING_X[0]:STRING_X[1], 3] = 0    # keep the string gap clear of the new outline
    out = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    out.save(OUT)
    return out


if __name__ == "__main__":
    out = run()
    a = np.array(out)
    assert out.size == Image.open(SRC).size
    assert (a[STRING_Y[0]:STRING_Y[1], STRING_X[0]:STRING_X[1], 3] == 0).all(), "string left in"
    assert a[GRIP[1], GRIP[0] - 8:GRIP[0] + 8, 3].max() > 40, "grip not on the limb"
    print("ok", out.size)
