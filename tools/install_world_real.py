"""Installs the picked paintings of tools/comfy/gen_world.py into the game (originals stay where they are):
art/world/ (plates, walls, abyss, hazards, hub scenes), art/props/real/, art/decals/real/, art/npcs/real/.
PICK names the take chosen by eye where it is not take 0.   Run: python tools/install_world_real.py   ("rifts", "more", "last [13 ...]": only the art that came with the rifts)
"""
import os, glob, sys
from lift import gamma_of, lift
import numpy as np
from PIL import Image, ImageEnhance, ImageOps
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "_gen", "world")
ART = os.path.join(ROOT, "art")
PICK = {"prop/f15_pot": 1, "prop/f15_root": 1, "prop/f13_column": 1, "prop/f13_pot": 1, "prop/f13_rune": 1, "prop/f13_brazier": 1, "npc/dummy": 1, "prop/wager_table": 3, "wall/7": 3, "wall/9": 2, "hazard/6": 2}
FADE = {"f13_0", "f13_5", "f14_5", "f15_1", "f0_0", "f1_4", "f6_2", "f7_5"}
DECAL_W = {"f16_0": 95, "f16_1": 80, "f16_2": 85, "f16_3": 100, "f16_4": 60, "f16_5": 90, "f15_0": 110, "f15_2": 75, "f15_3": 150, "f15_4": 58, "f15_5": 150, "f13_0": 220, "f13_1": 90, "f13_2": 130, "f13_3": 130, "f13_4": 80, "f13_5": 200, "f0_0": 260, "f0_1": 105, "f0_3": 190, "f0_4": 190, "f0_5": 190, "f1_1": 110, "f1_3": 110, "f1_4": 260, "f2_0": 100, "f2_1": 230, "f2_3": 210,
           "f3_0": 100, "f3_2": 110, "f3_4": 210, "f3_5": 140, "f4_0": 80, "f4_1": 110, "f4_2": 95, "f4_4": 210, "f4_5": 230,
           "f6_0": 110, "f6_1": 80, "f6_2": 240, "f6_4": 90, "f6_5": 190, "f7_0": 140, "f7_2": 80, "f7_3": 190, "f7_5": 240}   # sized against the hero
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


def decals(names):
    for n in names:
        im = src("decal", n)
        if n in FADE:   # rubble that ran off the picture: faded out to a loose patch
            a = np.asarray(im).copy()
            y, x = [np.linspace(-1, 1, k) for k in a.shape[:2]]
            r = np.hypot(y[:, None], x[None]) + (ndi.gaussian_filter(np.random.default_rng(3).random(a.shape[:2]), 40) - 0.5) * 6
            a[..., 3] = (a[..., 3] * np.clip((0.95 - r) / 0.2, 0, 1)).astype(np.uint8)
            im = Image.fromarray(a)
        save(fit(im, w=DECAL_W.get(n, 150)), "decals", "real", n + ".png")   # drawn at a quarter of this (Room)


def rifts():
    """The two floors that came with the rifts (6 catacombs, 7 frost) and natural rock for the caves (8, wall 9)."""
    inner = lambda im, x0, y0, x1, y1: im.crop((round(im.width * x0), round(im.height * y0), round(im.width * x1), round(im.height * y1)))
    for i, takes in ((6, (0, 1)), (7, (2, 3)), (8, (0, 1))):
        for t, take in enumerate(takes):
            im = src("floor", str(i), take)
            if i == 6:
                im = inner(im, 0.10, 0.15, 0.90, 0.85)      # painted as a basin: without its rim
            save(level(im, FLOOR_LUMA[i], 0.68 if i == 8 else 0.8).resize((1344, 768), Image.LANCZOS), "world", f"floor_{i}_{t}.png")
        save(src("abyss", str(i)).convert("RGB"), "world", f"abyss_{i}.png")
    for i in (6, 7, 8, 9):
        save(seamless(src("wall", str(i))), "world", f"wall_{i}.png")
    for i in (6, 7):
        im = src("hazard", str(i))
        if i == 6:
            im = inner(im, 0.18, 0.44, 0.62, 0.88)          # open water only
        q = np.asarray((im if i == 6 else inner(im, 0.12, 0.12, 0.88, 0.88)).convert("RGB").resize((512, 512), Image.LANCZOS))
        q = np.concatenate([q, q[:, ::-1]], 1)              # mirrored: a crossfade left a cross in the open water
        q = Image.fromarray(np.concatenate([q, q[::-1]], 0))
        hz = ImageEnhance.Color(ImageEnhance.Brightness(q).enhance(1.25)).enhance(1.5)
        save(hz.resize((768, 768), Image.LANCZOS), "world", f"hazard_{i}.png")
    new = lambda g: [os.path.basename(f)[:-7] for f in glob.glob(os.path.join(SRC, g, "f[67]_*__0.png"))]
    props(new("prop"))
    decals(new("decal"))
    bones = src("prop", "f6_rune").rotate(-80, Image.BICUBIC, expand=True)      # painted upright and without legs: it lies where it fell
    save(fit(bones.crop(bones.getbbox()), h=230), "props", "real", "f6_rune.png")
    k = fit(src("prop", "f7_statue"), h=420)                                     # all ice, or he passes for a living guard
    a = np.asarray(k).astype(float)
    y = (a[..., :3] @ [0.299, 0.587, 0.114])[..., None]
    a[..., :3] = np.clip(y * np.array([0.72, 0.98, 1.2]) * 0.9 + np.array([34, 56, 74]), 0, 255)
    save(Image.fromarray(a.astype(np.uint8)), "props", "real", "f7_statue.png")
    print("ok")


def more():
    """The Bone Dunes (10), the Crimson Cathedral (11), the Glimmering Deep (12)."""
    for i, luma in ((10, 78), (11, 56), (12, 58)):
        for t in range(2):
            im = level(src("floor", str(i), t), luma, 0.72)
            save((denser(im) if i == 11 else im).resize((1344, 768), Image.LANCZOS), "world", f"floor_{i}_{t}.png")
        save(src("abyss", str(i)).convert("RGB"), "world", f"abyss_{i}.png")
        save(seamless(src("wall", str(i))), "world", f"wall_{i}.png")
        hz = ImageEnhance.Color(ImageEnhance.Brightness(seamless(src("hazard", str(i)))).enhance(1.25)).enhance(1.4)
        save(hz.resize((512, 512), Image.LANCZOS), "world", f"hazard_{i}.png")
    new = lambda g: [os.path.basename(f)[:-7] for f in glob.glob(os.path.join(SRC, g, "f1[012]_*__0.png"))]
    props(new("prop"))
    decals(new("decal"))
    print("ok")


def last(only):
    """The Plague Quarter (13), the Shattered Isles (14), the Flesh Warrens (15), the Endless Library (16)."""
    for i, luma in ((13, 62), (14, 60), (15, 44), (16, 52)):
        if only and str(i) not in only: continue
        for t in range(2):
            im = level(src("floor", str(i), t), luma, 0.74, 0.42 if i == 15 else 0.75)
            save((denser(im) if i == 16 else im).resize((1344, 768), Image.LANCZOS), "world", f"floor_{i}_{t}.png")
        save(src("abyss", str(i)).convert("RGB"), "world", f"abyss_{i}.png")
        if i in (13, 16):      # built walls: what stands (118 px of a texture 430 px high) is one whole storey, one whole set of shelves
            im = src("wall", str(i)).convert("RGB")
            y0, y1 = {13: (0.5, 0.955), 16: (0.015, 0.515)}[i]
            row = im.crop((0, round(im.height * y0), im.width, round(im.height * y1))).resize((512, 281), Image.LANCZOS)
            sheet = Image.new("RGB", (1024, 1024))
            for y in range(1024 - 281, -281, -281):
                for k in range(4): sheet.paste(row if k % 2 == 0 else ImageOps.mirror(row), (k * row.width, y))
            save(sheet, "world", f"wall_{i}.png")
            save(ImageEnhance.Brightness(seamless(src("wall", f"r{i}"))).enhance(0.8), "world", f"roof_{i}.png")
        else: save(seamless(src("wall", str(i))), "world", f"wall_{i}.png")
        hz = ImageEnhance.Color(ImageEnhance.Brightness(seamless(src("hazard", str(i)))).enhance(1.25)).enhance(1.4)
        save(hz.resize((512, 512), Image.LANCZOS), "world", f"hazard_{i}.png")
        new = lambda g: [os.path.basename(f)[:-7] for f in glob.glob(os.path.join(SRC, g, f"f{i}_*__0.png"))]
        props(new("prop"))
        decals(new("decal"))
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
    decals(os.path.basename(f)[:-7] for f in glob.glob(os.path.join(SRC, "decal", "*__0.png")))
    for n in ("ferryman", "keeper", "dummy"):
        im = fit(src("npc", n), h=520)
        save(im if n == "dummy" else lift(im, gamma_of(im, 0.23)), "npcs", "real", n + ".png")
    print("ok")


if __name__ == "__main__":
    last(sys.argv[2:]) if sys.argv[1:2] == ["last"] else {"rifts": rifts, "more": more}.get("".join(sys.argv[1:]), main)()
