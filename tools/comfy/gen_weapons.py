"""Generates altar weapon pictures through the local ComfyUI (Wan 2.2 5B, one frame) in the hero's palette:
blackened steel, gold filigree, blood-red accents. Raw renders go to tools/_gen/<id>_<seed>.png for picking.
Run (ComfyUI running on 127.0.0.1:8188): python tools/comfy/gen_weapons.py [id ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v

OUT = os.path.join(os.path.dirname(__file__), "..", "_gen")
STYLE = ("hand-painted pixel art game item, dark fantasy, blackened steel with gold filigree and glowing blood red runes, "
         "centered, isolated on a plain flat dark grey background, crisp detailed pixel art, dramatic rim light")
NEG = "blurry, photo, 3d render, text, watermark, hands, person, character, multiple weapons, cropped, frame, border, ground, shadow"
ITEMS = {
    "sword": "a single ornate longsword lying diagonally, gold crossguard, red leather grip, ruby pommel",
    "spear": "a single ornate war spear lying diagonally, long leaf-shaped blade, gold collar, dark wooden shaft, red tassel",
    "hammer": "a single huge ornate war hammer lying diagonally, massive engraved rectangular steel head, gold bands, long handle",
    "bow": "a single ornate recurve longbow standing upright, dark wood limbs with gold tips, taut glowing string",
    "gun": "a single ornate gothic revolver pistol in side view, long engraved barrel, gold inlay, dark wooden grip",
    "daggers": "a pair of crossed ornate curved daggers, gold hilts, red grips",
    "claws": "a single ornate clawed gauntlet with four long curved steel blades, gold knuckle plates, glowing ember runes",
}


def main(only):
    os.makedirs(OUT, exist_ok=True)
    for wid, desc in ITEMS.items():
        if only and wid not in only: continue
        for seed in (11, 23):
            p = os.path.join(OUT, f"{wid}_{seed}.png")
            i2v.t2i(p, f"{desc}, {STYLE}", seed=seed, w=640, h=640, neg=NEG); print(p, flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
