"""Builds the hero's death sequence from the supplied idle sprite (art/hero/sheet/idle_00.png, facing right): recoil -> stagger -> kneel -> fall -> lie.
Every frame is the same painted sprite, rotated/compressed about the feet (bicubic), on a shared 600x330 canvas with the feet at bottom-centre.
Outputs art/hero/sheet/dead_00..05.png. Run: python tools/gen_death.py"""
import os
from PIL import Image, ImageEnhance

ROOT = os.path.join(os.path.dirname(__file__), "..")
D = os.path.join(ROOT, "art", "hero", "sheet")
src = Image.open(os.path.join(D, "idle_00.png")).convert("RGBA")
CW, CH = 600, 330
PIV = (CW // 2, CH - 4)


def kneel(im, k=0.5, split=0.56):
    w, h = im.size; s = int(h * split)
    low = im.crop((0, s, w, h)); low = low.resize((w, max(int((h - s) * k), 1)), Image.LANCZOS)
    out = Image.new("RGBA", (w, s + low.height), (0, 0, 0, 0))
    out.alpha_composite(low, (0, s)); out.alpha_composite(im.crop((0, 0, w, s)), (0, 0))
    return out


def place(im, ang, dx=0, dark=1.0, flat=1.0):
    if flat != 1.0: im = im.resize((im.width, int(im.height * flat)), Image.LANCZOS)
    cv = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    cv.alpha_composite(im, (PIV[0] - im.width // 2 + dx, PIV[1] - im.height))
    cv = cv.rotate(ang, resample=Image.BICUBIC, center=(PIV[0] + dx * 0, PIV[1]))   # positive = counter-clockwise = falling backward (away from the facing side)
    if dark < 1.0:
        r, g, b, a = cv.split(); rgb = ImageEnhance.Brightness(Image.merge("RGB", (r, g, b))).enhance(dark); cv = Image.merge("RGBA", (*rgb.split(), a))
    return cv


FR = [
    dict(im=src, ang=7, dx=-4),                          # struck: head snaps back
    dict(im=src, ang=17, dx=-10),                        # stagger
    dict(im=kneel(src, 0.55), ang=24, dx=-14),           # knees give out
    dict(im=kneel(src, 0.7), ang=52, dx=-14),            # toppling
    dict(im=src, ang=82, dx=-8, dark=0.92),              # nearly down
    dict(im=src, ang=90, dx=0, dark=0.82, flat=0.95),    # lying, cape spread
]
for i, f in enumerate(FR):
    place(f["im"], f["ang"], f.get("dx", 0), f.get("dark", 1.0), f.get("flat", 1.0)).save(os.path.join(D, f"dead_{i:02d}.png"))
print("wrote", len(FR), "death frames")
