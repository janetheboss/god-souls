"""Hades-like floor renders through the local ComfyUI (Wan 2.2 5B, one frame): large hand-painted carved stone slabs with ink
outlines and Greek key borders, seen straight from above, muted so characters stay readable.
Raw renders: tools/_gen/htile_<i>_<seed>.png. Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hades_tiles.py [i ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v

OUT = os.path.join(os.path.dirname(__file__), "..", "_gen")
LOOK = ("game floor texture seen straight from above, hand-painted illustration with dark ink outlines, large carved stone floor slabs "
        "in an ancient Greek underworld temple, a few cracks, worn edges, painterly brush texture, muted low-contrast colours, even soft light, "
        "flat orthographic top-down view, no perspective, fills the whole image")
NEG = ("perspective, horizon, walls, sky, people, characters, objects, furniture, text, watermark, frame, border, vignette, "
       "bright neon, glowing lines, high contrast, blurry, photo, 3d render")
THEMES = [
    "dark charcoal basalt slabs with faint dull red veins and ash",                      # 0 Ashen Threshold
    "soot-blackened iron-grey forge flagstones with dull ember-orange grout",            # 1 Eternal Forge
    "mossy dark green-grey stone slabs with roots and moss in the joints",               # 2 Thornwild
    "pale weathered blue-grey marble slabs with thin dull gold inlay",                   # 3 Astral Citadel
    "black and deep purple polished stone slabs with thin dull crimson inlay",           # 4 Blackened Throne
    "warm dark brown temple stone slabs with a Greek key meander border",                # 5 hub
]


def main(only):
    os.makedirs(OUT, exist_ok=True)
    for i, t in enumerate(THEMES):
        if only and str(i) not in only: continue
        for seed in (3, 19):
            p = os.path.join(OUT, f"htile_{i}_{seed}.png")
            if os.path.exists(p): continue
            i2v.t2i(p, f"{t}, {LOOK}", seed=seed, w=512, h=512, neg=NEG); print(p, flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
