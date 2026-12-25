"""The icon paintings (tools/comfy/gen_icons.py) made into game icons. Run: python tools/icons_from_paint.py [group ...]
  item, armor -> art/icons/relics/<id>.png, art/icons/armor/<id>.png: the thing itself, large, on smoke lit in the colour of its worth
  skill, blow -> art/icons/skills/<id>.png, blow_<weapon>.png      rune, tree -> art/icons/tree/<name>.png
"""
import os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "comfy")]
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage as ndi
from paint_relics import plain, relics

ROOT = os.path.dirname(HERE); SRC = os.path.join(HERE, "_gen", "icons"); OUT = os.path.join(ROOT, "art", "icons"); S = 192
WORTH = {"legendary": (214, 104, 28), "set": (40, 150, 62), "common": (112, 112, 118), "rare": (44, 96, 204), "epic": (132, 56, 200), "0": (120, 116, 112), "1": (52, 98, 196), "2": (128, 62, 190), "3": (214, 104, 28)}


def smoke(rgb, seed):
    """a dark painted ground, its light low behind the thing"""
    rng = np.random.default_rng(seed); y, x = np.mgrid[:S, :S] / (S - 1.0)
    n = sum(ndi.gaussian_filter(rng.random((S, S)), k, mode="wrap") * k for k in (5, 11, 22)); n = (n - n.min()) / (n.max() - n.min())
    lit = np.clip(1.12 - np.hypot((x - .5) * 1.15, (y - .56)) * 1.55, 0, 1) ** 1.35 * (.62 + .7 * n)
    return np.array(rgb, float) * (.07 + .66 * lit[..., None]) + np.array([9, 7, 7])


def thing(path):
    """what was cut free: (colours, how solid, the coloured light it throws), filling the icon"""
    cut = np.asarray(Image.open(path[:-4] + "_cut.png").convert("RGBA")).astype(float); a = np.clip((cut[..., 3] - 24) * 255 / 215, 0, 255)
    lab, n = ndi.label(a > 60)                                  # crumbs and second things beside it go
    if n > 1:
        big = ndi.sum(a > 60, lab, range(1, n + 1)); keep = [i + 1 for i, v in enumerate(big) if v > big.max() * .06]; a = np.where(ndi.binary_dilation(np.isin(lab, keep), iterations=4), a, 0)
    raw = np.asarray(Image.open(path).convert("RGB")).astype(float); light = np.clip(raw - raw.min(-1, keepdims=True) - 26, 0, 255) * 1.25                    # the ground it was painted on is grey: whatever has colour there is light
    ys, xs = np.nonzero(a > 60); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; k = S * .93 / max(x1 - x0, y1 - y0); c = ((x0 + x1) / 2, (y0 + y1) / 2); r = S / 2 / k
    take = lambda im: np.asarray(im.transform((S * 3, S * 3), Image.EXTENT, (c[0] - r, c[1] - r, c[0] + r, c[1] + r), Image.BICUBIC).resize((S, S), Image.LANCZOS)).astype(float)
    g = lambda m: take(Image.fromarray(m.astype("uint8")))
    return g(cut[..., :3]), g(a) / 255, g(light)


def item(path, worth, name):
    rgb, a, light = thing(path); lum = rgb @ [.3, .59, .11]; mid = np.median(lum[a > .5]); up = np.clip(np.log(.35) / np.log(max(mid, 8) / 255), .6, 1.0)                 # dark steel is lifted, bright gold is left alone
    rgb = 255 * (np.clip(rgb, 0, 255) / 255) ** up; rgb = np.asarray(ImageEnhance.Contrast(ImageEnhance.Color(Image.fromarray(rgb.astype("uint8"))).enhance(1.12)).enhance(1.12)).astype(float)
    g = smoke(WORTH[worth], zlib.crc32(name.encode())); shade = ndi.shift(ndi.gaussian_filter(a, 5), (5, 4)); g = g * (1 - .8 * shade[..., None]) + light * (1 - a[..., None])
    soft = ndi.gaussian_filter(a, 1.4); gy, gx = np.gradient(soft); edge = np.clip((gx + gy) * 4.5, 0, 1) * a; cold = np.clip(-(gx + gy) * 3.5, 0, 1) * a                  # a lit edge to the upper left, a glint of its worth on the other
    rgb = rgb + edge[..., None] * np.array([120, 104, 82]) + cold[..., None] * np.array(WORTH[worth]) * .8
    o = g * (1 - a[..., None]) + rgb * a[..., None]
    return Image.fromarray(o.clip(0, 255).astype("uint8")).filter(ImageFilter.UnsharpMask(1.2, 70, 2))


def picture(path, side, edge):
    im = Image.open(path).convert("RGB"); c = round(im.width * edge); im = im.crop((c, c, im.width - c, im.height - c)).resize((side, side), Image.LANCZOS)
    lum = np.asarray(im.convert("L")).astype(float); up = np.clip(np.log(.6) / np.log(max(np.percentile(lum, 82), 8) / 255), .62, 1.0)                                      # so small, only light is seen
    a = 255 * (np.asarray(im) / 255.0) ** up; im = ImageEnhance.Contrast(ImageEnhance.Color(Image.fromarray(a.astype("uint8"))).enhance(1.15)).enhance(1.12).filter(ImageFilter.UnsharpMask(1.2, 60, 2))
    y, x = np.mgrid[:side, :side]; d = np.minimum(np.minimum(x, side - 1 - x), np.minimum(y, side - 1 - y)) / (side * .09); return Image.fromarray((np.asarray(im) * np.clip(.45 + d, 0, 1)[..., None]).astype("uint8"))


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")      # ONLY=n_ : just those whose name begins so
    want = sys.argv[1:] or ["item", "armor", "skill", "blow", "rune", "tree"]; worth = {r["id"]: r["rarity"] for r in relics() + plain()}; n = 0
    for g in want:
        d = os.path.join(SRC, g)
        for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
            name = f[:-4]; p = os.path.join(d, f)
            if only and not name.startswith(only): continue
            if name.endswith("_cut") or not f.endswith(".png"): continue
            if g in ("item", "armor"):
                if not os.path.exists(p[:-4] + "_cut.png"): continue
                im = item(p, worth[name] if g == "item" else name[-1], name)
            else: im = picture(p, 160 if g in ("skill", "blow") else 128, .03)
            o = os.path.join(OUT, {"item": "relics", "armor": "armor", "skill": "skills", "blow": "skills", "rune": "tree", "tree": "tree"}[g], {"blow": "blow_", "rune": "rune_"}.get(g, "") + f); os.makedirs(os.path.dirname(o), exist_ok=True); im.save(o); n += 1
    print(n, "icons")
