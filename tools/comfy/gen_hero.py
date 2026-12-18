"""Hades-style hero: one key still per weapon through the local ComfyUI (Wan 2.2 5B, one frame), then short animation clips from
those stills (tools/comfy/i2v.py). Raw output: tools/_gen/hero_still_<weapon>_<seed>.png and tools/_gen/hero_<anim>/fNNN.png.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hero.py stills | clips"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v
from gen_hades import LOOK, NEG

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "tools", "_gen")
HERO = ("a young dark hero with messy black hair, pale face, black plate armour with bronze-gold trim, a long tattered crimson cape "
        "and a crimson scarf, full body, side three-quarter view facing right")
WEAPONS = {
    "none": "standing ready with empty hands",
    "sword": "holding a longsword",
    "spear": "holding a long spear",
    "hammer": "holding a huge stone war hammer",
    "bow": "holding a recurve bow",
    "gun": "holding a gothic revolver",
    "daggers": "holding two curved daggers",
    "claws": "wearing clawed gauntlets with long steel blades",
}


def stills(only):
    for w, held in WEAPONS.items():
        if only and w not in only: continue
        for seed in (7, 31):
            p = os.path.join(OUT, f"hero_still_{w}_{seed}.png")
            if not os.path.exists(p):
                i2v.t2i(p, f"{HERO}, {held}, {LOOK}", seed=seed, w=512, h=640, neg=NEG); print(p, flush=True)


if __name__ == "__main__":
    if sys.argv[1] == "stills": stills(sys.argv[2:])
