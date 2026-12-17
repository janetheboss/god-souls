"""Bakes the 4 poses per floor-1 enemy (0 idle, 1 walk, 2 telegraph/charge, 3 hurt) from the frames cut by tools/extract_enemy_sheets.py
into art/enemies/<id>_<k>.png: one shared canvas per enemy, feet on the bottom edge and centred, 2x upscaled (Lanczos), all facing right.
Run: python tools/extract_enemy_sheets.py && python tools/bake_floor1.py"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
X = os.path.join(ROOT, "tools", "_x")
OUT = os.path.join(ROOT, "art", "enemies")
UP = 2
# sheet panel -> game enemy id, chosen frame per pose [idle, walk, tele, hurt], flip = source figure faces left
PICKS = {
    "ash_thrall": ("ash_thrall", [1, 4, 13, 15], False),
    "gate_hound": ("gate_hound", [8, 12, 15, 17], False),
    "cinder_archer": ("cinder_archer", [1, 2, 4, 5], False),
    "abyssal_brute": ("chain_warden", [1, 2, 5, 6], False),
    "soul_wraith": ("soul_wraith", [1, 3, 5, 12], False),
    "cursed_sentinel": ("cursed_sentinel", [2, 9, 3, 5], True),
    "spawnling": ("spawnling", [2, 4, 9, 12], False),
    "soul_leaper": ("soul_leaper", [1, 3, 6, 7], False),
    "infernal_slime": ("infernal_slime", [1, 2, 12, 7], False),
    "voidbeast": ("voidbeast", [2, 4, 10, 3], False),
}


def main():
    for panel, (eid, idx, flip) in PICKS.items():
        fr = []
        for i in idx:
            im = Image.open(os.path.join(X, panel, f"{i:02d}.png")).convert("RGBA")
            im = im.crop(im.getbbox())
            if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
            fr.append(im.resize((im.width * UP, im.height * UP), Image.LANCZOS))
        cw = max(f.width for f in fr) + 8; ch = max(f.height for f in fr) + 8
        for k, f in enumerate(fr):
            cv = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            cv.alpha_composite(f, ((cw - f.width) // 2, ch - 4 - f.height))
            cv.save(os.path.join(OUT, f"{eid}_{k}.png"))
        print(eid, (cw, ch))


if __name__ == "__main__":
    main()
