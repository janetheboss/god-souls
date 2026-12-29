"""The game's icon -> icon.png and icon.ico: the horned skull of the frames before a ring of old bronze and embers. python tools/icon.py"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
S = 1024; c = S / 2
y, x = np.mgrid[0:S, 0:S]; r = np.hypot(x - c, y - c) / c
def draw(small):
    base = np.zeros((S, S, 4), float); k = np.clip(1 - r / .93, 0, 1)
    base[..., 0] = 26 + 190 * k ** 1.5; base[..., 1] = 9 + 52 * k ** 2.1; base[..., 2] = 9 + 14 * k ** 2.6      # embers behind it
    base[..., 3] = np.clip((.965 - r) * 90, 0, 1) * 255
    im = Image.fromarray(base.clip(0, 255).astype("uint8"), "RGBA")
    ring = np.zeros((S, S, 4), float); wide = .085 if not small else .11; d = np.abs(r - (.965 - wide / 2)) / (wide / 2)
    lit = .55 + .45 * (-(x - c) - (y - c)) / (c * 1.45); bev = np.clip(1.15 - d ** 2, 0, 1)
    for i, v in enumerate((214, 166, 92)): ring[..., i] = v * (.25 + .85 * lit * bev)
    ring[..., 3] = np.clip((1 - d) * 24, 0, 1) * 255
    im.alpha_composite(Image.fromarray(ring.clip(0, 255).astype("uint8"), "RGBA"))
    sk = Image.open("art/ui/frame/skull.png").convert("RGBA"); sk = sk.crop(sk.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    if small: w, h = sk.size; sk = sk.crop((int(w * .13), 0, int(w * .87), h))
    w = int(S * (.99 if not small else .93)); sk = sk.resize((w, round(sk.height * w / sk.width)), Image.LANCZOS)
    sk = ImageEnhance.Brightness(ImageEnhance.Contrast(sk).enhance(1.12)).enhance(1.5 if not small else 1.75).filter(ImageFilter.UnsharpMask(6, 90, 2))
    at = ((S - sk.width) // 2, round((S - sk.height) * .5)); dark = Image.new("RGBA", (S, S)); dark.paste((8, 2, 3, 235), at, sk.getchannel("A"))
    im.alpha_composite(dark.filter(ImageFilter.GaussianBlur(20))); im.alpha_composite(dark.filter(ImageFilter.GaussianBlur(7))); im.alpha_composite(sk, at)
    return im
big, little = draw(False), draw(True)
big.resize((256, 256), Image.LANCZOS).save("icon.png")
pics = [(little if n < 48 else big).resize((n, n), Image.LANCZOS) for n in (256, 128, 64, 48, 32, 24, 16)]
pics[0].save("icon.ico", format="ICO", sizes=[p.size for p in pics], append_images=pics[1:])
W = Image.new("RGB", (900, 300), (32, 32, 36)); X = 20
for p in pics: W.paste(p, (X, 20), p); X += p.width + 24
W.save("tools/_gen/_icon.png")
