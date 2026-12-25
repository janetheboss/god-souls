"""Relic icons: one per relic in scripts/data/relics_data.gd -> art/icons/relics/<id>.png (144 px).

Each icon is the slot's silhouette (ring, amulet, helm, armour, bracer, girdle, boots, or the weapon's own art), painted
in pixels at 36 px and scaled up nearest-neighbour, in metal and gem colours picked from the relic's myth and id, on a
dark slot tinted by rarity (white, blue, purple, set green, legendary orange). Higher rarities get more ornament.
Run: python tools/paint_relics.py
"""
import hashlib, math, os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "scripts", "data", "relics_data.gd")
OUT = os.path.join(ROOT, "art", "icons", "relics")
LO, UP = 36, 4
SIZE = LO * UP
INK = (14, 9, 12, 255)

RARITY = {"common": (215, 215, 228), "rare": (90, 158, 255), "epic": (184, 97, 255), "set": (64, 242, 90), "legendary": (255, 140, 30)}
RANK = {"common": 0, "rare": 1, "epic": 2, "set": 2, "legendary": 3}
METALS = {   # dark, mid, light, shine
    "bronze": [(70, 38, 18), (150, 90, 40), (208, 146, 72), (255, 222, 160)],
    "gold": [(90, 56, 10), (196, 140, 30), (246, 204, 74), (255, 246, 190)],
    "silver": [(56, 60, 74), (128, 136, 156), (190, 198, 214), (246, 248, 255)],
    "iron": [(34, 34, 42), (76, 78, 92), (124, 128, 144), (196, 200, 214)],
    "bone": [(80, 66, 50), (160, 142, 112), (214, 200, 168), (250, 244, 226)],
    "leather": [(46, 26, 16), (100, 60, 34), (150, 98, 58), (204, 156, 104)],
}
GEMS = [(230, 40, 40), (40, 130, 255), (40, 210, 110), (170, 70, 255), (255, 170, 30), (240, 240, 255), (30, 220, 220)]
CULTURE_METAL = {"Greek": ["bronze", "gold"], "Norse": ["iron", "silver"], "Egyptian": ["gold"], "Irish": ["silver", "bronze"],
                 "Arthurian": ["silver", "gold"], "Hindu": ["gold"], "Indian": ["gold"], "Vedic": ["gold"], "Japanese": ["iron", "silver"]}


def relics():
    rows = re.findall(r'\["([a-z0-9_]+)", "([^"]+)", "(common|rare|epic|legendary|set)", "([a-z_]+)", "([a-z]*)", "([a-z]*)", \{[^}]*\}, "([^"]*)"\]', open(SRC, encoding="utf-8").read())
    return [dict(id=r[0], name=r[1], rarity=r[2], kind=r[3], weapon=r[4], set=r[5], myth=r[6]) for r in rows]


def plain():
    """the common, rare and epic things (RelicsData.PLAIN)"""
    t = open(SRC, encoding="utf-8").read(); t = t[t.index("const PLAIN: Dictionary"):t.index("const PLAIN_WORTH")]; out = []
    arms = ("sword", "hammer", "bow", "gun", "claws", "daggers", "staff", "orb", "spear", "axe")
    for k, names in re.findall(r'"(\w+)": \[\[([^\]]+)\]', t):
        for w, n in zip(("common", "rare", "epic"), re.findall(r'"([^"]+)"', names)):
            out.append(dict(id=f"n_{w}_{k}", name=n, rarity=w, kind="weapon" if k in arms else k, weapon=k if k in arms else "", set="", myth=""))
    return out


def h(s, n):
    return int(hashlib.md5(s.encode()).hexdigest(), 16) % n


def pick_colors(r):
    culture = r["myth"].split(":")[0].split(" ")[0]
    pool = CULTURE_METAL.get(culture, list(METALS))
    name = r["name"].lower()
    metal = pool[h(r["id"], len(pool))]
    if any(w in name for w in ("hide", "pelt", "linen", "shirt", "fleece", "loincloth", "kilt", "sandal", "buskin", "tunic", "sash", "shroud", "veil", "cloak", "hood")):
        metal = "leather" if "fleece" not in name else "gold"
    if any(w in name for w in ("tooth", "fang", "talon", "claw", "bone")):
        metal = "bone" if r["kind"] != "weapon" else metal
    if r["set"]:
        metal = {"pendragon": "silver", "allfather": "iron", "thunderer": "iron", "huntress": "silver", "firethief": "bronze", "nyx": "iron", "ulfhednar": "leather", "thought": "iron", "sunmoon": "gold", "twins": "silver"}.get(r["set"], "iron")
    return METALS[metal], GEMS[h(r["id"] + "g", len(GEMS))]


def c(rgb, a=255):
    return tuple(rgb) + (a,)


def ell(d, cx, cy, rx, ry, col):
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col)


def gem(d, x, y, g, r=2):
    ell(d, x, y, r, r, c(tuple(int(v * 0.55) for v in g)))
    ell(d, x - 0.4, y - 0.4, r - 0.8, r - 0.8, c(g))
    d.point((round(x - r * 0.4), round(y - r * 0.4)), fill=(255, 255, 255, 255))


# --- silhouettes (36 px, centre 18,18) ------------------------------------------------------------------------
def ring(d, m, g, rank, v):
    ell(d, 18, 21, 11, 8, c(m[1])); ell(d, 18, 21, 7.5, 4.6, (0, 0, 0, 0))
    d.arc((7, 13, 29, 29), 200, 340, fill=c(m[2]), width=1)
    d.arc((7, 13, 29, 29), 20, 160, fill=c(m[0]), width=1)
    if rank >= 2:   # runes round the band
        for a in (30, 60, 120, 150):
            x = 18 + math.cos(math.radians(a)) * 9.5; y = 21 + math.sin(math.radians(a)) * 6.5
            d.point((round(x), round(y)), fill=c(m[3]))
    d.polygon([(13, 13), (23, 13), (21, 9), (15, 9)], fill=c(m[2]))   # bezel
    gem(d, 18, 9, g, 3 + (rank >= 3))
    if v % 2:
        d.point((13, 13), fill=c(m[3])); d.point((23, 13), fill=c(m[3]))


def amulet(d, m, g, rank, v):
    for i in range(14):   # chain
        t = i / 13
        d.point((round(5 + t * 13), round(3 + t * 13)), fill=c(m[2] if i % 2 else m[1]))
        d.point((round(31 - t * 13), round(3 + t * 13)), fill=c(m[2] if i % 2 else m[1]))
    shape = v % 4
    if shape == 0:   # round medallion
        ell(d, 18, 24, 8, 8, c(m[1])); ell(d, 18, 24, 6, 6, c(m[2])); gem(d, 18, 24, g, 3)
    elif shape == 1:   # scarab
        ell(d, 18, 24, 6, 8, c(m[1])); ell(d, 18, 24, 4.5, 6.5, c(g)); d.line((18, 17, 18, 31), fill=c(m[0]))
        for s in (-1, 1):
            d.line((18 + s * 6, 20, 18 + s * 10, 17), fill=c(m[2])); d.line((18 + s * 6, 28, 18 + s * 9, 31), fill=c(m[2]))
    elif shape == 2:   # ankh / cross
        ell(d, 18, 19, 4, 4, c(m[2])); ell(d, 18, 19, 2, 2, (0, 0, 0, 0))
        d.rectangle((13, 23, 23, 25), fill=c(m[2])); d.rectangle((17, 23, 19, 33), fill=c(m[2])); gem(d, 18, 24, g, 1.6)
    else:   # eye
        d.polygon([(8, 24), (18, 18), (28, 24), (18, 30)], fill=c(m[2])); ell(d, 18, 24, 4, 4, c(g)); ell(d, 18, 24, 1.6, 1.6, INK)
        d.line((16, 30, 14, 34), fill=c(m[1])); d.line((20, 30, 22, 33), fill=c(m[1]))
    if rank >= 3:
        for a in range(0, 360, 45):
            x = 18 + math.cos(math.radians(a)) * 11; y = 24 + math.sin(math.radians(a)) * 11
            d.point((round(x), round(y)), fill=c(g))


def head(d, m, g, rank, v, name):
    n = name.lower()
    if "hood" in n or "veil" in n:
        d.polygon([(18, 4), (29, 14), (30, 31), (6, 31), (7, 14)], fill=c(m[1])); ell(d, 18, 20, 7, 8, INK)
        ell(d, 15, 19, 1.2, 1.2, c(g)); ell(d, 21, 19, 1.2, 1.2, c(g)); return
    if "crown" in n or "laurel" in n or "circlet" in n:
        d.rectangle((7, 20, 29, 27), fill=c(m[1])); d.line((7, 20, 29, 20), fill=c(m[2]))
        for x in (8, 13, 18, 23, 28):
            d.polygon([(x - 2, 20), (x + 2, 20), (x, 11 if x == 18 else 14)], fill=c(m[2]))
        gem(d, 18, 23, g, 2.2); return
    if "laurel" in n:
        return
    ell(d, 18, 16, 11, 11, c(m[1])); d.rectangle((7, 16, 29, 30), fill=c(m[1]))   # dome and cheek guards
    ell(d, 15, 12, 4, 3, c(m[2]))
    d.rectangle((10, 18, 26, 20), fill=INK); d.rectangle((17, 18, 19, 28), fill=INK)   # T visor
    d.line((7, 30, 29, 30), fill=c(m[0]))
    if "wolf" in n or v % 3 == 1:   # horns
        d.polygon([(7, 12), (2, 4), (5, 12)], fill=c(METALS["bone"][2])); d.polygon([(29, 12), (34, 4), (31, 12)], fill=c(METALS["bone"][2]))
    elif v % 3 == 2:   # crest
        d.polygon([(10, 7), (18, 1), (27, 7), (18, 5)], fill=c(g))
    if rank >= 2:
        gem(d, 18, 8, g, 2)


def torso(d, m, g, rank, v, name):
    n = name.lower()
    soft = any(w in n for w in ("hide", "pelt", "linen", "shirt", "fleece", "tunic", "mail", "cloak"))
    d.polygon([(4, 8), (13, 5), (23, 5), (32, 8), (30, 17), (26, 16), (25, 32), (11, 32), (10, 16), (6, 17)], fill=c(m[1]))
    d.polygon([(13, 5), (18, 10), (23, 5)], fill=INK)
    if soft:
        for x in range(11, 26, 3):   # fur / fringe at the hem
            d.line((x, 30, x + 1, 33), fill=c(m[2]))
        for y in range(12, 30, 4):
            d.line((12, y, 24, y), fill=c(m[0]))
    else:
        d.line((18, 11, 18, 31), fill=c(m[0]))
        d.arc((10, 9, 26, 22), 20, 160, fill=c(m[2]))
        ell(d, 9, 9, 4, 3, c(m[2])); ell(d, 27, 9, 4, 3, c(m[2]))   # pauldrons
    if rank >= 1:
        gem(d, 18, 16, g, 2 + (rank >= 3))


def arm(d, m, g, rank, v, name):
    d.polygon([(10, 4), (24, 4), (25, 22), (9, 22)], fill=c(m[1]))   # bracer
    for y in (7, 14, 20):
        d.line((10, y, 24, y), fill=c(m[2]))
    d.polygon([(8, 22), (26, 22), (28, 30), (6, 30)], fill=c(m[2 if "glove" in name.lower() else 1]))   # hand
    for x in (8, 13, 18, 23):
        d.rectangle((x, 30, x + 3, 33), fill=c(m[1]))
    if rank >= 1:
        gem(d, 17, 11, g, 2)
    if rank >= 3:
        d.line((26, 6, 31, 2), fill=c(g)); d.line((26, 12, 32, 10), fill=c(g))


def pants(d, m, g, rank, v, name):
    d.rectangle((5, 8, 31, 14), fill=c(m[1])); d.line((5, 8, 31, 8), fill=c(m[2]))   # belt
    d.rectangle((15, 7, 21, 15), fill=c(m[2])); gem(d, 18, 11, g, 2)
    for i, x in enumerate((6, 12, 18, 24)):   # hanging tassets
        d.polygon([(x, 15), (x + 6, 15), (x + 5, 30 - (i % 2) * 3), (x + 1, 30 - (i % 2) * 3)], fill=c(m[1] if i % 2 else m[0]))
        d.line((x + 1, 17, x + 5, 17), fill=c(m[2]))
    if rank >= 2:
        for x in (8, 26):
            d.point((x, 11), fill=c(m[3]))


def legs(d, m, g, rank, v, name):
    n = name.lower()
    d.polygon([(12, 3), (22, 3), (22, 24), (31, 27), (31, 32), (10, 32), (11, 22)], fill=c(m[1]))
    d.line((12, 3, 22, 3), fill=c(m[2])); d.line((11, 24, 22, 24), fill=c(m[2]))
    d.rectangle((13, 8, 21, 10), fill=c(m[2]))
    if "talaria" in n or "wing" in n or "hermod" in n or v % 4 == 3:
        d.polygon([(11, 10), (2, 4), (4, 9), (1, 12), (5, 14), (11, 15)], fill=c((240, 240, 255)))
    if rank >= 1:
        gem(d, 17, 16, g, 2)


WEAPON_IMG = {}


def weapon(r, m, g, rank):
    w = r["weapon"]
    if w not in WEAPON_IMG:
        WEAPON_IMG[w] = Image.open(os.path.join(ROOT, "art", "ui", "pick_%s.png" % w)).convert("RGBA")
    im = WEAPON_IMG[w].copy()
    im = im.rotate(-35 if w not in ("bow",) else 0, expand=True, resample=Image.BICUBIC)
    im = im.crop(im.getbbox())
    im.thumbnail((int(SIZE * 0.78), int(SIZE * 0.78)), Image.LANCZOS)
    return im


def frame(rarity, rank):
    col = RARITY[rarity]
    f = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    dist = np.hypot(xx - SIZE / 2, yy - SIZE * 0.55) / (SIZE * 0.7)
    k = np.clip(1.0 - dist, 0, 1) ** 1.4
    arr = np.zeros((SIZE, SIZE, 4), np.uint8)
    for i in range(3):
        arr[:, :, i] = (16 + k * col[i] * (0.32 + 0.12 * rank)).astype(np.uint8)
    arr[:, :, 3] = 255
    f = Image.fromarray(arr)
    d = ImageDraw.Draw(f)
    d.rectangle((0, 0, SIZE - 1, SIZE - 1), outline=(8, 6, 6, 255), width=4)
    d.rectangle((4, 4, SIZE - 5, SIZE - 5), outline=c(tuple(int(v * 0.8) for v in col)), width=3)
    for x, y in ((4, 4), (SIZE - 14, 4), (4, SIZE - 14), (SIZE - 14, SIZE - 14)):   # gilt corners
        d.rectangle((x, y, x + 9, y + 9), fill=c(col))
    return f


def outline(im):
    a = np.array(im)[:, :, 3] > 40
    dd = a.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        dd |= np.roll(np.roll(a, dx, 1), dy, 0)
    arr = np.array(im); arr[dd & ~a] = INK
    return Image.fromarray(arr)


def paint(r):
    m, g = pick_colors(r)
    rank = RANK[r["rarity"]]
    v = h(r["id"] + "v", 12)
    out = frame(r["rarity"], rank)
    if r["kind"] == "weapon":
        im = weapon(r, m, g, rank)
        glow = Image.new("RGBA", im.size, c(RARITY[r["rarity"]], 0))
        glow.putalpha(im.split()[3].filter(ImageFilter.GaussianBlur(6)).point(lambda a: int(a * 0.7)))
        x, y = (SIZE - im.width) // 2, (SIZE - im.height) // 2
        out.alpha_composite(glow, (x, y)); out.alpha_composite(im, (x, y))
        dd = ImageDraw.Draw(out)   # the relic's own gem, so weapon relics of one weapon tell apart
        ell(dd, SIZE - 26, SIZE - 26, 11, 11, INK); ell(dd, SIZE - 26, SIZE - 26, 8, 8, c(g)); ell(dd, SIZE - 29, SIZE - 29, 3, 3, (255, 255, 255, 220))
        return out
    lo = Image.new("RGBA", (LO, LO), (0, 0, 0, 0))
    d = ImageDraw.Draw(lo)
    k = r["kind"]
    if k == "ring": ring(d, m, g, rank, v)
    elif k == "amulet": amulet(d, m, g, rank, v)
    elif k == "head": head(d, m, g, rank, v, r["name"])
    elif k == "torso": torso(d, m, g, rank, v, r["name"])
    elif k == "arm": arm(d, m, g, rank, v, r["name"])
    elif k == "pants": pants(d, m, g, rank, v, r["name"])
    elif k == "legs": legs(d, m, g, rank, v, r["name"])
    big = outline(lo).resize((SIZE, SIZE), Image.NEAREST)
    if rank >= 2:
        glow = Image.new("RGBA", big.size, c(RARITY[r["rarity"]], 0))
        glow.putalpha(big.split()[3].filter(ImageFilter.GaussianBlur(8)).point(lambda a: int(a * 0.6)))
        out.alpha_composite(glow)
    out.alpha_composite(big)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    rs = relics()
    assert len(rs) == 160, len(rs)
    for r in rs:
        im = paint(r)
        assert im.size == (SIZE, SIZE)
        inner = np.array(im)[20:-20, 20:-20, :3].astype(int)
        assert inner.std() > 12, (r["id"], "blank icon")
        im.save(os.path.join(OUT, r["id"] + ".png"))
    print("ok", len(rs), "icons")


if __name__ == "__main__":
    main()
