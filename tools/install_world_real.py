"""Installs the picked paintings of tools/comfy/gen_world.py into the game (originals stay where they are):
art/world/ (plates, walls, abyss, hazards, hub scenes), art/props/real/, art/decals/real/, art/npcs/real/.
PICK names the take chosen by eye where it is not take 0.   Run: python tools/install_world_real.py   ("rifts": only the art that came with the rifts)
"""
import os, glob, sys
from lift import gamma_of, lift
import numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "_gen", "world")
ART = os.path.join(ROOT, "art")
PICK = {"npc/dummy": 1}
FADE = {"f0_0", "f1_4"}
DECAL_W = {"f0_0": 260, "f0_1": 105, "f0_3": 190, "f0_4": 190, "f0_5": 190, "f1_1": 110, "f1_3": 110, "f1_4": 260, "f2_0": 100, "f2_1": 230, "f2_3": 210,
           "f3_0": 100, "f3_2": 110, "f3_4": 210, "f3_5": 140, "f4_0": 80, "f4_1": 110, "f4_2": 95, "f4_4": 210, "f4_5": 230}   # sized against the hero
FLOOR_LUMA = {0: 62, 1: 56, 2: 58, 3: 84, 4: 52, 5: 66, 6: 60, 7: 86, 8: 60}   # mean brightness of each plate: dark enough that figures and warnings stand out


def src(g, n, t=None):
    return Image.open(os.path.join(SRC, g, f"{n}__{PICK.get(f'{g}/{n}', 0) if t is None else t}.png"))


def save(im, *path):
    p = os.path.join(ART, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p)


def level(im, luma, contrast=0.8, sat=0.75):
    """A calm ground: big light and dark patches evened out, set to one brightness, colours held back."""
    a = np.asarray(ImageEnhance.Color(im.convert("RGB")).enhance(sat)).astype(float)
    y = a @ [0.299, 0.587, 0.114]
    low = ndi.gaussian_filter(y, 90)
    a *= (0.35 + 0.65 * y.mean() / np.maximum(low, 8))[..., None]
    a = (a - a.mean((0, 1))) * contrast + a.mean((0, 1))
    a *= luma / max((a @ [0.299, 0.587, 0.114]).mean(), 1)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def denser(im, zoom=1.55, off=(0.17, 0.11)):
    """The plate mirrored past its edges and cropped off-centre: smaller slabs against the figures, joints still meeting."""
    a = np.asarray(im.crop((round(im.width * 0.05), round(im.height * 0.07), round(im.width * 0.95), round(im.height * 0.93))))   # the rim often has a curb
    a = np.concatenate([a, a[:, ::-1]], 1)
    a = np.concatenate([a, a[::-1]], 0)
    h, w = a.shape[0] // 2, a.shape[1] // 2
    y, x = round(h * off[1]), round(w * off[0])
    return Image.fromarray(a[y:y + round(h * zoom), x:x + round(w * zoom)]).resize((1600, 914), Image.LANCZOS)


def seamless(im):
    """Mirror-free wrap: the picture crossfaded with itself shifted by half, so opposite edges meet."""
    a = np.asarray(im.convert("RGB")).astype(float)
    b = np.roll(a, (a.shape[0] // 2, a.shape[1] // 2), (0, 1))
    y, x = [np.abs(np.linspace(-1, 1, n)) for n in a.shape[:2]]
    m = np.clip((np.maximum(y[:, None], x[None]) - 0.62) / 0.3, 0, 1)[..., None]
    return Image.fromarray((a * (1 - m) + b * m).astype(np.uint8))


def fit(im, w=None, h=None):
    s = min((w or 1e9) / im.width, (h or 1e9) / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)


def props(names):
    for n in names:
        save(fit(src("prop", n), h=640 if n in ("gate", "tree", "altar", "f0_gate", "f1_gate", "f2_gate", "f3_gate", "f4_gate") else 420), "props", "real", n + ".png")


def rifts():
    """The two floors that came with the rifts (6 catacombs, 7 frost) and natural rock for the caves (8, wall 9)."""
    for i in (6, 7, 8):
        for t in range(2):
            save(level(src("floor", str(i), t), FLOOR_LUMA[i]), "world", f"floor_{i}_{t}.png")
        save(src("abyss", str(i)).convert("RGB"), "world", f"abyss_{i}.png")
    for i in (6, 7, 8, 9):
        save(seamless(src("wall", str(i))), "world", f"wall_{i}.png")
    for i in (6, 7):
        hz = ImageEnhance.Color(ImageEnhance.Brightness(seamless(src("hazard", str(i)))).enhance(1.25)).enhance(1.5)
        save(hz.resize((512, 512), Image.LANCZOS), "world", f"hazard_{i}.png")
    new = lambda g: [os.path.basename(f)[:-7] for f in glob.glob(os.path.join(SRC, g, "f[67]_*__0.png"))]
    props(new("prop"))
    for n in new("decal"):
        save(fit(src("decal", n), w=DECAL_W.get(n, 150)), "decals", "real", n + ".png")
    print("ok")


def main():
    for i in range(5):
        for t in range(2):
            im = level(src("floor", str(i), t), FLOOR_LUMA[i])
            save(im if i == 2 else denser(im), "world", f"floor_{i}_{t}.png")
        save(src("abyss", str(i)).convert("RGB"), "world", f"abyss_{i}.png")
        hz = ImageEnhance.Color(ImageEnhance.Brightness(seamless(src("hazard", str(i)))).enhance(1.25)).enhance(1.5)   # hazards must read as danger
        save(hz.resize((512, 512), Image.LANCZOS), "world", f"hazard_{i}.png")
        save(src("wall", str(i)).convert("RGB"), "world", f"wall_{i}.png")
    save(denser(level(src("floor", "5"), FLOOR_LUMA[5]), 1.4), "world", "floor_5_0.png")
    save(src("runner", "0").convert("RGB"), "world", "runner.png")
    save(src("scene", "title").convert("RGB"), "world", "title.png")
    save(src("scene", "hub_wall").convert("RGB").crop((0, 425, 1344, 651)).resize((1920, 323), Image.LANCZOS), "world", "hub_wall.png")
    props(os.path.basename(f)[:-7] for f in glob.glob(os.path.join(SRC, "prop", "*__0.png")))
    dais = src("prop", "dais")   # painted from straight above: laid down into the room's viewing angle, with a stone edge below
    top = dais.resize((640, 230), Image.LANCZOS)
    im = Image.new("RGBA", (640, 262))
    for k in range(32, 0, -1):
        edge = ImageEnhance.Brightness(top).enhance(0.28 + 0.25 * (k < 4))
        im.alpha_composite(edge, (0, k))
    im.alpha_composite(top)
    save(im, "props", "real", "dais.png")
    for f in glob.glob(os.path.join(SRC, "decal", "*__0.png")):
        n = os.path.basename(f)[:-7]
        im = src("decal", n)
        if n in FADE:   # rubble that ran off the picture: faded out to a loose patch
            a = np.asarray(im).copy()
            y, x = [np.linspace(-1, 1, k) for k in a.shape[:2]]
            r = np.hypot(y[:, None], x[None]) + (ndi.gaussian_filter(np.random.default_rng(3).random(a.shape[:2]), 40) - 0.5) * 6
            a[..., 3] = (a[..., 3] * np.clip((0.95 - r) / 0.2, 0, 1)).astype(np.uint8)
            im = Image.fromarray(a)
        save(fit(im, w=DECAL_W.get(n, 150)), "decals", "real", n + ".png")   # drawn at a quarter of this (Room)
    for n in ("ferryman", "keeper", "dummy"):
        im = fit(src("npc", n), h=520)
        save(im if n == "dummy" else lift(im, gamma_of(im, 0.23)), "npcs", "real", n + ".png")
    print("ok")


if __name__ == "__main__":
    rifts() if sys.argv[1:] == ["rifts"] else main()
