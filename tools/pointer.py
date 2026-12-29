"""The mouse pointer -> art/ui/pointer.png and pointer_foe.png (over a foe: its enamel and edges glow like embers). An arrowhead of black iron, thorned old bronze
and crimson enamel, painted like the frames of the pages (local ComfyUI, tools/comfy/sdxl.py) over a shape drawn here; its tip lies at 5/128 of the square from
the corner. A black edge and a pale one round it: it stands out on fire, on snow and in the dark.
Paint:   python tools/pointer.py paint [first] [takes]  -> tools/_gen/pointer/<take>.png
Install: python tools/pointer.py <take> [picture.png]"""
import os, sys
import numpy as np
from scipy.ndimage import binary_closing, binary_fill_holes, binary_opening
from PIL import Image, ImageDraw, ImageFilter, ImageOps
OUT, SIZE, OVER, W = "tools/_gen/pointer", 256, 3, 1024
WORDS = ("(one ornate gothic arrowhead ornament pointing straight up:1.4), broad smooth blade of blackened iron with bright bevelled edges, thick rim of old gold with curved thorns swept back, "
         "one long pointed inlay of glowing deep crimson enamel in its middle, small horned skull of old gold at its foot, symmetrical, single object, centered, plain light grey background, "
         "front view, dark fantasy game interface art, hand painted, dramatic warm key light, cold rim light, highly detailed sculpted relief, clear strong silhouette")
NEG = "text, letters, watermark, logo, blurry, cartoon, toy, plastic, modern, person, face, hand, full sword, arrow shaft, thin, flimsy, cropped"


def shape():
    im = Image.new("RGB", (W, W), (172, 172, 172)); d = ImageDraw.Draw(im); c = W / 2
    def both(pts, v): d.polygon(pts, fill=v); d.polygon([(2 * c - x, y) for x, y in pts], fill=v)
    gold, light, iron, dark = (150, 108, 48), (226, 178, 92), (58, 56, 62), (24, 22, 26)
    both([(c - 150, 470), (c - 300, 640), (c - 340, 800), (c - 250, 720), (c - 60, 700)], gold)                # the barbs, swept back
    both([(c - 225, 560), (c - 330, 560), (c - 392, 640), (c - 300, 640)], light); both([(c - 160, 400), (c - 236, 400), (c - 290, 470), (c - 200, 480)], light)      # thorns
    both([(c, 24), (c - 250, 680), (c - 120, 760), (c, 700)], gold); both([(c, 92), (c - 206, 660), (c - 110, 712), (c, 650)], iron)
    both([(c, 92), (c - 206, 660), (c - 168, 640), (c, 190)], (176, 180, 192))                               # the ground edge
    both([(c, 240), (c - 84, 560), (c, 650)], gold); both([(c, 300), (c - 56, 556), (c, 616)], (176, 18, 20)); both([(c, 330), (c - 20, 540), (c, 580)], (240, 70, 40))
    both([(c, 660), (c - 78, 700), (c - 70, 800), (c - 34, 880), (c, 990)], gold); both([(c - 66, 716), (c - 150, 690), (c - 178, 610), (c - 110, 660), (c - 50, 680)], light)      # a horned skull
    d.ellipse((c - 48, 742, c - 12, 784), fill=dark); d.ellipse((c + 12, 742, c + 48, 784), fill=dark)
    return im.filter(ImageFilter.GaussianBlur(3))


def paint(first, takes):
    sys.path.insert(0, "tools/comfy"); import sdxl
    os.makedirs(OUT, exist_ok=True); shape().save(OUT + "/shape.png")
    for t in range(first, first + takes):
        raw = f"{OUT}/{t}_raw.png"; sdxl.i2i(shape(), raw, WORDS, seed=7100 + 53 * t, denoise=(.55, .63, .70)[t % 3], neg=NEG, style="")
        sdxl.cut_file(raw, f"{OUT}/{t}.png"); print(t, flush=True)


def draw(take, foe):
    im = Image.open(f"{OUT}/{take}.png").convert("RGBA"); a = np.asarray(im).astype(float); a[..., 3] = np.clip((a[..., 3] - 60) * 255 / 150, 0, 255)
    im = Image.fromarray(a.astype("uint8")); im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 90 else 0).getbbox())
    rgb = np.asarray(im).astype(float) / 255; col, al = rgb[..., :3], rgb[..., 3:]; grey = col.mean(2, keepdims=True); most, least = col.max(2, keepdims=True), col.min(2, keepdims=True)
    red = binary_fill_holes(binary_closing((col[..., 0] - col[..., 1]) > .56 * col[..., 0] + .02, iterations=9)); red = binary_opening(red, iterations=5).astype(float)[..., None]      # the stone, whole
    iron = np.clip(1.5 - (most - least) * 9, 0, 1) * (1 - red); gold = 1 - np.maximum(red, iron)
    bronze = np.clip((grey - .40) * 1.35 + .47, 0, 1) * np.array([1.30, 1.0, .58])                           # worn, as the frames of the pages are: dark in the hollows, pale on the edges
    col = col * (1 - gold) + bronze * gold
    if foe: hot = np.clip(grey * 2.0, 0, 1); col = col * (1 - iron) + np.concatenate([.30 + .70 * hot, .01 + .42 * hot ** 3, .01 + .16 * hot ** 3], 2) * iron; stone = np.clip(grey * 2.2, 0, 1); col = col * (1 - red) + np.concatenate([.80 + .20 * stone, .30 + .68 * stone, .04 + .60 * stone ** 2], 2) * red
    else: col = col * (1 - iron * .22 + red * .25)
    col = np.clip(col * 1.08, 0, 1) ** .84                                                                     # small on the screen, it needs more light than a picture
    im = Image.fromarray((np.concatenate([col, al], 2) * 255).clip(0, 255).astype("uint8"), "RGBA")
    side = int(np.hypot(*im.size)) + 40; sq = Image.new("RGBA", (side, side)); sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2)); sq = sq.rotate(45, Image.BICUBIC); box = sq.getchannel("A").point(lambda v: 255 if v > 90 else 0).getbbox()
    N = SIZE * OVER; edge = 5 / 128 * N; k = (N - 2 * edge) / max(box[2] - box[0], box[3] - box[1]); cutout = sq.crop(box).resize((round((box[2] - box[0]) * k), round((box[3] - box[1]) * k)), Image.LANCZOS)
    im = Image.new("RGBA", (N, N)); im.paste(cutout, (round(edge), round(edge)), cutout); a = im.getchannel("A")
    grow = lambda px, soft: a.filter(ImageFilter.GaussianBlur(px * OVER)).point(lambda v: min(255, max(0, (v - 18) * 9))).filter(ImageFilter.GaussianBlur(soft * OVER))
    out = Image.new("RGBA", (N, N)); out.paste((214, 176, 112, 255) if not foe else (255, 120, 60, 255), (0, 0), grow(4.6, .9).point(lambda v: int(v * (.62 if not foe else .85)))); out.paste((6, 3, 4, 255), (0, 0), grow(2.8, .5)); out.alpha_composite(im)
    return out.resize((SIZE, SIZE), Image.LANCZOS)


def sheet(both, path):
    P = Image.new("RGB", (1300, 560), (52, 44, 40))
    for i, im in enumerate(both): b = im.resize((500, 500), Image.LANCZOS); P.paste(b, (20 + 520 * i, 30), b)
    for i, (c, px) in enumerate([((20, 16, 16), 80), ((225, 225, 232), 80), ((235, 120, 30), 80), ((110, 30, 24), 53)]):
        P.paste(c, (1060, 20 + 130 * i, 1290, 140 + 130 * i))
        for k, im in enumerate(both): b = im.resize((px, px), Image.LANCZOS); P.paste(b, (1080 + 100 * k, 40 + 130 * i), b)
    P.save(path)


if __name__ == "__main__":
    if sys.argv[1] == "paint": paint(int((sys.argv + ["0"])[2]), int((sys.argv + ["0", "3"])[3] if len(sys.argv) > 3 else 3))
    else:
        both = [draw(sys.argv[1], False), draw(sys.argv[1], True)]
        if len(sys.argv) > 2: sheet(both, sys.argv[2])
        else: both[0].save("art/ui/pointer.png"); both[1].save("art/ui/pointer_foe.png")
