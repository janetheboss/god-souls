"""Reskins the hero's own frames (art/hero/sheet, art/hero/<weapon>) to the new design picked from the Dead Cells-style renders
(tools/_gen/dch_key.png: dark navy steel armour, gold trim, crimson cape and scarf, a dark hood and mask over the face), keeping every
original animation. Colour regions are found by hue/saturation/value per pixel:
  red cloth -> deep crimson, bronze/orange trim -> bright gold, dark armour -> navy steel, skin and hair -> dark hood/mask.
Run after the extract_* scripts and gen_death.py, before tools/deadcells_hero.py.  Usage: python tools/reskin_hero.py [file.png ...]"""
import glob, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")


def reskin(im):
    a = np.array(im.convert("RGBA"))
    rgb = a[..., :3]
    hsv = np.array(Image.fromarray(rgb).convert("HSV")).astype(float)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    vis = a[..., 3] > 0
    red = vis & ((h < 18) | (h > 330)) & (s > 0.45) & (v > 0.18)
    trim = vis & (h >= 15) & (h < 62) & (s > 0.22) & (v > 0.28)
    skin = vis & (h >= 8) & (h < 45) & (s > 0.12) & (s <= 0.45) & (v > 0.5)
    fx = vis & (v > 0.72) & (s < 0.55)                                          # bright slashes/glints keep their colour
    dark = vis & ~red & ~trim & ~skin & ~fx
    nh, ns, nv = h.copy(), s.copy(), v.copy()
    nh[red], ns[red] = 348.0, np.clip(s[red] * 1.05, 0, 1)                       # crimson cloth
    nh[trim], ns[trim], nv[trim] = 44.0, np.clip(s[trim] * 1.25, 0, 1), np.clip(v[trim] * 1.45 + 0.08, 0, 1)   # bright gold trim
    nh[dark], ns[dark], nv[dark] = 222.0, np.clip(0.38 + s[dark] * 0.4, 0, 1), np.clip(v[dark] * 1.3 + 0.03, 0, 1)   # navy steel
    nh[skin], ns[skin], nv[skin] = 226.0, 0.35, v[skin] * 0.32                    # face under a dark mask/hood
    out = np.stack([nh * 255 / 360, ns * 255, nv * 255], -1).clip(0, 255).astype(np.uint8)
    a[..., :3] = np.array(Image.fromarray(out, "HSV").convert("RGB"))
    return Image.fromarray(a, "RGBA")


def frames():
    out = []
    for d in ["sheet", "sword", "spear", "hammer", "bow", "gun", "daggers", "claws"]:
        out += sorted(glob.glob(os.path.join(ROOT, "art", "hero", d, "*.png")))
    return out


if __name__ == "__main__":
    fs = sys.argv[1:] or frames()
    for f in fs:
        reskin(Image.open(f)).save(f)
    print(len(fs), "frames reskinned")
