"""The icon paintings (tools/comfy/gen_icons.py) made into game icons. Run: python tools/icons_from_paint.py [group ...]
  item, armor -> art/icons/relics/<id>.png, art/icons/armor/<id>.png: the thing itself, large, painted anew by one hand (hand.py) on ground in the colour of its worth
  skill, blow -> art/icons/skills/<id>.png, blow_<weapon>.png      rune, tree -> art/icons/tree/<name>.png
"""
import os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "comfy")]
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage as ndi
import hand
from paint_relics import relics

ROOT = os.path.dirname(HERE); SRC = os.path.join(HERE, "_gen", "icons"); OUT = os.environ.get("OUT_DIR") or os.path.join(ROOT, "art", "icons"); S = 192


# things of one shape and one metal, told apart by it
TINT = {"w_spear_areadbhar": (.66, .5, .4), "w_spear_ares": (.5, .46, .56), "w_spear_gungnir": (.62, .86, 1.12)}


def item(path, worth, name):
    """what was cut free, filling the icon, as the one painter of the game would have painted it (hand.py)"""
    c = np.asarray(Image.open(path[:-4] + "_cut.png").convert("RGBA")).astype(float); a = np.clip((c[..., 3] - 24) * 255 / 215, 0, 255)
    lab, n = ndi.label(a > 60)                                  # crumbs and second things beside it go
    if n > 1:
        big = ndi.sum(a > 60, lab, range(1, n + 1)); keep = [i + 1 for i, v in enumerate(big) if v > big.max() * .06]; a = np.where(ndi.binary_dilation(np.isin(lab, keep), iterations=4), a, 0)
    ys, xs = np.nonzero(a > 60); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; r = max(x1 - x0, y1 - y0) / 2 / .93; x, y = (x0 + x1) / 2, (y0 + y1) / 2
    q = np.asarray(Image.fromarray(np.dstack([c[..., :3], a]).astype("uint8")).transform((400, 400), Image.EXTENT, (x - r, y - r, x + r, y + r), Image.BICUBIC)).astype(float)
    return hand.icon(np.clip(q[..., :3] * np.array(TINT.get(name, (1, 1, 1))), 0, 255), q[..., 3] / 255, worth if worth in hand.BACK else "common", zlib.crc32(name.encode()), S)


def picture(path, side, edge):
    im = Image.open(path).convert("RGB"); c = round(im.width * edge); im = im.crop((c, c, im.width - c, im.height - c)).resize((side, side), Image.LANCZOS)
    lum = np.asarray(im.convert("L")).astype(float); up = np.clip(np.log(.6) / np.log(max(np.percentile(lum, 82), 8) / 255), .62, 1.0)                                      # so small, only light is seen
    a = 255 * (np.asarray(im) / 255.0) ** up; im = ImageEnhance.Contrast(ImageEnhance.Color(Image.fromarray(a.astype("uint8"))).enhance(1.15)).enhance(1.12).filter(ImageFilter.UnsharpMask(1.2, 60, 2))
    y, x = np.mgrid[:side, :side]; d = np.minimum(np.minimum(x, side - 1 - x), np.minimum(y, side - 1 - y)) / (side * .09); return Image.fromarray((np.asarray(im) * np.clip(.45 + d, 0, 1)[..., None]).astype("uint8"))


def make(job):
    g, name, p, w = job; im = item(p, w, name) if g in ("item", "armor") else picture(p, 160 if g in ("skill", "blow") else 128, .03)
    o = os.path.join(OUT, {"item": "relics", "armor": "armor", "skill": "skills", "blow": "skills", "rune": "tree", "tree": "tree"}[g], {"blow": "blow_", "rune": "rune_"}.get(g, "") + name + ".png"); os.makedirs(os.path.dirname(o), exist_ok=True); im.save(o)


if __name__ == "__main__":
    import multiprocessing as mp
    only = os.environ.get("ONLY", "")      # ONLY=n_ : just those whose name begins so
    want = sys.argv[1:] or ["item", "armor", "skill", "blow", "rune", "tree"]; worth = {r["id"]: r["rarity"] for r in relics()}; jobs = []
    for g in want:
        d = os.path.join(SRC, g)
        for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
            name = f[:-4]
            if name.endswith("_cut") or not f.endswith(".png") or only and not name.startswith(only): continue
            if g in ("item", "armor") and not os.path.exists(os.path.join(d, name + "_cut.png")): continue
            jobs.append((g, name, os.path.join(d, f), (worth.get(name, "legendary") if g == "item" else name[-1])))
    with mp.Pool(max(mp.cpu_count() - 3, 1)) as pool: pool.map(make, jobs, 4)
    print(len(jobs), "icons")
