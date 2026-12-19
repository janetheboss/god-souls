"""Held spear sprite for the hero's spear attacks, made from the picker art (art/ui/pick_spear.png, left untouched).

The diagonal picker spear is turned to lie flat (tip right, axis through the middle row), and its shaft is lengthened
into a long spear (head and tassel keep their shape). player.gd draws it in the hero's hand (SPEAR_* constants).
Writes art/hero/spear/held.png. Run alone or from the full hero rebuild (tools/deadcells_hero.py).
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "ui", "pick_spear.png")
OUT = os.path.join(ROOT, "art", "hero", "spear", "held.png")
LENGTH = 380        # output length in px (drawn at half size: 190 world px)
SHAFT_GROW = 2.8    # the shaft (between tassel and blade guard) grows by this much


def flatten(im):
    """Rotate so the principal axis of the opaque pixels is horizontal, tip (upper end) on the right; crop to it."""
    a = np.array(im)[..., 3] > 40
    ys, xs = np.nonzero(a)
    pts = np.stack([xs, ys], 1).astype(float)
    pts -= pts.mean(0)
    _, _, vt = np.linalg.svd(pts, full_matrices=False)
    vx, vy = vt[0]
    if vy > 0:      # point the axis at the upper end (the blade)
        vx, vy = -vx, -vy
    ang = np.degrees(np.arctan2(-vy, vx))   # PIL rotates counter-clockwise for positive degrees
    flat = im.rotate(-ang, resample=Image.BICUBIC, expand=True)
    return flat.crop(flat.getbbox())


def lengthen(im):
    """Stretch the thin middle (shaft) columns; the wide ends (tassel, blade and guard) keep their shape."""
    a = np.array(im)
    h = a.shape[0]
    thick = (a[..., 3] > 60).sum(0)
    thin = thick <= max(3, int(np.percentile(thick[thick > 0], 40)))
    w = a.shape[1]
    # shaft = the longest run of thin columns
    best, cur, start = (0, 0), 0, 0
    for x in range(w):
        if thin[x]:
            if cur == 0:
                start = x
            cur += 1
            if cur > best[1] - best[0]:
                best = (start, x + 1)
        else:
            cur = 0
    s0, s1 = best
    mid = Image.fromarray(a[:, s0:s1]).resize((int((s1 - s0) * SHAFT_GROW), h), Image.BICUBIC)
    out = Image.new("RGBA", (s0 + mid.width + (w - s1), h))
    out.paste(Image.fromarray(a[:, :s0]), (0, 0))
    out.paste(mid, (s0, 0))
    out.paste(Image.fromarray(a[:, s1:]), (s0 + mid.width, 0))
    return out, (s0, s1)


def center_axis(im):
    """Pad rows so the shaft's centre row is the image's middle row (the draw code puts the hand on that row)."""
    a = np.array(im)[..., 3] > 60
    w = a.shape[1]
    rows = [np.nonzero(a[:, x])[0] for x in range(w // 3, 2 * w // 3)]
    cy = float(np.median([r.mean() for r in rows if len(r)]))
    h = im.height
    pad_top = max(0, int(round((h - 1) - 2 * cy)))
    pad_bot = max(0, int(round(2 * cy - (h - 1))))
    out = Image.new("RGBA", (im.width, h + pad_top + pad_bot))
    out.paste(im, (0, pad_top))
    return out


def run():
    im = Image.open(SRC).convert("RGBA")
    flat = flatten(im)
    long_, shaft = lengthen(flat)
    out = center_axis(long_)
    k = LENGTH / out.width
    out = out.resize((LENGTH, max(1, int(round(out.height * k)))), Image.LANCZOS)
    out.save(OUT)
    return out, shaft


if __name__ == "__main__":
    out, shaft = run()
    # self-check: lies flat (much longer than tall), tip on the right is wider than the shaft middle
    a = np.array(out)[..., 3] > 60
    assert out.width == LENGTH and out.height < out.width / 4, out.size
    thick = a.sum(0)
    assert thick[int(out.width * 0.85):].max() > thick[int(out.width * 0.4):int(out.width * 0.6)].max(), "blade not on the right"
    print("ok", out.size, "shaft cols", shaft)
