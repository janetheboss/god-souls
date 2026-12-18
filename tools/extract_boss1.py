"""Cuts the supplied Boss 1 board (art/source/boss1_board.png, original untouched) into per-pose transparent PNGs under tools/_xb/<anim>/NN.png
using the same silhouette cutter as the floor-2 board (extract_floor2.cut). Run: python tools/extract_boss1.py   then   python tools/bake_boss1.py"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw
import extract_floor2 as ef

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "art", "source", "boss1_board.png")
OUT = os.path.join(ROOT, "tools", "_xb")
# animation -> (x0, y0, x1, y1) strip (below its title bar), pose count
STRIPS = {
    "idle": ((8, 40, 505, 192), 3), "walk": ((520, 40, 1018, 192), 3), "basic": ((8, 234, 505, 390), 3), "heavy": ((520, 234, 1018, 390), 3),
    "spin": ((8, 432, 505, 592), 2), "dash": ((520, 432, 1018, 592), 3), "slam": ((8, 634, 505, 795), 3), "hurt": ((8, 854, 505, 1020), 3),
    "death": ((520, 854, 1018, 1020), 3),
}
ef.CORE_THR["boss1"] = ef.CORE_THR["boss1_walk"] = 28
ef.FIXED_CUTS["boss1_walk"] = [0, 165, 332, 498]   # the walk poses touch (hammer head), so the gaps are set by hand


def main():
    img = Image.open(SRC)
    for name, (box, n) in STRIPS.items():
        fr = ef.cut(img, box, n, "boss1_walk" if name == "walk" else "boss1")
        d = os.path.join(OUT, name); os.makedirs(d, exist_ok=True)
        for i, f in enumerate(fr): f.save(os.path.join(d, f"{i:02d}.png"))
        cw = max(f.width for f in fr) + 8; ch = max(f.height for f in fr) + 20
        cs = Image.new("RGBA", (cw * len(fr), ch), (70, 66, 74, 255)); dr = ImageDraw.Draw(cs)
        for i, f in enumerate(fr): cs.alpha_composite(f, (i * cw + 4, 16)); dr.text((i * cw + 4, 2), str(i), fill=(255, 255, 0, 255))
        cs.save(os.path.join(OUT, f"{name}_sheet.png")); print(name, len(fr), "frames")


if __name__ == "__main__":
    main()
