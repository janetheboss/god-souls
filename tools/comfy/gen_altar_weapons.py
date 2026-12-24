"""The seven weapons of the altar, designed anew (local ComfyUI, tools/comfy/sdxl.py): each alone, cut out, several takes to choose from.
Render:  python tools/comfy/gen_altar_weapons.py [id ...]     -> tools/_gen/weapons/<id>__<take>.png   (TAKES=4, FROM=0)
Install: python tools/comfy/gen_altar_weapons.py sword=2 ...   -> art/ui/pick_<id>.png (the altar's scenes, the skill tree and the 3D weapon in his hand come from it)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sdxl
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "weapons")
LOOK = ("legendary dark fantasy weapon concept art, single weapon alone, whole weapon visible, massive imposing design, sharp clear silhouette, masterwork detail, "
        "worn blackened steel, plain light grey studio background")
NEG = "person, hand, character, multiple weapons, weapon rack, stand, cropped, cut off, thin, flimsy, toy, plastic, modern, text, border, simple, blurry"
# id: (the words, canvas, what it must not be). All but the sword are painted over a shape drawn here: told in words alone the painter makes
# a demon of the hammer and a raven of the bow.
WEAPONS = {
    "sword": ("(an enormous broad demonic greatsword:1.4), wide jagged black steel blade split by glowing molten crimson cracks, a horned demon skull as crossguard with iron wings, long grip wrapped in dark leather and chain, spiked pommel", (768, 1280), ""),
    "spear": ("(a monstrous war glaive spear weapon:1.4), a huge barbed blade of carved pale bone and black iron with a glowing green gem in its heart, small horned skull where blade meets shaft, black iron bound shaft wound with spine bones", (640, 1344), "sword"),
    "hammer": ("(a colossal two handed war hammer weapon:1.5), gigantic square hammer head of black stone and dark iron with golden glowing cracks, gold trimmed rune plates and gothic spikes, thick iron bound shaft, crimson leather grip", (896, 1216), "axe, face, portrait, demon, man"),
    "bow": ("(a great ornate recurve longbow weapon:1.5), limbs of dark star metal edged with sharp silver feather blades like wings, a glowing blue star gem in the grip, a thin shining string, silver engraving", (832, 1216), "bird, raven, animal, arrow, crossbow, sword"),
    "gun": ("(a huge ornate gothic hand cannon revolver weapon:1.4), side view, thick octagonal barrel ending in a roaring gold and black steel dragon head muzzle, massive engraved cylinder glowing orange inside, curved dark horn grip with gold", (1216, 832), "rifle, two guns, animal, creature"),
    "daggers": ("(one wicked curved assassin dagger weapon:1.5), serrated curved blade of black glass with a glowing violet edge, guard shaped like folded raven wings, black leather grip with silver rings, spiked silver pommel", (704, 1216), "two daggers, long sword, bird"),
    "claws": ("(one bladed beast gauntlet weapon with four very long curved black steel sword blades:1.6), the long razor sharp blades glow turquoise along their edges and rise from a snarling silver wolf head plate, layered black iron forearm armour below, fur and leather straps, no fingers", (896, 1152), "fingers, fingertips, glove, skin, arm, wrist, two gauntlets, full wolf, animal body"),
}


def shape(w, size):
    """What the weapon is, in greys: seen from the front, upright, lit from the left."""
    import math, random
    import numpy as np
    from PIL import ImageDraw, ImageFilter
    W, H = size; k = 2; im = Image.new("L", (W * k, H * k), 0); d = ImageDraw.Draw(im); c = W / 2; rnd = random.Random(len(w))
    P = lambda pts, v: d.polygon([(x * k, y * k) for x, y in pts], fill=v)
    both = lambda pts, v: (P(pts, v), P([(2 * c - x, y) for x, y in pts], v))
    if w == "hammer":
        P([(c - 26, 330), (c + 26, 330), (c + 24, H - 60), (c - 24, H - 60)], 120); P([(c - 34, H - 90), (c + 34, H - 90), (c, H - 20)], 170)
        for y in range(480, H - 120, 90): P([(c - 32, y), (c + 32, y), (c + 32, y + 22), (c - 32, y + 22)], 190)
        P([(c - 200, 110), (c + 200, 110), (c + 215, 380), (c - 215, 380)], 105); both([(c - 200, 90), (c - 330, 60), (c - 345, 430), (c - 210, 400)], 160)
        both([(c - 330, 110), (c - 400, 130), (c - 400, 360), (c - 340, 380)], 120); P([(c - 90, 110), (c, 14), (c + 90, 110)], 170); P([(c - 60, 150), (c + 60, 150), (c + 60, 340), (c, 380), (c - 60, 340)], 215)
        both([(c - 270, 70), (c - 240, 8), (c - 215, 90)], 190); both([(c - 150, 380), (c - 120, 450), (c - 90, 380)], 180)
    if w == "spear":
        P([(c - 17, 520), (c + 17, 520), (c + 15, H - 60), (c - 15, H - 60)], 125); P([(c - 24, H - 90), (c + 24, H - 90), (c, H - 10)], 180)
        for y in range(600, H - 130, 78): P([(c - 25, y), (c + 25, y), (c + 25, y + 18), (c - 25, y + 18)], 185)
        P([(c, 12), (c + 74, 210), (c + 58, 420), (c, 520), (c - 58, 420), (c - 74, 210)], 175); P([(c, 40), (c + 14, 400), (c - 14, 400)], 235)
        both([(c - 66, 260), (c - 168, 170), (c - 150, 300), (c - 60, 370)], 150); both([(c - 58, 400), (c - 190, 400), (c - 130, 480), (c - 34, 505)], 165); P([(c - 30, 420), (c, 380), (c + 30, 420), (c, 470)], 250); P([(c - 44, 505), (c + 44, 505), (c + 30, 590), (c - 30, 590)], 200)
    if w == "bow":
        q = [(c + 190 - 330 * math.sin(math.pi * t) ** 0.85 + (120 if t < .04 or t > .96 else 0) * 0, 60 + (H - 120) * t) for t in [i / 60 for i in range(61)]]
        for (x0, y0), (x1, y1), t in zip(q, q[1:], [i / 60 for i in range(60)]):
            th = 20 + 34 * math.sin(math.pi * min(t, 1 - t) * 1.6) + (22 if abs(t - .5) < .06 else 0); d.line([(x0 * k, y0 * k), (x1 * k, y1 * k)], fill=150, width=int(th * k))
        for i in range(5, 56, 4):
            if 26 < i < 34: continue
            x, y = q[i]; up = -1 if i < 30 else 1; l = 60 + 46 * math.sin(math.pi * i / 60 * 2) ** 2; P([(x - 8, y - 20), (x - l, y + up * l * .8), (x - 8, y + 20)], 205)
        d.line([(q[0][0] * k, q[0][1] * k), (q[-1][0] * k, q[-1][1] * k)], fill=240, width=5 * k); P([(q[30][0] - 30, H / 2), (q[30][0], H / 2 - 44), (q[30][0] + 30, H / 2), (q[30][0], H / 2 + 44)], 250)
        both_y = [(q[0][0] - 14, q[0][1] + 6), (q[0][0] + 74, q[0][1] - 46), (q[0][0] + 20, q[0][1] + 34)]; P(both_y, 190); P([(x, H - y) for x, y in both_y], 190)
    if w == "daggers":
        P([(c - 150, 40), (c - 40, 170), (c + 40, 420), (c + 52, 730), (c - 46, 730), (c - 60, 480), (c - 110, 240)], 165); P([(c - 150, 40), (c - 85, 210), (c - 30, 470), (c - 18, 730), (c - 46, 730), (c - 60, 480), (c - 110, 240)], 235)
        for y in (300, 390, 480, 570): P([(c + 18 + (y - 300) * .1, y), (c + 78 + (y - 300) * .06, y + 14), (c + 34 + (y - 300) * .08, y + 58)], 150)
        both([(c - 30, 730), (c - 190, 660), (c - 150, 760), (c - 175, 800), (c - 30, 800)], 185); P([(c - 40, 722), (c + 40, 722), (c + 40, 808), (c - 40, 808)], 215); P([(c - 30, 790), (c + 30, 790), (c + 26, 1080), (c - 26, 1080)], 105)
        for y in (840, 920, 1000): P([(c - 35, y), (c + 35, y), (c + 35, y + 18), (c - 35, y + 18)], 200)
        P([(c - 48, 1080), (c + 48, 1080), (c, 1190)], 190)
    if w == "claws":
        for i, x in enumerate((-190, -66, 62, 185)):
            top = 40 + 46 * abs(i - 1.5); b = c + x; tip = b + x * .28 + 34; P([(b - 40, 560), (b - 44 + x * .12, 330), (tip, top), (b + 34 + x * .16, 340), (b + 38, 560)], 165); P([(b + 8, 560), (b + 6 + x * .12, 330), (tip, top), (b + 34 + x * .16, 340), (b + 38, 560)], 225)
        P([(c - 245, 540), (c + 235, 540), (c + 205, 800), (c - 215, 800)], 130); P([(c - 100, 560), (c - 130, 500), (c - 50, 540), (c + 50, 540), (c + 130, 500), (c + 100, 560), (c + 60, 740), (c, 790), (c - 60, 740)], 205)
        for y, h_ in ((810, 26), (870, 30), (930, 34), (990, 38)): P([(c - 200 + h_, y), (c + 195 - h_, y), (c + 185 - h_, y + 46), (c - 190 + h_, y + 46)], 175 if y % 120 else 120)
        P([(c - 185, 1040), (c + 180, 1040), (c + 205, 1130), (c - 210, 1130)], 95)
    a = np.asarray(im.resize((W, H), Image.LANCZOS)).astype(float); m = np.clip(a / 60, 0, 1); n = np.random.default_rng(3).normal(0, 1, (H, W)); n = np.asarray(Image.fromarray(((n - n.min()) / np.ptp(n) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(3))).astype(float); n = (n - n.mean()) / n.std()
    lit = np.asarray(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(12))).astype(float); lit = np.gradient(lit, axis=1) * 6      # the left edges catch the light
    g = a * 0.62 + n * 12 + lit; rgb = np.stack([g * 1.0, g * .97, g * 1.0], -1) * m[..., None] + 172 * (1 - m[..., None]); return Image.fromarray(rgb.clip(0, 255).astype("uint8"))


def render(ids):
    os.makedirs(OUT, exist_ok=True); first, takes = int(os.environ.get("FROM", "0")), int(os.environ.get("TAKES", "3"))
    for t in range(first, first + takes):
        for w in ids:
            out = os.path.join(OUT, f"{w}__{t}.png"); words, size, no = WEAPONS[w]; neg = NEG + (", " + no if no else "")
            if os.path.exists(out): continue
            if w == "gun":      # the old revolver lends its shape
                b = Image.open(os.path.join(ROOT, "art", "ui", "pick_orig", "pick_gun.png")).convert("RGBA"); r = min(size[0] * .92 / b.width, size[1] * .92 / b.height); b = b.resize((int(b.width * r), int(b.height * r)), Image.LANCZOS)
                src = Image.new("RGBA", size, (172, 172, 172, 255)); src.alpha_composite(b, ((size[0] - b.width) // 2, (size[1] - b.height) // 2)); src = src.convert("RGB")
            if w == "sword": sdxl.t2i(out, f"{words}, {LOOK}", seed=3100 + 53 * t + len(words), w=size[0], h=size[1], neg=neg)
            else: sdxl.i2i(src if w == "gun" else shape(w, size), out, f"{words}, {LOOK}", seed=5100 + 53 * t + len(words), denoise=0.74 + 0.05 * (t % 3) - (0.14 if w == "claws" else 0.0), neg=neg)
            sdxl.cut_file(out, out); sdxl.trim(out); print(w, t, flush=True)
    print("done", flush=True)


def pair(one, lean, apart):
    """Two of them, the second a mirror of the first, side by side; apart below nought: crossed."""
    from PIL import ImageOps
    r = one.rotate(lean, Image.BICUBIC, expand=True); l = ImageOps.mirror(r); w, h = r.size; s = int(w * apart)
    out = Image.new("RGBA", (w + abs(s), h)); out.alpha_composite(r, (max(-s, 0), 0)); out.alpha_composite(l, (max(s, 0), 0)); return out.crop(out.getbbox())


def install(w, t):
    from PIL import ImageOps
    ui = lambda n: os.path.join(ROOT, "art", "ui", f"pick_{n}.png"); im = Image.open(os.path.join(OUT, f"{w}__{t}.png")).convert("RGBA"); im = im.crop(im.getbbox())
    if w == "gun": im = ImageOps.mirror(im)      # its muzzle to the right
    if w in ("sword", "daggers"): im = im.rotate(180)      # painted point down
    im.thumbnail((1000, 1000), Image.LANCZOS)
    if w == "daggers": im.save(ui("dagger")); im = pair(im, 34, -0.2)
    if w == "claws": im = im.crop((0, 0, int(im.width * 0.497), im.height)); im = im.crop(im.getbbox()); im.save(ui("claw")); im = pair(im, 9, 0.98)      # painted as a pair: the left one twice
    im.thumbnail((1000, 1000), Image.LANCZOS); im.save(ui(w)); print("installed", w, t, im.size)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and "=" in a[0]: [install(*p.split("=")) for p in a]
    else: render(a or list(WEAPONS))
