"""The hero from the front, arms away from the body, hands empty: what his 3D model is made from. Starts from a posed dummy
(tools/_gen/apose.png) dressed with flat shapes, so the pose is certain. -> tools/_gen/hero3d/<n>.png (cut out)"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import sdxl
ROOT = os.path.dirname(os.path.dirname(HERE)); G = os.path.join(ROOT, "tools", "_gen")
LOOK = ("full body front view of a dark knight standing straight with both arms held out low away from his sides, empty open hands in plate gauntlets, legs apart, "
        "battered black steel full plate armour with layered pauldrons, fully closed black iron great helm covering the whole face, narrow eye slit with a faint red glow, breathing holes, two thick curved bull horns, dark red tattered cape hanging behind him down to the ankles, "
        "dark red cloth waist sash and leather belt, symmetrical, whole figure from horns to boots, plain flat grey background")
NEG = "superhero, bat, pointed ears, cowl, exposed chin, exposed mouth, face, skin, chest emblem, logo, weapon, sword, shield, crossed arms, hands on hips, side view, cropped, text, extra arms, bright gold, robe covering the legs, glowing"


def start():
    im = Image.open(os.path.join(G, "apose.png")).convert("RGB").resize((896, 1152)); a = np.asarray(im).astype(int)
    body = ~((a[..., 1] > 180) & (a[..., 0] < 90) & (a[..., 2] < 90))
    ys, xs = np.nonzero(body); top, foot, cx = ys.min(), ys.max(), (xs.min() + xs.max()) // 2; H = foot - top
    bg = Image.new("RGB", im.size, (150, 150, 150)); d = ImageDraw.Draw(bg)
    y = lambda f: top + f * H
    d.polygon([(cx - 0.13 * H, y(0.17)), (cx + 0.13 * H, y(0.17)), (cx + 0.21 * H, y(0.93)), (cx + 0.12 * H, y(0.97)), (cx, y(0.92)), (cx - 0.12 * H, y(0.97)), (cx - 0.21 * H, y(0.93))], fill=(92, 18, 20))
    m = Image.fromarray((body * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(17)); dark = Image.fromarray(np.clip(np.asarray(im.convert("L").convert("RGB").filter(ImageFilter.GaussianBlur(2))) * 0.75, 0, 255).astype(np.uint8))
    fill = Image.new("RGB", im.size, (44, 45, 50)); bg.paste(fill, (0, 0), m); bg.paste(dark, (0, 0), Image.fromarray((body * 255).astype(np.uint8)))
    for s in (-1, 1):
        d.ellipse((cx + s * 0.125 * H - 0.07 * H, y(0.155), cx + s * 0.125 * H + 0.07 * H, y(0.285)), fill=(62, 64, 70), outline=(30, 30, 33), width=5)
        d.polygon([(cx + s * 0.035 * H, y(0.03)), (cx + s * 0.075 * H, y(-0.05)), (cx + s * 0.06 * H, y(0.06))], fill=(50, 51, 56))
    d.rectangle((cx - 0.085 * H, y(0.44), cx + 0.085 * H, y(0.475)), fill=(66, 44, 30)); d.polygon([(cx - 0.04 * H, y(0.47)), (cx + 0.04 * H, y(0.47)), (cx + 0.05 * H, y(0.66)), (cx - 0.05 * H, y(0.68))], fill=(92, 18, 20))
    d.rectangle((cx - 0.035 * H, y(0.065), cx + 0.035 * H, y(0.078)), fill=(8, 8, 9))
    return bg.filter(ImageFilter.GaussianBlur(3))


if __name__ == "__main__":
    os.makedirs(os.path.join(G, "hero3d"), exist_ok=True); s = start(); s.save(os.path.join(G, "hero3d", "_start.png"))
    base = os.path.join(G, "hero3d", "0.png")
    if os.path.exists(base):      # the chosen one, gone over again
        f = Image.open(base); f = f.resize((round(f.width * 1080 / f.height), 1080), Image.LANCZOS); s = Image.new("RGB", (896, 1152), (150, 150, 150)); s.paste(f, ((896 - f.width) // 2, 36), f)
    for n in range(int(sys.argv[1]), int(sys.argv[2])):
        o = os.path.join(G, "hero3d", f"{n}.png")
        sdxl.i2i(s, o, LOOK, seed=4100 + n * 37, denoise=(0.62, 0.7, 0.76)[n % 3] if n < 10 else (0.42, 0.5, 0.56)[n % 3], cut=True, neg=NEG); sdxl.trim(o); print(n, flush=True)
