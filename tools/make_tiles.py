"""Makes ComfyUI tile renders (tools/_gen/tile_<kind>_<i>_<seed>.png) seamless and installs them as art/floors/<kind>_<i>.png.
Seamless trick: blend the render with a copy shifted by half its size, the shifted copy taking over near the borders (where it is
continuous across the wrap) and the original keeping the centre. Brightness is matched to the old texture so rooms stay as readable.
Usage: python tools/make_tiles.py <kind> <i> <seed> [prefix, e.g. htile_]"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")


def seamless(a):
    h, w = a.shape[:2]
    sh = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    y = np.abs(np.linspace(-1, 1, h))[:, None]; x = np.abs(np.linspace(-1, 1, w))[None, :]
    m = np.clip((1.0 - np.maximum(x, y)) / 0.35, 0, 1)[..., None]   # 1 in the middle, 0 at the borders
    return a * m + sh * (1 - m)


def make(kind, i, seed, prefix="tile_{kind}_"):
    src = os.path.join(ROOT, "tools", "_gen", prefix.format(kind=kind) + f"{i}_{seed}.png")
    dst = os.path.join(ROOT, "art", "floors", f"{kind}_{i}.png")
    a = np.array(Image.open(src).convert("RGB").resize((512, 512), Image.LANCZOS)).astype(float)
    old = np.array(Image.open(dst).convert("RGB")).astype(float)
    a = seamless(a)
    v = a.max(-1, keepdims=True)                     # tame glowing seams so enemies stay readable on top of them
    a = np.where(v > 90, a * (90 + (v - 90) * 0.35) / np.maximum(v, 1), a)
    a = a * 0.8 + a.mean(-1, keepdims=True) * 0.2    # a little desaturation
    a *= (old.mean() + 8.0) / max(a.mean(), 1.0)    # a touch brighter than before, never washed out
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(dst)
    return dst


if __name__ == "__main__":
    print(make(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), *(sys.argv[4:5])))
