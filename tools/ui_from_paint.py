"""Cuts the interface out of its paintings (tools/comfy/gen_ui.py): frames, plaques, slots, the orbs' sculptures and ring, crests, scenes.
Run: python tools/ui_from_paint.py   -> art/ui/frame/*.png, art/ui/scene_*.jpg, art/ui/face_*.jpg     (statues and crests are cut free by ComfyUI)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, "comfy")]
import numpy as np
from PIL import Image, ImageFilter
import sdxl

ROOT = os.path.dirname(HERE); SRC = os.path.join(HERE, "_gen", "ui"); OUT = os.path.join(ROOT, "art", "ui", "frame")
TAKE = dict(a.split(":") for a in sys.argv[1:] if ":" in a)
only = [a for a in sys.argv[1:] if ":" not in a]
raw = lambda n: Image.open(os.path.join(SRC, f"{n}__{TAKE.get(n, '0')}.png")).convert("RGB")
want = lambda n: not only or n in only


def four(q, size):
    """a quarter mirrored into a whole: perfectly even"""
    q = np.asarray(q); h = np.concatenate([q, q[:, ::-1]], 1); return Image.fromarray(np.concatenate([h, h[::-1]], 0)).resize(size, Image.LANCZOS)


def hole(im, rim, soft=2.0, r=0):
    """the middle let out; rim: how thick the frame is"""
    a = np.asarray(im.convert("RGB")).astype(float); h, w = a.shape[:2]; y, x = np.mgrid[:h, :w]; dx, dy = np.minimum(x, w - 1 - x) - rim, np.minimum(y, h - 1 - y) - rim
    d = np.where((dx > 0) & (dy > 0), np.minimum(dx, dy), np.minimum(np.minimum(dx, 0), np.minimum(dy, 0)))
    if r: d = np.where((dx > 0) & (dy > 0) & (dx < r) & (dy < r), r - np.hypot(r - dx, r - dy), d)
    return Image.fromarray(np.dstack([a, np.clip(1 - d / soft, 0, 1) * 255]).astype("uint8"))


def free(n, box=None, name=None, w=None):
    p = os.path.join(SRC, "_c.png"); q = os.path.join(SRC, "_k.png"); im = raw(n); (im.crop(box) if box else im).save(p); sdxl.cut_file(p, q)
    im = Image.open(q).convert("RGBA"); im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox())
    if w: im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(os.path.join(OUT, (name or n) + ".png")); print(name or n, im.size, flush=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if want("panel"):      # the filigree frame: its quarter, scrolls and all, up to the leaf in the middle of each side
        q = raw("frame_thin").crop((102, 75, 514, 487)); hole(four(q, (440, 440)), 66).save(os.path.join(OUT, "panel.png"))
    if want("slot"):
        q = raw("slot").crop((130, 112, 515, 497)); im = four(q, (128, 128)); a = np.asarray(im).astype(float); h, w = 128, 128; y, x = np.mgrid[:h, :w]
        d = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) - 23; deep = np.clip(d / 3, 0, 1)[..., None]
        dark = np.array([15, 12, 13]) * (0.55 + 0.9 * np.clip(1 - np.hypot(x - 64, y - 74) / 60, 0, 1)[..., None]); a = a * (1 - deep) + dark * deep; Image.fromarray(a.clip(0, 255).astype("uint8")).save(os.path.join(OUT, "slot.png"))
        hole(im, 23, 2, 6).save(os.path.join(OUT, "rim.png"))
    if want("button"):     # its left end up to where the rails run straight
        from scipy import ndimage as ndi
        up = np.asarray(raw("button").crop((138, 178, 612, 319))).astype(float); a = np.concatenate([up, up[::-1]], 0); h, w = a.shape[:2]; l = a.max(-1); red = (a[..., 0] - a[..., 1:].max(-1)) > 26       # its upper half, and that again below
        y, x = np.mgrid[:h, :w]; top = np.interp(x[0], [0, 60, 200, 330, w], [138, 112, 76, 40, 24]); m = ndi.binary_fill_holes(ndi.binary_closing((l > 62) | red, iterations=3)) | (y > top) & (y < h - top)
        lab, n = ndi.label(m); s = ndi.sum(m, lab, range(1, n + 1)); al = ndi.gaussian_filter((lab == int(np.argmax(s)) + 1).astype(float), 1.2)
        Image.fromarray(np.dstack([a, al * 255]).clip(0, 255).astype("uint8")).resize((round(w * 120 / h), 120), Image.LANCZOS).save(os.path.join(OUT, "plaque.png"))
    if want("ring"):       # the ring of thorns, with its skull
        im = raw("frame"); a = np.asarray(im).astype(float); y, x = np.mgrid[:1024, :1024]; cx, cy = 512.0, 490.0; r = np.hypot(x - cx, y - cy); gold = np.clip((a.max(-1) - 46) / 30, 0, 1)
        al = np.where((r > 282) & (r < 336), gold, 0); al = np.maximum(al, np.where((abs(x - cx) < 62) & (y > 730) & (y < 862), gold, 0)); al = np.maximum(al, np.clip(1 - abs(r - 306) / 8, 0, 1) * 0.9)
        Image.fromarray(np.dstack([a * 1.1, al * 255]).clip(0, 255).astype("uint8")).crop((int(cx - 380), int(cy - 380), int(cx + 380), int(cy + 380))).resize((380, 380), Image.LANCZOS).save(os.path.join(OUT, "ring.png"))
    for n, w in (("orb_l", 560), ("orb_r", 560)):
        if want(n): free(n, None, "holder_" + n[-1], w)
    if want("skull"):      # its right half, without the rail it hung on, and that mirrored about the chin
        free("bossbar", (200, 20, 860 + 480, 620), "skull", 420); p = os.path.join(OUT, "skull.png"); a = np.asarray(Image.open(p)).copy(); h, w = a.shape[:2]; on = a[..., 3] > 120; low = np.where(on.any(1))[0][-1]
        half = a[:, int(np.median(np.where(on[low - 6:low + 1])[1])):].copy(); y, x = np.mgrid[:h, :half.shape[1]]; half[..., 3] = np.where((y > h * .42) & (x > w * .26), 0, half[..., 3]); o = Image.fromarray(np.concatenate([half[:, ::-1], half], 1)); o.crop(o.getbbox()).save(p)
    for n in ("victory", "defeat", "b_gate", "b_table", "b_shrine", "b_pause"):
        if want(n) and os.path.exists(os.path.join(SRC, f"{n}__{TAKE.get(n, '0')}.png")): raw(n).save(os.path.join(ROOT, "art", "ui", f"scene_{n.replace('b_', '')}.jpg"), quality=90)
    for n in ("ferryman", "keeper"):
        if want(n) and os.path.exists(os.path.join(SRC, f"{n}__{TAKE.get(n, '0')}.png")): raw(n).resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "art", "ui", f"face_{n}.jpg"), quality=90)
    if want("leather") and os.path.exists(os.path.join(SRC, "leather__0.png")):
        from gen_grounds import seamless
        a = np.asarray(seamless(raw("leather")).resize((512, 512), Image.LANCZOS)).astype(float); a = a.mean(-1, keepdims=True) * 0.6 + a * 0.4; a = a / a.mean() * np.array([24, 19, 18.0]); Image.fromarray(a.clip(0, 255).astype("uint8")).save(os.path.join(OUT, "leather.png"))
