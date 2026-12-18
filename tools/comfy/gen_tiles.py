"""Generates floor and wall textures per floor through the local ComfyUI (Wan 2.2 5B, one frame), seen straight from above.
Raw renders: tools/_gen/tile_<floor|wall>_<i>_<seed>.png; tools/make_tiles.py makes them seamless and installs them.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_tiles.py"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v

OUT = os.path.join(os.path.dirname(__file__), "..", "_gen")
TOP = "seamless tileable game texture, flat top-down orthographic view, hand-painted pixel art, dark fantasy, even lighting, no perspective"
NEG = "blurry, photo, perspective, horizon, text, watermark, person, character, objects, furniture, frame, border, vignette"
FLOORS = [
    "cracked black basalt flagstone floor with thin glowing red fissures and grey ash",
    "black obsidian forge floor plates with molten orange lava seams and soot",
    "mossy overgrown dark stone slab floor with roots and green moss in the cracks",
    "pale weathered marble floor tiles with thin gold inlay lines and storm-blue tint",
    "polished black obsidian floor tiles with crimson veins and gold trim lines",
    "dark temple stone floor of large worn slabs with faint gold rune inlay",
]
WALLS = [
    "dark basalt brick wall with red ember glow in the mortar",
    "black iron and soot-stained brick forge wall with orange glow",
    "dark mossy stone brick wall with creeping roots",
    "pale marble block wall with gold trim",
    "black obsidian block wall with crimson veins",
    "dark temple stone brick wall with faint gold runes",
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for kind, lst in (("floor", FLOORS), ("wall", WALLS)):
        for i, desc in enumerate(lst):
            for seed in (11, 23):
                p = os.path.join(OUT, f"tile_{kind}_{i}_{seed}.png")
                i2v.t2i(p, f"{desc}, {TOP}", seed=seed, w=512, h=512, neg=NEG); print(p, flush=True)


if __name__ == "__main__":
    main()
