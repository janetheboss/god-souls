"""Detail pass over the enemy sprites: art/enemies/<id>_<k>.png -> art/enemies/detail/<id>_<k>.png (same size, so
nothing shifts in game). The originals, cut from the supplied enemy sheets, are never touched.

  light from above   a 2 px rim of light along every top edge
  shade below        the undersides darkened
  crisper detail     interior unsharp mask
  texture            a fine ordered dither on flat areas (cloth, hide, plate read as material)
  highlights         the brightest metal and eyes pushed up
  glow               saturated bright pixels (eyes, fire, runes) get a soft halo
Run: python tools/detail_enemies.py
"""
import glob, os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "enemies")
OUT = os.path.join(SRC, "detail")
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.5


def detail(im):
    a = np.array(im.convert("RGBA")).astype(float)
    rgb, al = a[..., :3], a[..., 3]
    solid = al > 40
    h, w = solid.shape
    # crisper interior
    blur = np.stack([ndi.gaussian_filter(rgb[..., i], 1.2) for i in range(3)], -1)
    rgb = np.where(solid[..., None], np.clip(rgb + (rgb - blur) * 0.55, 0, 255), rgb)
    lum = rgb.mean(-1)
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / (mx + 1e-5)
    ink = solid & (lum <= 48)                 # the sprite's own outline and darkest lines
    body = solid & ~ink
    # crisper linework: interior edges darkened
    gy, gx = ndi.sobel(lum, 0), ndi.sobel(lum, 1)
    edge = body & (np.hypot(gx, gy) > 160)
    rgb = np.where(edge[..., None], rgb * 0.82, rgb)
    # volume: lit from above, darker toward the feet
    ys = np.nonzero(solid.any(1))[0]
    if ys.size:
        yn = (np.arange(h)[:, None] - ys.min()) / max(ys.max() - ys.min(), 1)
        rgb = np.where(body[..., None], rgb * (1.14 - 0.3 * yn)[..., None], rgb)
    # texture on flat areas (cloth, hide, plate)
    local = np.sqrt(np.maximum(ndi.uniform_filter((lum - ndi.uniform_filter(lum, 5)) ** 2, 5), 0))
    flat = body & (local < 10)
    tile = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    rgb = np.where(flat[..., None], np.clip(rgb * (1 + tile[..., None] * 0.22), 0, 255), rgb)
    # light along the top of every shape, shade under it (inside the outline)
    above = np.zeros_like(solid); above[1:] = ~body[:-1]; above[0] = True
    rim = body & ndi.binary_dilation(above, np.array([[0], [1], [1]], bool), iterations=2)
    below = np.zeros_like(solid); below[:-1] = ~body[1:]
    under = body & ndi.binary_dilation(below, np.array([[1], [1], [0]], bool), iterations=2) & ~rim
    rgb = np.where(rim[..., None], rgb + (255 - rgb) * 0.34, rgb)
    rgb = np.where(under[..., None], rgb * 0.72, rgb)
    rgb = np.where(ink[..., None], rgb * 0.55, rgb)   # a firmer outline
    lum = rgb.mean(-1)
    # highlights
    if solid.any():
        top = np.percentile(lum[solid], 96)
        hi = solid & (lum >= top)
        rgb = np.where(hi[..., None], np.clip(rgb * 1.15 + 12, 0, 255), rgb)
    # glow round eyes, fire and runes, laid under the sprite
    emit = solid & (sat > 0.55) & (mx > 200)
    out = np.dstack([rgb, al]).clip(0, 255).astype(np.uint8)
    base = Image.new("RGBA", (w, h))
    if emit.sum() > 3:
        g = np.zeros((h, w, 4), np.uint8)
        g[emit, :3] = rgb[emit].astype(np.uint8)
        g[emit, 3] = 255
        halo = np.array(Image.fromarray(g).filter(ImageFilter.GaussianBlur(5))).astype(float)
        col = halo[..., :3] / np.maximum(halo[..., 3:4] / 255.0, 1e-3)
        halo[..., :3] = col.clip(0, 255)
        halo[..., 3] *= 0.75
        base.alpha_composite(Image.fromarray(halo.clip(0, 255).astype(np.uint8)))
    base.alpha_composite(Image.fromarray(out))
    return base


def main():
    os.makedirs(OUT, exist_ok=True)
    files = sorted(glob.glob(os.path.join(SRC, "*_[0-9].png")))
    for f in files:
        src = Image.open(f)
        d = detail(src)
        assert d.size == src.size
        s0, s1 = np.array(src.convert("RGBA"))[..., 3] > 40, np.array(d)[..., 3] > 40
        assert (s1 | ~s0).all(), f   # the silhouette is kept (the glow may only add)
        d.save(os.path.join(OUT, os.path.basename(f)))
    print("ok", len(files), "sprites")


if __name__ == "__main__":
    main()
