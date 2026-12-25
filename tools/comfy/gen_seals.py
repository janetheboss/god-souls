"""The great round floor piece of each rift's arena, seen straight from above.
Run (ComfyUI on 127.0.0.1): python tools/comfy/gen_seals.py [art ...]  (TAKE=n) -> tools/_gen/grounds/s<art>__<take>.png ; pick art:take ... -> art/world/seal_<art>.png
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image
import sdxl
from gen_grounds import OUT, ROOT

LOOK = ", (one perfect circle seen straight from above:1.4), top down orthographic, the circle fills the whole picture, plain black background outside it, even lighting, dark fantasy, photorealistic, worn and cracked, highly detailed"
NEG = "perspective, side view, person, face, letters, text, watermark, frame, square, table, plate, coin, blurry, bright white"
S = {
    "0": "ancient round basalt floor seal carved with a horned gate and chains, glowing lava in the carved grooves, ash",
    "1": "huge round cast iron floor grate with gear teeth and hammer reliefs, orange molten glow between the bars, rivets",
    "2": "round overgrown stone circle floor with a spiral of thick roots and thorns, moss and glowing green runes",
    "3": "round marble floor medallion with a golden sun and star compass inlay, pale blue stone, gold rings",
    "4": "round black marble floor medallion with a broken golden crown and crimson enamel rays, tarnished gold rings",
    "6": "round crypt floor seal of grey green stone with a ring of carved skulls and an hourglass, moss in the grooves, shallow water",
    "7": "round frozen stone floor seal with a snowflake rune star, ice filling the carved grooves, snow at its rim",
    "10": "round sandstone floor sundial with a carved sun with rays and a scarab, half covered by sand",
    "11": "round cathedral floor mosaic, gothic rose window pattern in dark red, black and gold tiles, dried blood",
    "12": "round cave floor ring of glowing turquoise crystals and luminous mushrooms around a carved spiral in dark teal stone",
    "13": "round old town square cobblestone pattern with an iron sewer cover in the middle, grime, puddles, faint green slime",
    "14": "round violet stone arcane floor circle with orbit rings and amethyst crystals set in it, faint violet glow, broken edge",
    "15": "round living flesh floor, ring of teeth around a closed eyelid like scar, veins and sinew spiralling outwards, wet dark red",
    "16": "round inlaid wooden floor medallion with an open book and an astrolabe in brass and dark oak, scattered torn pages",
}

if __name__ == "__main__":
    if sys.argv[1:2] == ["pick"]:
        for s in sys.argv[2:]:
            k, t, *ring = s.split(":"); im = Image.open(os.path.join(OUT, f"s{k}__{t}.png")).convert("RGB"); a = np.asarray(im).astype(float); h, w, _ = a.shape
            cx, cy, r = [float(v) * w for v in ring] or (w * 0.5, h * 0.5, w * 0.46); yy, xx = np.mgrid[:h, :w]      # art:take[:middle x:y:radius], shares of the picture
            ang = np.arctan2(yy - cy, xx - cx); rng = np.random.default_rng(int(k)); rag = sum(rng.uniform(.2, 1) * np.sin(ang * n + rng.uniform(0, 6.3)) for n in (5, 9, 14, 23, 37)) * 0.006
            al = np.clip((1.0 + rag - np.hypot(xx - cx, yy - cy) / r) / 0.05, 0, 1); out = np.dstack([a, al * 255]).clip(0, 255).astype("uint8")
            Image.fromarray(out).crop((int(cx - r * 1.03), int(cy - r * 1.03), int(cx + r * 1.03), int(cy + r * 1.03))).resize((768, 768), Image.LANCZOS).save(os.path.join(ROOT, "art", "world", f"seal_{k}.png"))
    else:
        t = int(os.environ.get("TAKE", "0"))
        for k in sys.argv[1:] or list(S):
            raw = os.path.join(OUT, f"s{k}__{t}.png")
            if not os.path.exists(raw): sdxl.t2i(raw, S[k] + LOOK, seed=6100 + 37 * t + int(k), w=1024, h=1024, neg=NEG, style=""); print(k, t, flush=True)
        print("done", flush=True)
