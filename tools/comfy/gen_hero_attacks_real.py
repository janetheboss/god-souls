"""Painted attacks for the realistic hero: Wan 2.2 animates him holding each weapon (tools/comfy/gen_hero_gear.py) through
every move of tools/comfy/gen_hero_attacks.py. Clips go to tools/_gen/hero_i2v_real/<w>/<move>__sN/ with meta.json in the
installer's terms (start image at sheet scale: his height FIG_SHEET px), so
    HERO_I2V=hero_i2v_real PAINT_SUFFIX=_paint_real python tools/install_hero_attacks.py <w>
cuts them into art/hero/<w>_paint_real/. Also writes his ready stance per weapon: art/hero/sheet_real/ready_<w>.png.
Run: python tools/comfy/gen_hero_attacks_real.py [weapon[/move] ...]   (SEED_OFFSET=n re-rolls)
"""
import json, os, shutil, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import i2v
from gen_hero_attacks import WEAPONS
from gen_hero_gear import compose, FIG
from install_hero_attacks import key_out
from install_hero_moves import unshadow

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "hero_i2v_real")
SIZE = 704
FIG_SHEET = 262.0   # his height in game frames (install_hero_moves.FIG)
HERO = "a realistic dark knight in black plate armour with a long crimson cape and a black helm, side view facing right"
TAIL = ("then returns to his stance, fast powerful motion, the whole body moves, he stays in side profile facing right the "
        "whole time, one weapon, same character, same armour, same weapon, realistic dark fantasy, static camera, "
        "plain flat grey background")   # s0 takes were rendered without the profile / one-weapon words: he turned or grew a second blade


def prepare(w):
    """Start image (him + weapon, room ahead and above to swing), its meta, and his ready stance at sheet scale."""
    d = os.path.join(OUT, w)
    os.makedirs(d, exist_ok=True)
    rgb = np.asarray(compose(w).convert("RGB"))
    al = unshadow(rgb, key_out(rgb))
    al[np.abs(rgb.astype(int) - 128).max(-1) < 9] = 0   # enclosed background (inside the bow's string) the border key misses
    fig = Image.fromarray(np.dstack([rgb, al]), "RGBA")
    bb = fig.getbbox()
    fig = fig.crop(bb)
    r = FIG_SHEET / FIG
    stance = fig.resize((round(fig.width * r), round(fig.height * r)), Image.LANCZOS)
    os.makedirs(os.path.join(ROOT, "art", "hero", "sheet_real"), exist_ok=True)
    ready = Image.new("RGBA", (360, 300))
    ready.alpha_composite(stance, (180 - round((362 - bb[0]) * r), 300 - 8 - stance.height))   # torso at the centre, like the moves
    ready.save(os.path.join(ROOT, "art", "hero", "sheet_real", f"ready_{w}.png"))
    W, H = round(fig.width * 1.75), round(fig.height * 1.5)
    ox, oy = round(fig.width * 0.18), round(fig.height * 0.4)
    room = Image.new("RGBA", (W, H))
    room.alpha_composite(fig, (ox, oy))
    room.putpixel((0, 0), (0, 0, 0, 1))          # i2v.prep fits the content box: two invisible dots set it
    room.putpixel((W - 1, H - 1), (0, 0, 0, 1))
    room.save(os.path.join(d, "start.png"))
    s = (SIZE * 0.8) / max(W, H)
    feet_x = 372 - bb[0] + ox                     # his feet in base.png: x ~372, y = the figure's bottom
    meta = {"scale": s / r, "pad": [(SIZE - round(W * s)) // 2, (SIZE - round(H * s)) // 2],
            "start_size": [round(W * r), round(H * r)], "feet": [feet_x * r, (bb[3] - bb[1] + oy) * r]}
    json.dump(meta, open(os.path.join(d, "meta.json"), "w"), indent=1)
    return os.path.join(d, "start.png")


def main(args):
    jobs = [(w, m) for w, spec in WEAPONS.items() for m in spec[4] if not args or w in args or f"{w}/{m}" in args]
    off = int(os.environ.get("SEED_OFFSET", "0"))
    for i, (w, m) in enumerate(jobs):
        start = prepare(w)
        d = os.path.join(OUT, w, f"{m}__s{off}")
        if os.path.exists(os.path.join(d, "f032.png")):
            continue
        n = i2v.run(start, d, f"{HERO}, {WEAPONS[w][4][m]}, {TAIL}", seed=31 + i * 7 + off, size=SIZE, frames=33)
        shutil.copy(os.path.join(OUT, w, "meta.json"), os.path.join(d, "meta.json"))
        print(f"{i + 1}/{len(jobs)} {w}/{m} {n} frames", flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
