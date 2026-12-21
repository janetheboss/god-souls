"""Painted sprites for the summons and pets (SetMechanicsData.ALLIES), through the local ComfyUI (Wan 2.2 5B, one frame).
Each creature is rendered on black, cut out (compose_real_icons.cutout) and saved facing right to art/allies/<kind>.png.
Run: python tools/comfy/gen_allies.py [kind ...]   (SEED_OFFSET=n re-rolls)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import i2v
from PIL import Image
import numpy as np
from scipy import ndimage as ndi


def cutout(im):
    """RGBA: the creature kept, only the black background joined to the border made transparent (no interior holes:
    a creature's dark fur or armour is part of it, unlike the gap inside a ring icon)."""
    a = np.asarray(im.convert("RGB"), float)
    lum = a.max(-1)
    border = np.concatenate([lum[0], lum[-1], lum[:, 0], lum[:, -1]])
    lab, _ = ndi.label(lum < max(16.0, np.percentile(border, 90) + 10))
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    bg = np.isin(lab, edge[edge > 0])
    alpha = np.clip(np.maximum(ndi.gaussian_filter((~bg).astype(float), 1.0), (lum - 6) / 40.0), 0, 1)
    return Image.fromarray(np.dstack([a, alpha * 255]).astype(np.uint8), "RGBA")

RAW = os.path.join(HERE, "..", "_gen", "allies")
OUT = os.path.join(HERE, "..", "..", "art", "allies")
STYLE = "full body, side view facing right, dark fantasy creature, realistic digital painting, dramatic rim light, isolated on pure black background"
NEG = "text, watermark, frame, border, multiple creatures, floor, cropped, cut off, blurry, cartoon, pixel art, nude, sexualized"
ALLIES = {
    "imp": "small fast red imp demon with little horns and bat wings, crouched ready to pounce, glowing orange eyes",
    "void_lord": "hovering void lord demon in dark violet robes with an empty glowing purple face and floating dark orbs",
    "succubus": "winged demon sorceress in long dark crimson robes and armour with curved horns, casting violet magic, fully clothed",
    "dread_knight": "towering dread knight in black and crimson spiked plate armour with a horned helm and a great sword",
    "soldier": "spectral undead soldier in rusted iron armour with a sword and shield, glowing green ghostly fire",
    "executioner": "huge iron executioner in steel grey armour lit by bright green spectral fire, a massive axe, strong rim light, whole body clearly visible",
    "wraith": "floating hooded soul wraith of violet and green spectral fire with a skull face",
    "guardian": "giant golem of grey stone and iron glowing with bright green spectral fire in its cracks, chains on its arms, whole body clearly visible",
    "bat": "shadow bat with wide dark violet wings and glowing eyes, flying",
    "hound": "large armoured hunting hound with bronze fittings, snarling, running",
    "crow": "spectral crow of glowing pale blue feathers, wings spread, flying",
    "fox": "realistic wild fox with detailed russet and dark fur, faint glowing emerald runes on its flank, green eyes, standing, whole animal visible",
}


def main(only):
    os.makedirs(RAW, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    for i, (k, desc) in enumerate(ALLIES.items()):
        if only and k not in only:
            continue
        raw = os.path.join(RAW, k + ".png")
        if (only and os.environ.get("RECUT") != "1") or not os.path.exists(raw):   # RECUT=1: cut existing renders again
            i2v.t2i(raw, f"{desc}, {STYLE}", seed=11 + i * 5 + int(os.environ.get("SEED_OFFSET", "0")), w=512, h=512, neg=NEG)
        im = cutout(Image.open(raw).convert("RGB"))
        bb = im.getbbox()
        im = im.crop(bb)
        s = 160 / max(im.size)
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)
        im.save(os.path.join(OUT, k + ".png"))
        print(f"{i + 1}/{len(ALLIES)} {k}", flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
