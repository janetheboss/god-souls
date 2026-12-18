"""Bakes the 4 poses of the floor-1 boss (gate_warden: 0 idle, 1 walk, 2 telegraph/charge, 3 hurt) from the frames cut by tools/extract_boss1.py
into art/enemies/gate_warden_<k>.png: shared canvas, feet on the bottom edge and centred, facing right.
Run: python tools/extract_boss1.py && python tools/bake_boss1.py"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
X = os.path.join(ROOT, "tools", "_xb")
OUT = os.path.join(ROOT, "art", "enemies")
UP = 5   # CreatureArt scales bosses by hit_radius * 6 / 250 * 0.25, so this puts the Warden at ~2x the hero's height
PICKS = [("idle", 0), ("walk", 1), ("basic", 1), ("hurt", 1)]   # idle, walk, hammer raised (telegraph), recoil (hurt)


def main():
    fr = []
    for anim, i in PICKS:
        im = Image.open(os.path.join(X, anim, f"{i:02d}.png")).convert("RGBA"); im = im.crop(im.getbbox())
        fr.append(im.resize((im.width * UP, im.height * UP), Image.LANCZOS))
    cw = max(f.width for f in fr) + 16; ch = max(f.height for f in fr) + 16
    for k, f in enumerate(fr):
        cv = Image.new("RGBA", (cw, ch), (0, 0, 0, 0)); cv.alpha_composite(f, ((cw - f.width) // 2, ch - 8 - f.height))
        cv.save(os.path.join(OUT, f"gate_warden_{k}.png"))
    print("gate_warden", (cw, ch))


if __name__ == "__main__":
    main()
