"""Generates room/hub structures through the local ComfyUI (Wan 2.2 5B, one frame), one isolated object per render in the
dark-fantasy palette of floor 1 (black basalt, gold trim, crimson cloth, ember fire). Raw renders: tools/_gen/prop_<name>_<seed>.png.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_props.py [name ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v

OUT = os.path.join(os.path.dirname(__file__), "..", "_gen")
STYLE = ("hand-painted pixel art dark fantasy game prop, three-quarter top-down view, single object, centered, "
         "isolated on a plain flat dark grey background, crisp detailed pixel art, warm rim light")
NEG = "blurry, photo, 3d render, text, watermark, person, character, multiple objects, cropped, frame, border, floor, ground, scenery, shadow"
ITEMS = {
    "arch": "a ruined gothic stone archway, black basalt with gold trim",
    "banner": "a tall hanging crimson war banner with a black sigil and gold fringe on an iron pole",
    "brazier": "a tall iron brazier on a stone pedestal with roaring orange fire",
    "brazier2": "a gothic bronze fire bowl on a short black stone plinth with orange flames",
    "candelabra": "a tall gold gothic candelabra with five lit candles",
    "chest": "an ornate black and gold treasure chest with red velvet trim, closed",
    "column": "a tall square black basalt pillar with gold bands and a carved capital",
    "column_ornate": "a tall ornate gothic pillar of dark stone with gold filigree and glowing red runes",
    "crystal": "a cluster of jagged glowing violet crystals growing from dark rock",
    "flame_blue": "a black iron soul lantern post with a tall blue ghost flame",
    "gate": "a tall gothic iron portcullis gate between two spired black stone pillars",
    "obelisk": "a tall black stone obelisk carved with glowing red runes",
    "portal": "a gothic stone portal arch filled with swirling crimson energy",
    "rune": "a round glowing violet magic rune circle carved into a stone disc, seen from above",
    "statue": "a weathered grey marble statue of a kneeling hooded knight on a stone plinth",
    "urn": "a tall ornate bronze funeral urn with gold handles",
}


def main(only):
    os.makedirs(OUT, exist_ok=True)
    for name, desc in ITEMS.items():
        if only and name not in only: continue
        for seed in (11, 23):
            p = os.path.join(OUT, f"prop_{name}_{seed}.png")
            i2v.t2i(p, f"{desc}, {STYLE}", seed=seed, w=512, h=640, neg=NEG); print(p, flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
