"""Slices the supplied concept boards into transparent per-weapon sprite sheets and prop sprites.
Run: python tools/extract_art.py   (needs pillow, numpy, scipy). Sources: art/source/*.webp (user-supplied boards)."""
import numpy as np, json, os
from PIL import Image
from scipy import ndimage as ndi

SRC = os.path.join(os.path.dirname(__file__), "..", "art", "source")
OUT = os.path.join(os.path.dirname(__file__), "..", "art")

def load(n):
    im = Image.open(os.path.join(SRC, n))
    return im if im.mode == "RGBA" else im.convert("RGB")   # RGBA sources keep their real alpha

def cut_bg(img, white=False):
    if img.mode == "RGBA":
        return img
    """Make background transparent: flood from the border through near-black (or near-white) pixels."""
    a = np.asarray(img).astype(np.int16)
    if white:
        bgish = a.min(axis=2) > 232
        lum = 255 - a.min(axis=2)
    else:
        bgish = a.max(axis=2) < 34
        lum = a.max(axis=2)
    lab, n = ndi.label(bgish)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bgmask = np.isin(lab, list(border))
    alpha = np.where(bgmask, np.clip((lum - (12 if not white else 15)) / 40.0, 0, 1), 1.0)
    alpha = ndi.gaussian_filter(alpha, 0.6)
    out = np.dstack([a.clip(0, 255).astype(np.uint8), (alpha * 255).astype(np.uint8)])
    return Image.fromarray(out, "RGBA")

# weapon: (source, frames_x0, cell_w, rows_y0, row_pitch, cell_h, white_bg)
WEAPONS = {
    "claws": ("1.webp", 305, 246, 88, 95, 95, False),
    "spear": ("2.webp", 215, 264, 68, 119, 116, False),
    "hammer": ("3.webp", 265, 254, 68, 119, 116, False),
    "gun": ("4.webp", 280, 251, 65, 119, 116, False),
    "sword": ("5.webp", 185, 188, 25, 90, 88, True),
    "bow": ("6.webp", 265, 254, 68, 117, 114, False),
    "daggers": ("7.webp", 270, 253, 68, 119, 116, False),
    "whip": ("8.webp", 270, 253, 82, 92, 90, False),
}
meta = {}
for wid, (src, x0, cw, y0, pitch, ch, white) in WEAPONS.items():
    im = load(src)
    sheet = Image.new("RGBA", (cw * 5, ch * 8), (0, 0, 0, 0))
    for r in range(8):
        for c in range(5):
            box = (x0 + c * cw + 3, y0 + r * pitch + 4, x0 + (c + 1) * cw - 3, y0 + r * pitch + ch - 8)
            cell = im.crop(box)
            spr = cut_bg(cell, white)
            arr = np.asarray(spr).copy()
            h, w = arr.shape[:2]
            fy = np.clip(np.minimum(np.arange(h), h - 1 - np.arange(h)) / 10.0, 0, 1)[:, None]
            fx = np.clip(np.minimum(np.arange(w), w - 1 - np.arange(w)) / 14.0, 0, 1)[None, :]
            arr[..., 3] = (arr[..., 3] * fy * fx).astype(np.uint8)   # feather cell edges so no rectangle shows
            sheet.paste(Image.fromarray(arr, "RGBA"), (c * cw, r * ch))
    sheet.save(os.path.join(OUT, "weapons", wid + ".png"))
    meta[wid] = {"cw": cw, "ch": ch}
# base-design icons: the small weapon picture left of every form row (8 forms stacked per weapon)
ICON_X = {"claws": (12, 140), "spear": (8, 82), "hammer": (14, 122), "gun": (14, 150), "sword": (14, 62), "bow": (12, 118), "daggers": (12, 126), "whip": (10, 138)}
os.makedirs(os.path.join(OUT, "icons"), exist_ok=True)
for wid, (src, x0, cw, y0, pitch, ch, white) in WEAPONS.items():
    im = load(src); ix0, ix1 = ICON_X[wid]; iw = ix1 - ix0
    sheet = Image.new("RGBA", (iw, ch * 8), (0, 0, 0, 0))
    for r in range(8):
        cell = im.crop((ix0, y0 + r * pitch + 4, ix1, y0 + r * pitch + ch - 6))
        sheet.paste(cut_bg(cell, white), (0, r * ch))
    sheet.save(os.path.join(OUT, "icons", wid + ".png"))
json.dump(meta, open(os.path.join(OUT, "weapons", "meta.json"), "w"))

# props from the Floor board (9.webp): name -> crop box (x0, y0, x1, y1)
PROPS = {
    "column": (380, 565, 440, 705), "column_ornate": (510, 565, 580, 700), "obelisk": (592, 565, 635, 695),
    "statue": (650, 580, 715, 695), "gate": (775, 575, 865, 705), "banner": (865, 540, 920, 705),
    "brazier": (535, 730, 595, 840), "brazier2": (605, 730, 665, 840), "urn": (440, 730, 480, 835),
    "chest": (375, 700, 440, 765), "candelabra": (665, 740, 715, 835), "arch": (810, 745, 915, 845),
    "crystal": (1015, 735, 1105, 810), "tree": (1205, 565, 1290, 690), "portal": (1315, 555, 1400, 660),
    "rune": (1415, 685, 1525, 745), "flame_blue": (1325, 735, 1375, 815),
}
env = load("9.webp")
for name, box in PROPS.items():
    spr = cut_bg(env.crop(box))
    bbox = spr.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    # drop small stray fragments (neighbouring props, label text)
    al = np.asarray(spr.getchannel("A")) > 40
    lab, n = ndi.label(ndi.binary_dilation(al, iterations=3))
    if n > 1:
        sizes = ndi.sum(al, lab, range(1, n + 1))
        keep = [i + 1 for i, v in enumerate(sizes) if v >= 0.15 * max(sizes)]
        m = np.isin(lab, keep)
        arr = np.asarray(spr).copy(); arr[~m, 3] = 0; spr = Image.fromarray(arr, "RGBA")
        bbox = spr.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    if bbox: spr = spr.crop(bbox)
    spr.save(os.path.join(OUT, "props", name + ".png"))
# hero animation frames from the supplied gif (already transparent): trimmed per frame, anchored bottom-centre in game
from PIL import ImageSequence
g = Image.open(os.path.join(SRC, "10.gif"))
os.makedirs(os.path.join(OUT, "hero"), exist_ok=True)
for i, f in enumerate(ImageSequence.Iterator(g)):
    fr = f.convert("RGBA")
    bb = fr.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    fr.crop(bb).save(os.path.join(OUT, "hero", "f%02d.png" % i))
print("done")
