"""Hades-inspired renders through the local ComfyUI (Wan 2.2 5B, one frame): bold dark ink outlines, hand-painted, saturated colour,
strong rim light, three-quarter top-down view, in the game's red/black/gold palette. One isolated subject per render on flat grey.
Raw renders: tools/_gen/h_<kind>_<id>_<seed>.png. Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hades.py [props|creatures] [id ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v
from gen_props import ITEMS as PROPS

OUT = os.path.join(os.path.dirname(__file__), "..", "_gen")
LOOK = ("in the style of a hand-painted isometric action roguelike, bold dark ink outlines, vibrant saturated colours, strong rim light, "
        "painterly cel shading, Greek underworld dark fantasy, three-quarter top-down view, single subject, full body, centered, "
        "isolated on a plain flat dark grey background, high detail game sprite")
NEG = ("blurry, photo, 3d render, text, watermark, multiple subjects, cropped, cut off, frame, border, floor, ground, scenery, "
       "background details, shadow, deformed, extra limbs")
CREATURES = {
    "thorn_crawler": "a giant thorned beetle-scorpion beast of black bark and crimson thorns, facing right",
    "spore_shaman": "a hunched fungal shaman with a glowing green mushroom cap hood and a gnarled staff, facing right",
    "root_stalker": "a lean wooden dryad warrior made of twisted roots holding a thorn club, facing right",
    "bramble_brute": "a huge hulking brute covered in bramble armour and moss, massive fists, facing right",
    "astral_sentinel": "a tall celestial sentinel in white and gold plate armour with a glowing halo and a star spear, facing right",
    "storm_wisp": "a floating crackling blue lightning spirit with a mask-like face and trailing storm wisps",
    "gilded_lancer": "a charging gilded knight with a long golden lance and blue cape, facing right",
    "seraph_knight": "a winged seraph knight in silver and gold armour with feathered wings and a holy sword, facing right",
    "void_acolyte": "a hooded void cultist in black and purple robes casting violet void magic, facing right",
    "throne_guard": "an armoured black and crimson royal guard with a tower shield and halberd, facing right",
    "shade_stalker": "a lean shadow assassin wreathed in black smoke with glowing red eyes and twin blades, facing right",
    "fallen_champion": "a towering fallen champion in cracked black and gold armour with a burning greatsword, facing right",
    "heart_tree": "a colossal corrupted tree monster with a glowing crimson heart in its trunk and grasping root arms",
    "storm_archon": "a giant storm archon god in gold armour with lightning wings and a thunderbolt spear, facing right",
    "god_king": "a colossal fallen god-king on foot in blackened gold armour with a crimson cape, a burning crown and a great sceptre, facing right",
}


def main(kind, only):
    os.makedirs(OUT, exist_ok=True)
    items = PROPS if kind == "props" else CREATURES
    for name, desc in items.items():
        if only and name not in only: continue
        for seed in (5, 17):
            p = os.path.join(OUT, f"h_{kind}_{name}_{seed}.png")
            if os.path.exists(p): continue
            i2v.t2i(p, f"{desc}, {LOOK}", seed=seed, w=512, h=640, neg=NEG); print(p, flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
