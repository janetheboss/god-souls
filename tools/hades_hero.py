"""Hades-style pass over the hero's frames (his own sheet art, so every animation stays consistent): a bold dark ink outline,
light cel-shading bands, richer colour and a warm rim light on the lit (upper-left) edge.
Works in place on art/hero/sheet and art/hero/<weapon>; run it right after the extract_* scripts (running it twice doubles the effect).
Usage: python tools/hades_hero.py [file.png ...]   (no args: all hero frames)"""
import glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
INK = np.array([18.0, 8.0, 14.0])
RIM = np.array([255.0, 205.0, 150.0])


def style(im):
    a = np.array(im.convert("RGBA")).astype(float)
    rgb, al = a[..., :3], a[..., 3]
    body = al > 200
    if not body.any():
        return im
    # richer colour + gentle S-curve + soft cel bands
    g = rgb.mean(-1, keepdims=True)
    rgb = g + (rgb - g) * 1.35
    x = np.clip(rgb / 255.0, 0, 1)
    x = x * x * (3 - 2 * x) * 0.55 + x * 0.45
    lum = x.mean(-1, keepdims=True)
    band = np.round(lum * 5) / 5
    x = x * (1 + (band - lum) * 0.6 / np.maximum(lum, 0.05))
    rgb = np.clip(x * 255, 0, 255)
    # warm rim light where the silhouette faces the upper-left light
    soft = ndi.gaussian_filter(body.astype(float), 2.0)
    gy, gx = np.gradient(soft)
    facing = np.clip((gx * 0.6 + gy * 0.8) * 6.0, 0, 1)          # positive where the edge faces up-left
    edge = body & ~ndi.binary_erosion(body, iterations=2)
    k = (facing * edge)[..., None] * 0.7
    rgb = rgb * (1 - k) + RIM * k
    # bold ink outline around the solid figure (effects keep their soft glow)
    ys = np.where(body.any(axis=1))[0]
    w = max(2, int(round((ys.max() - ys.min()) / 70)))   # ~1 px on screen: frames are drawn at about a third of their size
    ring = ndi.binary_dilation(body, iterations=w) & ~body
    out = np.dstack([rgb, al])
    out[ring, :3] = INK
    out[ring, 3] = np.maximum(out[ring, 3], 235)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def frames():
    out = []
    for d in ["sheet", "sword", "spear", "hammer", "bow", "gun", "daggers", "claws"]:
        out += sorted(glob.glob(os.path.join(ROOT, "art", "hero", d, "*.png")))
    return out


if __name__ == "__main__":
    fs = sys.argv[1:] or frames()
    for f in fs:
        style(Image.open(f)).save(f)
    print(len(fs), "frames styled")
