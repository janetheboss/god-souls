"""The walls of the rifts as strips: one whole wall from its foot to its crown, going on for ever sideways.
Run (ComfyUI on 127.0.0.1): python tools/comfy/gen_walls.py [art ...]   (TAKE=n)  -> tools/_gen/grounds/w<art>__<take>.png
Then: python tools/comfy/gen_walls.py pick art:take ...   -> art/world/face_<art>.jpg
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image
import sdxl
from gen_grounds import OUT, ROOT, across

LOOK = ("(perfectly flat frontal elevation view:1.3), orthographic, one long wall filling the whole picture from its base at the bottom edge to its top at the upper edge, continuing past both sides, "
        "even dim lighting, dark fantasy game environment texture, photorealistic, highly detailed")
NEG = "perspective, vanishing point, floor, ground plane, ceiling, sky, room, corner, person, creature, text, watermark, frame, border, vignette, bright white, blurry, modern"
W = {
    "0": "cliff of black volcanic basalt, broken angular columns and ledges, thin glowing lava cracks, ruined carved stones stuck in the rock",
    "1": "wall of a giant infernal forge, dark riveted iron plates, round arched furnace doors of black brick glowing orange inside, bronze pipes, hanging chains",
    "2": "old forest bank of huge tangled tree roots, mossy boulders, ferns, thorny vines and dark earth",
    "4": "black marble palace wall, tall pilasters with tarnished gold capitals, deep crimson drapery hanging between them, carved gargoyle reliefs, heavy cornice",
    "6": "ancient crypt wall, rows of arched burial niches full of skulls and bones, old grey green stone blocks, moss, rusted iron rings, stone plinth",
    "7": "frozen cliff of dark rock and blue glacier ice, long hanging icicles, snow lying on every ledge",
    "10": "sandstone cliff in wind worn horizontal layers, giant fossil ribs and bleached bones sticking out of the rock, carved ancient reliefs half worn away",
    "11": "gothic cathedral wall, tall pointed blind arches, stone statues of hooded saints in niches, dark red stained glass windows glowing faintly, candle ledges, heavy plinth and cornice",
    "12": "wet dark teal cave wall, clusters of glowing turquoise crystals, luminous mushrooms on ledges, violet stone veins",
    "13": "row of old medieval timber framed house fronts side by side, boarded up doors and windows, one small window with faint yellow light, stone base, crooked beams, grime",
    "15": "wall of living dark red flesh, thick muscle strands and veins, pale rib bones arching up like pillars, wet membranes, rows of teeth",
    "16": "tall old carved oak bookcases side by side filled with worn leather books, dark wooden pillars between them, small brass lamps, carved plinth and cornice",
}


CLOSE = "(flat close up texture of a surface filling the entire picture from edge to edge:1.4), seen straight on, no sky, no ground, no horizon, even dim lighting, dark fantasy game texture, photorealistic, highly detailed: "
N = {
    "0": "black volcanic basalt rock face, broken angular columns and ledges packed tightly, thin glowing lava cracks between them",
    "2": "dense tangle of thick old tree roots and mossy boulders, ferns, thorny vines and dark earth between them",
    "4": "black marble palace wall panels, row of tall pilasters with tarnished gold capitals, plain deep crimson drapery hanging between them, heavy gold cornice above, plinth below",
    "7": "frozen rock face covered in blue glacier ice, long hanging icicles, ledges of snow",
    "10": "golden sandstone rock face in wind worn horizontal layers, giant fossil ribs and bleached bones set in the rock",
    "11": "gothic cathedral stone wall panels, row of tall pointed blind arches with dark red stained glass windows, hooded stone saints in niches between them, plinth below, carved cornice above",
    "13": "row of old medieval timber framed house fronts, crooked dark beams, boarded doors and small windows, stone base, grime",
    "16": "tall old carved oak bookcase filled with rows of worn leather books, dark wooden pillars between the shelves, small brass lamps",
    "12": "wet dark teal cave rock face with clusters of glowing turquoise crystals and small luminous mushrooms on ledges",
    "15": "living dark red flesh wall, thick muscle strands and veins, pale rib bones arching up in a row, wet membranes",
}


def strip(im):
    a = np.asarray(im.convert("RGB")).astype(float); l = a.mean((0, 2)); k = np.ones(301) / 301
    wide = np.convolve(np.pad(l, 150, mode="edge"), k, "valid"); a = np.clip(a * (l.mean() / np.maximum(wide, 8))[None, :, None] ** 0.8, 0, 255)
    return Image.fromarray(across(a, 260).clip(0, 255).astype("uint8"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1:2] == ["pick"]:
        for s in sys.argv[2:]:
            k, t, *cut = s.split(":"); im = Image.open(os.path.join(OUT, f"w{k}__{t}.png")); y0, y1, x0, x1 = [float(c) for c in cut] + [0, 1, 0, 1][len(cut):]      # art:take[:top:bottom:left:right], shares of the picture
            im = strip(im.crop((int(x0 * im.width), int(y0 * im.height), int(x1 * im.width), int(y1 * im.height)))); im.resize((round(im.width * 768 / im.height), 768), Image.LANCZOS).save(os.path.join(ROOT, "art", "world", f"face_{k}.jpg"), quality=90)
    else:
        t = int(os.environ.get("TAKE", "0"))
        for k in sys.argv[1:] or list(W):
            raw = os.path.join(OUT, f"w{k}__{t}.png")
            if t >= 5 and not os.path.exists(raw): sdxl.t2i(raw, CLOSE + N[k], seed=9300 + 37 * t + int(k), w=1536, h=640, neg=NEG + ", landscape, tree trunk, crucifix, statue", style="")   # takes from 5 on: the second wording
            if not os.path.exists(raw): sdxl.t2i(raw, f"{W[k]}, {LOOK}", seed=8100 + 37 * t + int(k), w=1536, h=640, neg=NEG, style=""); print(k, t, flush=True)
        print("done", flush=True)
