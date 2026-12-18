"""Bakes the 4 poses per floor-2 enemy (0 idle, 1 walk, 2 telegraph/charge, 3 hurt) from the frames cut by tools/extract_floor2.py into
art/enemies/<id>_<k>.png: one shared canvas per enemy, feet on the bottom edge and centred, upscaled (Lanczos), all facing right.
Run: python tools/extract_floor2.py && python tools/bake_floor2.py"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
X = os.path.join(ROOT, "tools", "_x2")
OUT = os.path.join(ROOT, "art", "enemies")
# panel -> (game id, [idle, walk, tele, hurt] frame numbers, flip = source figure faces left, upscale)
PICKS = {
    "forge_cultist": ("forge_cultist", [2, 3, 5, 1], False, 2),
    "ash_archer": ("ash_archer", [3, 2, 4, 1], False, 2),
    "lava_hound": ("lava_hound", [0, 1, 3, 2], False, 2),
    "forge_sentinel": ("forge_sentinel", [0, 3, 4, 2], False, 2),   # faces right on the board (shield in front)
    "soulforge_mage": ("soulforge_mage", [2, 0, 4, 1], False, 2),
    "forge_titan": ("forge_titan", [8, 4, 3, 1], False, 3),
}


def main():
    for panel, (eid, idx, flip, up) in PICKS.items():
        fr = []
        for i in idx:
            im = Image.open(os.path.join(X, panel, f"{i:02d}.png")).convert("RGBA")
            im = im.crop(im.getbbox())
            if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
            fr.append(im.resize((im.width * up, im.height * up), Image.LANCZOS))
        cw = max(f.width for f in fr) + 8; ch = max(f.height for f in fr) + 8
        for k, f in enumerate(fr):
            cv = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            cv.alpha_composite(f, ((cw - f.width) // 2, ch - 4 - f.height))
            cv.save(os.path.join(OUT, f"{eid}_{k}.png"))
        print(eid, (cw, ch), "FIT", (cw // 4, ch // 4))


if __name__ == "__main__":
    main()
