"""Colour-matches the hero inside the weapon attack boards to the base (idle) sprite, so the character doesn't change tint between idle, run and attack.
Per-channel quantile matching is learned from the hero pixels in each sheet's first frame column (armour + cape, not the weapon effects) against
art/hero/sheet/idle_00.png, then applied to pixels weighted by how hero-like they are (dark/low-saturation armour, crimson cape) so blue/gold/white
effect colours stay untouched. Reads art/source/weapons_raw/<id>.png (untouched originals), writes art/weapons/<id>.png.
Run: python tools/grade_boards.py"""
import json, os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
RAW = os.path.join(ROOT, "art", "source", "weapons_raw")
OUT = os.path.join(ROOT, "art", "weapons")
META = json.load(open(os.path.join(OUT, "meta.json")))
Q = np.linspace(0, 100, 65)


def hero_mask(a):
    rgb = a[..., :3].astype(float); mx = rgb.max(-1); mn = rgb.min(-1); sat = mx - mn; lum = rgb.mean(-1)
    red = (rgb[..., 0] > rgb[..., 1] * 1.5) & (rgb[..., 0] > rgb[..., 2] * 1.2) & (lum < 150)
    return (a[..., 3] > 200) & (lum < 175) & ((sat < 40) | red)


def weight(a):
    """0..1: how much a pixel is hero (dark neutral armour or crimson cape) rather than a coloured effect."""
    rgb = a[..., :3].astype(float); mx = rgb.max(-1); mn = rgb.min(-1); sat = mx - mn; lum = rgb.mean(-1)
    dark = np.clip((170 - lum) / 60, 0, 1) * np.clip((55 - sat) / 25, 0, 1)
    red = ((rgb[..., 0] > rgb[..., 1] * 1.5) & (rgb[..., 0] > rgb[..., 2] * 1.15)).astype(float) * np.clip((160 - lum) / 50, 0, 1)
    return np.maximum(dark, red) * (a[..., 3] > 0)


def main():
    idle = np.array(Image.open(os.path.join(ROOT, "art", "hero", "sheet", "idle_00.png")).convert("RGBA"))
    ip = idle[idle[..., 3] > 200][:, :3].astype(float)
    ip = ip[ip.mean(1) < 175]
    for wid, m in META.items():
        a = np.array(Image.open(os.path.join(RAW, wid + ".png")).convert("RGBA"))
        cw, ch = m["cw"], m["ch"]
        cols = []
        for r in range(a.shape[0] // ch):
            c0 = a[r * ch:(r + 1) * ch, 0:cw]
            cols.append(c0[hero_mask(c0)][:, :3])
        bp = np.concatenate(cols).astype(float)
        lut = np.zeros((3, 256))
        for c in range(3):
            src = np.percentile(bp[:, c], Q); dst = np.percentile(ip[:, c], Q)
            lut[c] = np.interp(np.arange(256), src, dst)     # monotone quantile map (np.interp clamps outside the sampled range)
        w = weight(a)[..., None]
        out = a.copy().astype(float)
        mapped = np.stack([lut[c][a[..., c]] for c in range(3)], -1)
        out[..., :3] = a[..., :3] * (1 - w) + mapped * w
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, wid + ".png"))
        print(wid, "hero px", len(bp), "mean", bp.mean(0).round(0), "->", ip.mean(0).round(0))


if __name__ == "__main__":
    main()
