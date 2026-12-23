"""The realistic hero (tools/_gen/hero_base/base.png) holding each weapon: the altar painting of it (art/ui/pick_<w>.png)
scaled, turned and set into his hand, lowered at his side. These composites are the start frame of every clip of that
weapon (its idle-with-weapon and its attacks), so the weapon keeps the altar look and he keeps his.
Run: python tools/comfy/gen_hero_gear.py            -> tools/_gen/hero_gear/<w>.png (+ a contact sheet in tools/_review)
"""
import math, os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASE = os.path.join(ROOT, "tools", "_gen", "hero_base", "base_cut.png")   # base.png cut out by BiRefNet (gen_hero_base.py pick=...)
OUT = os.path.join(ROOT, "tools", "_gen", "hero_gear")
FIG = 660.0                          # his height in base.png (y 30..690)
NEAR, FAR = (368, 380), (441, 372)   # his hands in base.png
# weapon: [(pick grip, pick tip, length in hero heights, hand, angle of grip->tip in degrees, 0 = facing, 90 = down), ...]
GEAR = {   # measured on the second altar set (tools/comfy/gen_altar.py, altar2)
    "sword": [((60, 70), (505, 470), 0.5, NEAR, 62)],
    "spear": [((160, 345), (470, 5), 0.85, NEAR, -12)],           # levelled forward in a guard, the point a little up
    "hammer": [((95, 422), (392, 118), 0.5, NEAR, 34)],            # the block head low in front of him
    "bow": [((410, 300), (810, -65), 0.6, FAR, -85)],              # grip on the limb, aimed along the tip-to-tip chord: upright in front
    "gun": [((65, 150), (505, 135), 0.3, NEAR, 50)],               # the revolver, lowered in his hand
    "daggers": [((300, 120), (30, 440), 0.24, NEAR, 15), ((300, 120), (30, 440), 0.24, FAR, 100)],   # pick_dagger.png, one per fist, held forward
    "claws": [((71, 325), (142, 2), 0.25, FAR, 70), ((71, 325), (142, 2), 0.25, NEAR, 58)],   # a gauntlet along each forearm, blades past the fists
}
SRC = {"daggers": "pick_dagger", "claws": "pick_orig/claws_worn"}   # the altar shows pairs; each hand holds a single one


def dagger(tex, which):
    """One of the two crossed daggers in pick_daggers.png: the pixels near its own pommel-to-tip line."""
    a = np.asarray(tex).copy()
    (x0, y0), (x1, y1) = ((45, 15), (355, 500)) if which == "a" else ((315, 15), (5, 500))
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    d = np.abs((y1 - y0) * xx - (x1 - x0) * yy + x1 * y0 - y1 * x0) / math.hypot(x1 - x0, y1 - y0)
    a[..., 3][d > 26] = 0
    return Image.fromarray(a, "RGBA")


def place(canvas, tex, grip, tip, length, hand, ang):
    vx, vy = tip[0] - grip[0], tip[1] - grip[1]
    s = length * FIG / math.hypot(vx, vy)
    rot = ang - math.degrees(math.atan2(vy, vx))   # turn the pick's grip->tip onto the wanted angle
    t = tex.resize((max(1, round(tex.width * s)), max(1, round(tex.height * s))), Image.LANCZOS)
    pad = int(math.hypot(*t.size)) + 4
    big = Image.new("RGBA", (pad * 2, pad * 2))
    big.alpha_composite(t, (pad - round(grip[0] * s), pad - round(grip[1] * s)))   # grip at the centre
    big = big.rotate(-rot, Image.BICUBIC)
    canvas.alpha_composite(big, (hand[0] - pad, hand[1] - pad))


def compose(w):
    base = Image.open(BASE).convert("RGBA").resize((704, 704), Image.LANCZOS)
    base.putalpha(base.getchannel("A").point(lambda v: max(0, min(255, (v - 30) * 255 // 215))))
    cv = Image.new("RGBA", (base.width + 400, base.height))   # room ahead for a levelled spear; same coordinates
    cv.paste(base, (0, 0))
    tex = Image.open(os.path.join(ROOT, "art", "ui", SRC.get(w, "pick_" + w) + ".png")).convert("RGBA")
    for spec in GEAR[w]:
        grip, tip, length, hand, ang = spec[:5]
        t = tex
        if len(spec) > 5 and spec[5] == "flip":
            t = tex.transpose(Image.FLIP_LEFT_RIGHT)   # same grip->tip angle afterwards: mirrored across that line
            grip, tip = (tex.width - grip[0], grip[1]), (tex.width - tip[0], tip[1])
        elif len(spec) > 5:
            t = dagger(tex, spec[5])
        place(cv, t, grip, tip, length, hand, ang)
    return cv


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new("RGB", (7 * 300, 300))
    for k, w in enumerate(GEAR):
        im = Image.new("RGBA", (1104, 704), (128, 128, 128, 255)); im.alpha_composite(compose(w))
        im.convert("RGB").save(os.path.join(OUT, w + ".png"))
        t = im.convert("RGB"); t.thumbnail((300, 300)); sheet.paste(t, (k * 300, 0))
    sheet.save(os.path.join(ROOT, "tools", "_review", "hero_gear.png"))
    print("ok")
