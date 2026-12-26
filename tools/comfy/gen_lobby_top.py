"""the painted medallion -> art/world/dais.png (round, its middle in the middle) and dais_glow.png (its gold alone: what lights up as he comes near).
Run: python tools/comfy/gen_lobby_top.py [take]"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
k = sys.argv[1] if len(sys.argv) > 1 else "1"
a = np.asarray(Image.open(os.path.join(ROOT, "tools", "_gen", "lobby", f"dais_{k}.png")).convert("RGB")).astype(float) / 255
r, g, b = a[..., 0], a[..., 1], a[..., 2]
gold = np.clip((r - b - 0.10) * 6, 0, 1) * np.clip((r - 0.28) * 5, 0, 1)
ys, xs = np.nonzero(gold > 0.6)
cx, cy, R = {"1": (520, 508, 474)}.get(k) or (*(float(v) for v in (xs.mean(), ys.mean())), 460)      # its lower half lies in the dark: measured by eye
print("middle", round(cx), round(cy), "radius", round(R))
S = 768; box = (cx - R, cy - R, cx + R, cy + R)
cut = lambda im: im.transform((S, S), Image.EXTENT, box, Image.BICUBIC)
top = cut(Image.fromarray((np.clip(a * 1.12, 0, 1) * 255).astype("uint8")))
yy, xx = np.mgrid[0:S, 0:S]; q = np.hypot(xx - S / 2 + .5, yy - S / 2 + .5) / (S / 2)
al = Image.fromarray((np.clip((0.995 - q) * 120, 0, 1) * 255).astype("uint8")); top.putalpha(al); top.save(os.path.join(ROOT, "art", "world", "dais.png"))
gl = cut(Image.fromarray((gold * 255).astype("uint8"))).filter(ImageFilter.GaussianBlur(1.2)); gl = Image.fromarray((np.asarray(gl) * (q < 0.985)).astype("uint8")); gl.save(os.path.join(ROOT, "art", "world", "dais_glow.png"))
top.convert("RGB").save(os.path.join(ROOT, "tools", "_gen", "lobby", "see_top.jpg")); gl.save(os.path.join(ROOT, "tools", "_gen", "lobby", "see_glow.jpg"))
