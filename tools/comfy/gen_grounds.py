"""What the floors of the rifts are made of: two materials a place, seen straight from above, made to repeat without a seam.
Run (ComfyUI on 127.0.0.1): python tools/comfy/gen_grounds.py [art_a|b ...]   -> tools/_gen/grounds/<art>_<a|b>__<take>.png, art/world/ground_<art>_<a|b>.jpg
A seam is hidden by cutting two overlapping edges along the line where they differ least.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image
import sdxl

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "grounds")
LOOK = ("(top down orthographic view straight from above:1.4), flat game ground texture, tileable surface material filling the whole picture, even soft lighting, no shadows from objects, "
        "photorealistic detail, dark fantasy")
NEG = "perspective, horizon, walls, room, objects, furniture, person, creature, vignette, dark corners, border, frame, text, circle emblem, single object, sky, blurry, depth of field"
G = {
    "0_a": "ancient worn dark basalt flagstones of many sizes fitted closely, ash and fine rubble in the joints, a few thin glowing ember cracks",
    "0_b": "black volcanic ash and gravel with small cinders, tiny bone fragments and faint glowing embers",
    "1_a": "heavy dark iron floor plates with rivets, worn steel edges, soot and scratches, thin bronze seams",
    "1_b": "scorched dark stone tiles covered in soot, cooled black slag drops and metal shavings",
    "2_a": "forest floor of deep green moss, fallen leaves, small roots, dark soil and tiny ferns",
    "2_b": "old overgrown broken cobblestones sunk in moss and dark earth, small roots between the stones",
    "3_a": "pale blue white polished marble floor tiles with thin gold inlay lines, a few hairline cracks",
    "3_b": "weathered cracked blue grey stone slabs with frost and pale dust, chips of broken marble",
    "4_a": "black polished marble floor tiles with fine crimson veins and narrow tarnished gold seams, worn",
    "4_b": "broken dark obsidian tiles, grey dust, cracks and dried blood stains",
    "6_a": "old damp crypt flagstones, dark grey green, moss and slime in the joints, small puddles",
    "6_b": "dark mud with shallow green water, small bones, pebbles and silt",
    "7_a": "packed snow over dark frozen stone, wind swept drifts and icy patches, fine cracks",
    "7_b": "dark blue translucent lake ice with white fracture lines and trapped air bubbles",
    "10_a": "golden desert sand with small wind ripples, scattered tiny pebbles",
    "10_b": "cracked dry desert earth with sand in the cracks, small half buried bleached bone fragments",
    "11_a": "ornate gothic cathedral floor of small dark red and black marble tiles in a geometric pattern with thin gold lines, worn and cracked",
    "11_b": "old dark stone church floor slabs stained with dried blood, wax drops and dust",
    "12_a": "dark wet cave rock floor with patches of glowing turquoise moss and tiny luminous mushrooms",
    "12_b": "dark river pebbles and gravel with small shining turquoise crystals, wet",
    "13_a": "wet old medieval cobblestone street, small rounded grey stones, dirty puddles, grime in the joints",
    "13_b": "trampled dark mud with straw, rotten planks, gravel and refuse",
    "14_a": "ancient violet grey carved stone paving slabs with faint engraved arcane lines, weathered edges",
    "14_b": "short violet grass and moss on broken grey rock with tiny amethyst crystals",
    "15_a": "living dark red flesh ground, muscle fibres, sinew and veins, wet and glistening",
    "15_b": "dark scabbed leathery skin with small bone splinters, pores and dried blood",
    "16_a": "old dark oak herringbone parquet floor, worn varnish, fine scratches",
    "16_b": "old dark wooden floor boards strewn with yellowed torn book pages and dust",
}


RE = {   # takes from 1 on: said anew where the first painting would not do
    "3_a": "(large square polished pale blue grey marble floor tiles in a regular grid:1.3), thin gold inlay lines between the tiles, fine hairline cracks, worn",
    "4_a": "(large square black marble floor tiles in a regular grid:1.3), subtle dark crimson veins, thin tarnished gold lines between the tiles, worn, scratched, dust",
    "6_b": "old crypt floor covered in dark wet silt and small pebbles, tiny bone fragments, green algae stains, damp",
    "7_a": "(smooth packed snow ground:1.3), wind swept, faint footprints, small frozen pebbles, blue shadows, patches of dark frozen soil showing through",
    "7_b": "(smooth dark blue frozen lake ice surface:1.3), long thin white crack lines, tiny trapped bubbles, dusting of snow",
    "14_b": "short violet and grey green moss and heather covering old violet grey stone, tiny amethyst crystal shards, fine gravel",
    "15_a": "(raw dark red muscle tissue surface:1.3), wet glistening fibres, thin blue and dark veins, membranes, organic",
    "16_a": "(straight old dark oak floor boards laid side by side:1.3), worn varnish, nail heads, fine scratches and gaps between boards",
    "16_b": "old dark oak floor boards with a few scattered torn yellowed paper scraps, thick dust and ink stains",
}


RE2 = {   # take 2
    "4_a": "(regular grid of square dark charcoal marble floor tiles with thin gold seams:1.3), uniform, evenly lit, soft crimson veins, old scratches and dust",
    "7_a": "(continuous white blue snow covered ground:1.3), wind ripples in the snow, small dark stones sticking out, soft blue shadows",
    "7_b": "(cloudy blue grey glacier ice floor with long branching white fissures:1.3), scratched, powder snow in the cracks",
}


def cut(a, b):
    """a and b: the same strip (H x o) from two edges. Where to go over from a to b: the line down it where they differ least (True = b)."""
    e = ((a.astype(float) - b.astype(float)) ** 2).sum(-1); h, o = e.shape; c = e.copy()
    for y in range(1, h):
        p = np.pad(c[y - 1], 1, constant_values=1e18); c[y] += np.minimum(np.minimum(p[:-2], p[1:-1]), p[2:])
    m = np.zeros((h, o)); x = int(c[-1].argmin())
    for y in range(h - 1, -1, -1):
        m[y, x:] = 1
        if y: lo = max(x - 1, 0); x = lo + int(c[y - 1, lo:x + 2].argmin())
    k = np.ones(9) / 9
    return np.apply_along_axis(lambda r: np.convolve(np.pad(r, 4, mode="edge"), k, "valid"), 1, m)[..., None]


def across(a, o):
    """the picture o narrower, its right edge running on into its left"""
    w = a.shape[1]; l, r = a[:, :o], a[:, w - o:]; m = cut(r, l); out = a[:, :w - o].astype(float); out[:, :o] = r * (1 - m) + l * m
    return out


def even(a):
    """no part of it lighter than another: a floor that repeats must not show where"""
    from scipy import ndimage as ndi
    a = a.astype(float); l = a.mean(-1); wide = ndi.gaussian_filter(l, 150, mode="reflect"); return np.clip(a * (l.mean() / np.maximum(wide, 8))[..., None] ** 0.85, 0, 255)


def seamless(im):
    a = even(np.asarray(im.convert("RGB"))); a = across(a, 220); a = across(a.transpose(1, 0, 2), 220).transpose(1, 0, 2)
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); ids = sys.argv[1:] or list(G); t = int(os.environ.get("TAKE", "0"))
    for k in ids:
        raw = os.path.join(OUT, f"{k}__{t}.png")
        if not os.path.exists(raw): sdxl.t2i(raw, f"{RE2[k] if t == 2 else RE.get(k, G[k]) if t else G[k]}, {LOOK}", seed=4400 + 71 * t + len(G[k]), w=1280, h=1280, neg=NEG, style="")
        s = seamless(Image.open(raw)); s = s.resize((1024, 1024), Image.LANCZOS); s.save(os.path.join(ROOT, "art", "world", f"ground_{k}.jpg"), quality=90); print(k, t, flush=True)
    print("done", flush=True)
