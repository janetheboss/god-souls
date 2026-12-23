"""The altar weapons repainted in worn dark steel to match the realistic hero. Same shape and same place in the picture, so
every grip and tip point measured on them (gen_hero_gear.py GEAR, the game's icons) still fits.
Run: python tools/comfy/gen_picks_real.py [weapon ...]   -> tools/_gen/picks/<w>__<n>.png
     python tools/comfy/gen_picks_real.py install w=n ...  -> art/ui/pick_<w>.png (the picture before stays in git)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image, ImageDraw
import sdxl

ROOT = os.path.dirname(os.path.dirname(HERE))
UI, OUT = os.path.join(ROOT, "art", "ui"), os.path.join(ROOT, "tools", "_gen", "picks")
LOOK = ", ancient grim weapon, worn darkened steel with scratches and dried blood, tarnished bronze trim, black leather grip, photorealistic dark fantasy, plain flat grey background"
WHAT = {"sword": "a knight's longsword with a notched steel blade", "spear": "a war spear with a broad leaf shaped steel head and a dark wood shaft",
        "hammer": "a heavy two handed war maul with a massive rectangular black iron block head and spiked striking faces, long dark wood haft", "bow": "a black recurve war bow with bone and tarnished bronze fittings",
        "gun": "an old engraved gothic revolver of gunmetal and dark walnut", "daggers": "two crossed curved assassin daggers", "dagger": "a curved assassin dagger",
        "claws": "a black steel gauntlet with exactly three long straight parallel steel blades rising from the knuckles"}


def square(im):
    s = max(im.size) * 1.12
    can = Image.new("RGBA", (round(s), round(s)), (128, 128, 128, 255))
    can.alpha_composite(im, (round((s - im.width) / 2), round((s - im.height) / 2)))
    return can


def maul():
    """A block-headed war maul sketched on the old hammer's grip->tip line (that one was shaped like a double axe)."""
    w, h, k = 512, 505, 3
    im = Image.new("RGBA", (w * k, h * k))
    d = ImageDraw.Draw(im)
    a, b = np.array([48.0, 470.0]), np.array([392.0, 118.0])
    u = (b - a) / np.hypot(*(b - a)); v = np.array([-u[1], u[0]])
    quad = lambda c, half_u, half_v, col: d.polygon([tuple((c + su * half_u * u + sv * half_v * v) * k) for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=col)
    quad((a + b) / 2, np.hypot(*(b - a)) / 2, 10, (52, 38, 30, 255))              # dark wood haft
    quad(a + u * 70, 62, 13, (30, 26, 24, 255)); quad(a + u * 4, 9, 17, (96, 78, 52, 255))   # leather grip, pommel
    quad(b, 47, 112, (78, 78, 82, 255)); quad(b + u * 22, 14, 108, (112, 112, 116, 255))     # iron block head across the haft
    for e in (-1, 1):
        quad(b + v * 104 * e, 56, 15, (100, 98, 98, 255))                                      # striking faces
    quad(b, 52, 20, (92, 72, 46, 255)); quad(b + u * 54, 12, 9, (70, 68, 68, 255))             # bronze band, top spike
    return im.resize((w, h), Image.LANCZOS)


def claws():
    """The gauntlet with three long parallel blades sketched on its knuckles (the first repaint came out with two)."""
    im = Image.open(os.path.join(UI, "pick_claws.png")).convert("RGBA")
    k = 3
    top = Image.new("RGBA", (im.width * k, im.height * k))
    d = ImageDraw.Draw(top)
    for x, tip in ((62, 30), (88, 8), (114, 34)):                  # knuckles left to right, all leaning the same way
        a, b = np.array([x, 292.0]), np.array([x + 58.0, tip])
        u = (b - a) / np.hypot(*(b - a)); v = np.array([-u[1], u[0]])
        for side, col in ((-1, (96, 98, 104, 255)), (1, (176, 178, 184, 255))):
            d.polygon([tuple(q * k) for q in (a, a + v * 9 * side, a + (b - a) * 0.8 + v * 8 * side, b)], fill=col)
    out = Image.new("RGBA", im.size)
    hand = im.copy()
    hand.paste((0, 0, 0, 0), (0, 0, im.width, 232))                 # the old blades go
    hand.paste((0, 0, 0, 0), (0, 0, 60, 300))                       # and the stray thumb talons
    out.alpha_composite(top.resize(im.size, Image.LANCZOS)); out.alpha_composite(hand)
    return out


def main(only):
    os.makedirs(OUT, exist_ok=True)
    for w, what in WHAT.items():
        for n, den in enumerate((0.5, 0.62)):
            o = os.path.join(OUT, f"{w}__{n}.png")
            if (only and w not in only) or os.path.exists(o):
                continue
            src = maul() if w == "hammer" else claws() if w == "claws" else Image.open(os.path.join(UI, f"pick_{w}.png")).convert("RGBA")
            den = den + 0.13 if w == "hammer" else den   # a flat sketch needs more painting over
            sdxl.i2i(square(src).resize((1024, 1024), Image.LANCZOS), o, what + LOOK, seed=11 + n, denoise=den, cut=True, neg="bright red, bright gold, toy, cartoon, hand, person, glow")
            print(w, n, flush=True)
    print("done", flush=True)


def install(picks):
    for p in picks:
        w, n = p.split("=")
        dst = os.path.join(UI, f"pick_{w}.png")
        size = Image.open(dst).size
        s = round(max(size) * 1.12)
        im = Image.open(os.path.join(OUT, f"{w}__{n}.png")).convert("RGBA").resize((s, s), Image.LANCZOS)
        im.putalpha(im.getchannel("A").point(lambda v: max(0, min(255, (v - 30) * 255 // 215))))
        x, y = round((s - size[0]) / 2), round((s - size[1]) / 2)
        im.crop((x, y, x + size[0], y + size[1])).save(dst)
        print("installed", p)


if __name__ == "__main__":
    install(sys.argv[2:]) if sys.argv[1:2] == ["install"] else main(sys.argv[1:])
