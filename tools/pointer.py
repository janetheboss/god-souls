"""The mouse pointer -> art/ui/pointer.png (gold) and pointer_foe.png (over a foe: red). A horned spearhead, its tip at (5, 5) of 128.
Three rings of contrast, so it stands out on fire, on snow and in the dark: pale edge, black outline, bright metal."""
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
K = 8; N = 128 * K
def bez(*p):
    t = np.linspace(0, 1, 40)[:, None]; a, b, c = (np.array(q, float) for q in p); return [tuple(q) for q in (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c]
def mask(pts):
    im = Image.new("L", (N, N)); ImageDraw.Draw(im).polygon([(x * K, y * K) for x, y in pts], fill=255); return im
def grow(m, px): return m.filter(ImageFilter.GaussianBlur(px * K / 2)).point(lambda v: 255 if v > 10 else 0).filter(ImageFilter.GaussianBlur(K * .5))
def flip(pts): return [(y, x) for x, y in pts]          # it is the same on both sides of its ridge, which runs down the diagonal
TIP = (8, 8); NECK = (52, 52)
half = [TIP] + bez((8, 8), (21, 48), (18, 92)) + bez((18, 92), (30, 74), NECK)          # the edge, a barb like a horn, back to the neck
stem = [(46, 58), (58, 46), (94, 82), (100, 100), (82, 94)]
def draw(light, dark, gem, out):
    left, right, st = mask(half), mask(flip(half)), mask(stem); whole = ImageChops.lighter(ImageChops.lighter(left, right), st)
    im = Image.new("RGBA", (N, N))
    im.paste((255, 246, 224, 235), (0, 0), grow(whole, 7.0)); im.paste((8, 4, 6, 255), (0, 0), grow(whole, 5.2))
    y, x = np.mgrid[0:N, 0:N] / K; along = np.clip((x + y) / 190, 0, 1)[..., None]
    def metal(c, m, k): im.paste(Image.fromarray(np.clip(np.array(c) * (k[0] + (k[1] - k[0]) * along), 0, 255).astype("uint8")), (0, 0), m)
    metal(dark, st, (1.0, 1.0)); metal(light, left, (1.18, .82)); metal(dark, right, (1.2, .8))
    d = ImageDraw.Draw(im); d.line([tuple(K * v for v in TIP), tuple(K * v for v in NECK)], fill=(255, 252, 238, 255), width=2 * K)
    d.ellipse([K * (NECK[0] - 9), K * (NECK[1] - 9), K * (NECK[0] + 9), K * (NECK[1] + 9)], fill=(20, 8, 6, 255)); d.ellipse([K * (NECK[0] - 7), K * (NECK[1] - 7), K * (NECK[0] + 7), K * (NECK[1] + 7)], fill=gem)
    d.ellipse([K * (NECK[0] - 5), K * (NECK[1] - 5), K * (NECK[0] - 1), K * (NECK[1] - 1)], fill=(255, 240, 230, 255))
    im.resize((128, 128), Image.LANCZOS).save(out)
draw((255, 226, 140), (214, 150, 52), (226, 26, 18, 255), "art/ui/pointer.png")
draw((255, 120, 92), (206, 26, 22), (255, 214, 90, 255), "art/ui/pointer_foe.png")
