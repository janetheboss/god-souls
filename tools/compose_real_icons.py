"""Turns the realistic renders (tools/_gen/real, from tools/comfy/gen_relics.py) into game art:
  art/icons/relics/<id>.png  144 px item icons: the item on a dark backdrop lit in its rarity's colour, in a bevelled frame
The black background is found as the dark region joined to the image border, so dark steel inside the item stays solid.
Relics with no render keep their painted icon (tools/paint_relics.py). Run: python tools/compose_real_icons.py
"""
import os, re, zlib
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi
from lift import gamma_of, lift

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "tools", "_gen", "real")
ICONS = os.path.join(ROOT, "art", "icons", "relics")
UI = os.path.join(ROOT, "art", "ui")
SRC = os.path.join(ROOT, "scripts", "data", "relics_data.gd")
RARITY = {"common": (150, 150, 160), "rare": (70, 120, 230), "epic": (150, 70, 220), "set": (50, 200, 80), "legendary": (230, 120, 30)}
S = 144
LONE = ("g_holy_armr", "p_morrigan", "p_orion")   # painted with a scrap or a second item beside it: keep the biggest


def cutout(im):
    """RGBA: the item kept, the border-connected black background made transparent (soft edge; glows fade out)."""
    a = np.asarray(im.convert("RGB"), float)
    lum = a.max(-1)
    border = np.concatenate([lum[0], lum[-1], lum[:, 0], lum[:, -1]])
    level = np.percentile(border, 90) + 10            # the render's own black (some come out dark grey)
    dark = lum < max(16.0, level)
    lab, n = ndi.label(dark)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    bg = np.isin(lab, edge[edge > 0])
    if n:   # holes (inside a ring, between crossed blades): big, background-black and not joined to the border
        sizes = ndi.sum(np.ones_like(lum), lab, index=np.arange(1, n + 1))
        means = ndi.mean(lum, lab, index=np.arange(1, n + 1))
        holes = np.arange(1, n + 1)[(sizes > 150) & (means < max(8.0, level - 6))]
        bg |= np.isin(lab, holes)
    solid = ndi.gaussian_filter((~bg).astype(float), 1.0)
    alpha = np.clip(np.maximum(solid, (lum - 6) / 40.0), 0, 1)
    out = np.dstack([a, alpha * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def crop_fit(rgba, box, rotate_long=True):
    al = np.asarray(rgba)[..., 3]
    ys, xs = np.nonzero(al > 40)
    if ys.size == 0:
        return None
    im = rgba.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    if rotate_long and im.width > im.height * 1.8:   # long weapons lie diagonally, tip up and right
        im = im.rotate(35, Image.BICUBIC, expand=True)
        al = np.asarray(im)[..., 3]
        ys, xs = np.nonzero(al > 40)
        im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    k = min(box / im.width, box / im.height)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)


def backdrop(rarity):
    c = np.array(RARITY[rarity], float)
    y, x = np.mgrid[0:S, 0:S]
    r = np.hypot(x - S / 2, y - S / 2) / (S / 2)
    rng = np.random.default_rng(zlib.crc32(rarity.encode()))   # hash() differs from run to run
    n = ndi.gaussian_filter(rng.random((S, S)), 6)
    n = (n - n.min()) / (n.max() - n.min() + 1e-6)
    glow = np.clip(1.0 - r * 0.85, 0, 1) ** 1.6
    rgb = 10 + c[None, None, :] * (0.08 + 0.36 * glow[..., None]) * (0.8 + 0.4 * n[..., None])
    return rgb


def frame(rgb, rarity):
    c = np.array(RARITY[rarity], float)
    y, x = np.mgrid[0:S, 0:S]
    d = np.minimum(np.minimum(x, S - 1 - x), np.minimum(y, S - 1 - y))
    lit = np.where(np.minimum(x, y) <= np.minimum(S - 1 - x, S - 1 - y), 1.15, 0.7)
    bezel = (d >= 1) & (d < 5)
    rgb[bezel] = (c * 0.55 + 40)[None, :] * lit[bezel][:, None]
    rgb[d < 1] = (8, 6, 5)
    inner = (d >= 5) & (d < 6)
    rgb[inner] = (6, 4, 4)
    return rgb


def relic_rows():
    rows = re.findall(r'\["([a-z0-9_]+)", "[^"]+", "(common|rare|epic|legendary|set)"', open(SRC, encoding="utf-8").read())
    return dict(rows)


def main():
    done = 0
    for rid, rar in relic_rows().items():
        p, new = os.path.join(RAW, rid + ".png"), os.path.join(RAW + "_w", rid + ".png")   # real_w: the grim repaint, already cut out
        if os.path.exists(new):
            im = Image.open(new).convert("RGBA")
            if rid in LONE:
                lab, n = ndi.label(np.asarray(im)[..., 3] > 40)
                big = ndi.binary_dilation(lab == 1 + np.argmax(ndi.sum(lab > 0, lab, range(1, n + 1))), iterations=2)
                im.putalpha(Image.fromarray(np.where(big, np.asarray(im)[..., 3], 0).astype(np.uint8)))
            item = crop_fit(lift(im, gamma_of(im, 0.32), px=1.0), 122, rotate_long=False)
        elif os.path.exists(p):
            item = crop_fit(cutout(Image.open(p)), 118)
        else:
            continue
        if item is None:
            continue
        bg = Image.fromarray(frame(backdrop(rar), rar).clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")
        shadow = Image.new("RGBA", item.size, (0, 0, 0, 0))
        shadow.putalpha(item.getchannel("A").point(lambda v: v * 0.6).filter(ImageFilter.GaussianBlur(4)))
        ox, oy = (S - item.width) // 2, (S - item.height) // 2
        bg.alpha_composite(shadow, (ox + 3, oy + 4))
        bg.alpha_composite(item, (ox, oy))
        bg.save(os.path.join(ICONS, rid + ".png"))
        done += 1
    # the altar weapons (art/ui/pick_<weapon>.png) come from tools/comfy/gen_altar.py now
    print("ok", done, "images")


if __name__ == "__main__":
    main()
