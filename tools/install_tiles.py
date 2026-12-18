"""Rebuilds every floor tile from its ComfyUI render (tools/make_tiles.py: seamless, fixed brightness), re-applies the per-floor fixes,
then gives floors, walls and hazard textures the Dead Cells-style light/palette pass (tools/deadcells_hero.style at block 1), run on a
3x3 wrap so the result stays seamless. Run: python tools/install_tiles.py"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from make_tiles import make
from deadcells_hero import style

ROOT = os.path.join(os.path.dirname(__file__), "..")
F = os.path.join(ROOT, "art", "floors")
PICK = {0: 3, 1: 19, 2: 3, 3: 3, 4: 3, 5: 3}   # htile_<i>_<seed>.png chosen per floor (5 = hub)


def wrapped_style(path):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    big = Image.new("RGBA", (w * 3, h * 3))
    for x in range(3):
        for y in range(3):
            big.paste(im, (x * w, y * h))
    style(big, 1, outline=False).crop((w, h, 2 * w, 2 * h)).convert("RGB").save(path)


def main():
    for i, seed in PICK.items():
        make("floor", i, seed, "htile_")
    a = np.array(Image.open(os.path.join(F, "floor_0.png")).convert("RGB")).astype(float)   # floor 1: no red veins
    red = np.clip((a[..., 0:1] - a[..., 1:2] - 10) / 30, 0, 1)
    Image.fromarray(np.clip(a * (1 - red * 0.9) + a.mean(-1, keepdims=True) * 0.9 * red, 0, 255).astype(np.uint8)).save(os.path.join(F, "floor_0.png"))
    a = np.array(Image.open(os.path.join(F, "floor_4.png")).convert("RGB")).astype(float)   # floor 5: muted violet
    Image.fromarray(np.clip((a * 0.35 + a.mean(-1, keepdims=True) * 0.65) * 0.8 + np.array([6, 0, 10]), 0, 255).astype(np.uint8)).save(os.path.join(F, "floor_4.png"))
    names = [f"floor_{i}" for i in range(6)] + [f"wall_{i}" for i in range(6)] + [f"hz_{i}" for i in range(5)]
    for n in names:
        wrapped_style(os.path.join(F, n + ".png"))
    print(len(names), "textures styled")


if __name__ == "__main__":
    main()
