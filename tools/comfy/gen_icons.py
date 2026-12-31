"""Every icon in the game (SDXL), from the words in icon_words.py. What words alone get wrong (a pair of pauldrons came with a knight in them, a
spear became a sword) starts from a rough coloured sketch of the right shape.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_icons.py [group:]name ...   -> tools/_gen/icons/<group>/<name>.png (items cut free as well)
  groups: item armor skill blow rune tree.   a group alone: all of it that is not painted yet.   SEED=n re-rolls.   DN=0.7 how far from the sketch.   FROM=name starts from that painting
Then: python tools/icons_from_paint.py
"""
import os, re, sys, time, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.dirname(HERE)]
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import sdxl
from icon_words import ABILITIES, ARMOR, BLOWS, ITEMS, PASSIVES, RUNES, SETS
from paint_relics import relics

ROOT = os.path.dirname(os.path.dirname(HERE)); OUT = os.path.join(ROOT, "tools", "_gen", "icons"); SIDE = 768
ITEM = ("hand painted fantasy action rpg inventory item icon art, chunky heroic proportions, bold readable silhouette, rich painterly brush strokes, strong warm key light from the upper left, "
        "cold rim light on the right edge, deep shadows, glowing accents, ornate engraved detail, plain flat dark grey background")
ITEM_NO = "photo, flat lighting, thin, tiny, person, face, head, neck, hands, mannequin, knight, text, frame, scenery, landscape, floor, shadow on the ground, collage, grid of pictures, multiple views, sheet, variations"
DEED = ("hand painted dark fantasy action rpg skill icon, explosive motion, bold simple shapes, dramatic diagonal composition, thick painterly brush strokes, blazing light against near black background, "
        "very high contrast, fills the whole picture")
SIGN = ("hand painted dark fantasy action rpg skill icon, one single bold symbol filling the picture, dramatic, menacing, wreathed in blazing magical light and smoke, thick painterly brush strokes, sparks, "
        "near black background, very high contrast")
DEED_NO = "photo, text, letters, frame, border, ui, many small details, clutter, white background, nude, pale grey"

# how a thing of its kind is laid out; {} is what it is
VIEW = {          # what must not be there stands in ITEM_NO: "no person" here would only call one
    "ring": "one single large finger ring, {}, three quarter view, standing upright", "amulet": "one single necklace, {}, front view, large pendant filling the picture",
    "head": "one single hollow helmet standing alone, black and empty inside, {}, three quarter view", "shoulders": "a matching pair of two big layered pauldrons side by side, {}, shoulder armour plates",
    "torso": "one single hollow breastplate armour piece, {}, front view", "arm": "one single hollow armoured glove with bracer, {}",
    "pants": "one single war belt, {}, front view", "legs": "a pair of hollow armoured boots, {}, three quarter view",
    "sword": "one single huge ornate sword lying diagonally, {}, full length visible", "hammer": "one single huge two handed war hammer lying diagonally, {}, massive head on a long handle",
    "gun": "one single heavy ornate antique flintlock pistol, {}, side view, pointing to the upper right", "bow": "one single massive war bow, {}, taut bowstring from tip to tip, whole bow visible",
    "axe": "one single huge ornate battle axe lying diagonally, {}, wide blade at the upper right, long handle, full length visible", "staff": "one single long straight magic sceptre lying diagonally, a weapon on its own, {}, its ornate head at the upper right, full length visible",
    "orb": "one single large magical orb, {}, glowing from within, filling the picture",
    "spear": "one single polearm lying diagonally, a long round wooden shaft, at its top {}", "daggers": "two matching daggers crossed in an x, {}, points up",
    "crossbow": "(one single medieval crossbow seen from above:1.4), a short thick steel bow mounted crosswise on the front end of a wide wooden rifle stock, string drawn back, one bolt in its groove, {}, whole crossbow visible",
    "knife": "one single knife lying diagonally, {}, one blade pointing to the upper right, full length visible", "shield": "one single shield, {}, front view, filling the picture",
    "book": "one single thick ancient spell book, {}, three quarter view, slightly open, magic light between the pages", "trident": "(one single long war trident lying diagonally:1.4), one straight shaft, its head a fork of exactly three parallel steel prongs at the upper right, ornate engraved weathered metal, {}, full length visible",
    "claws": "one single armoured fist weapon, {}, long curved blades pointing up",
}
ALSO_NO = {"crossbow": "sword, blade, dagger, spear, staff, longbow, pistol, two weapons, person, wings", "knife": "two knives, pair, sword, crossed, second blade", "shield": "sword, helmet, two shields, armour", "book": "two books, bookshelf, table, letters, candle, person", "trident": "sword, two weapons, single blade, axe, feather, wings, leaf, bird, three spears",
           "staff": "wizard, man, robe, beard, two staves, pair, crossed, second weapon", "bow": "arrow, crossbow, sword", "spear": "sword, two blades, sword hilt", "torso": "helmet, arms, shield", "shoulders": "helmet, breastplate, chest armour, torso, collar, neck, arms, body, round shield", "daggers": "four blades, double ended", "head": "breastplate, shoulders, man, warrior, soldier, beard, mouth, skin, portrait, bust", "gun": "rifle, modern pistol, two guns", "hammer": "sword, blade, dagger, axe, two weapons", "legs": "legs, trousers", "pants": "bracelet, ring, woman, man, figure, trousers, shirt, dress, creature", "arm": "arm, skin, elbow, pair, two gloves, human hand", "sword": "two swords, dagger, cropped, second blade", "ring": "two rings, hand"}
COLOR = {"golden": (214, 160, 58), "gold": (214, 160, 58), "bronze": (160, 104, 52), "brass": (178, 134, 66), "copper": (180, 104, 66), "silver": (186, 194, 206), "white": (222, 222, 218), "ivory": (222, 208, 176), "bone": (212, 196, 160),
         "black": (52, 50, 58), "iron": (84, 86, 96), "steel": (130, 138, 152), "grey": (128, 128, 130), "marble": (196, 194, 190), "red": (178, 40, 34), "crimson": (160, 24, 34), "blood": (150, 20, 24), "orange": (232, 120, 36), "burning": (240, 128, 36),
         "lava": (240, 100, 30), "green": (64, 156, 72), "emerald": (36, 150, 84), "jade": (66, 160, 112), "blue": (60, 108, 200), "cyan": (70, 190, 220), "violet": (126, 66, 190), "purple": (126, 66, 190), "pink": (230, 130, 160), "brown": (118, 78, 46),
         "leather": (110, 72, 44), "wood": (128, 88, 50), "wooden": (128, 88, 50), "bamboo": (110, 150, 70), "linen": (206, 196, 170), "turquoise": (60, 180, 170), "yellow": (240, 210, 80), "fur": (150, 130, 104)}


def colors(words):
    c = [COLOR[w] for w in re.findall(r"[a-z]+", words) if w in COLOR]
    return (c + [(130, 138, 152), (214, 160, 58)])[:3] if c else [COLOR["steel"], COLOR["gold"], COLOR["red"]]


has = lambda words, *stems: any(re.search(r"\b" + w, words) for w in stems)       # "wing" is in wings, not in glowing


class Sketch:
    """flat shapes with a lit and a dark side: all the painter needs"""
    def __init__(s, c):
        c = [tuple(v * .55 + sum(k) * .057 + 14 for v in k) for k in c]; s.im = Image.new("RGB", (SIDE, SIDE), (58, 58, 60)); s.c = [c[k % len(c)] for k in range(3)]
    def poly(s, p, k=0, lit=1.0):
        m = Image.new("L", (SIDE, SIDE)); ImageDraw.Draw(m).polygon([(x * SIDE, y * SIDE) for x, y in p], fill=255); s._lay(m, k, lit)
    def line(s, p, w, k=0, lit=1.0):
        m = Image.new("L", (SIDE, SIDE)); d = ImageDraw.Draw(m); q = [(x * SIDE, y * SIDE) for x, y in p]; d.line(q, fill=255, width=round(w * SIDE), joint="curve")
        for x, y in (q[0], q[-1]): r = w * SIDE / 2; d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        s._lay(m, k, lit)
    def oval(s, x, y, rx, ry, k=0, lit=1.0):
        s.poly([(x + rx * np.cos(a), y + ry * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 40)], k, lit)
    def _lay(s, m, k, lit):
        a = np.asarray(m, float) / 255; b = np.asarray(m.filter(ImageFilter.GaussianBlur(16)), float) / 255; gy, gx = np.gradient(b); side = np.clip(1 + (gx + gy) * 26, 0.35, 1.7) * lit
        c = np.asarray(s.im, float); dark = np.asarray(m.filter(ImageFilter.MaxFilter(7)), float)[..., None] / 255; c = c * (1 - dark * 0.75); c = c * (1 - a[..., None]) + np.clip(np.array(s.c[k]) * side[..., None], 0, 255) * a[..., None]
        s.im = Image.fromarray(c.astype("uint8"))
    def done(s, mirror=False):
        a = np.asarray(s.im).copy()
        if mirror: a[:, SIDE // 2:] = a[:, :SIDE // 2][:, ::-1]
        n = np.random.default_rng(3).normal(0, 15, (SIDE // 8, SIDE // 8)); n = np.asarray(Image.fromarray(n.astype("float32")).resize((SIDE, SIDE)))[..., None]
        return Image.fromarray(np.clip(a + n, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.5))


def bezier(p, n=24):
    t = np.linspace(0, 1, n)[:, None]; p = np.array(p, float); return ((1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3]).tolist()


def horn(s, x, y, ex, ey, bend, w, k=0):
    """a thing that tapers from (x, y) to (ex, ey): spike, horn, feather, blade, snake"""
    a, b = np.array([x, y]), np.array([ex, ey]); n = np.array([-(b - a)[1], (b - a)[0]]); c = np.array(bezier([a, a + (b - a) * .35 + n * bend, a + (b - a) * .7 + n * bend, b])); t = np.gradient(c, axis=0); t = t / np.maximum(np.hypot(*t.T)[:, None], 1e-6); u = np.stack([-t[:, 1], t[:, 0]], 1)
    r = (w * (1 - np.linspace(0, 1, len(c)) ** 1.6))[:, None]; s.poly((c + u * r).tolist() + (c - u * r)[::-1].tolist(), k)


def shoulders(s, words):
    kind = next((k for k, w in {"wing": "feather wing", "snake": "snake", "flame": "volcanic burning", "horn": "horn spine leg", "bell": "bell", "skull": "skull mask idol face", "chain": "silk cloth collar", "gun": "turret", "scale": "scales"}.items() if has(words, *w.split())), "dome")
    cx = 0.25
    if kind == "wing":
        for i in range(6): horn(s, cx + .02, .5, cx - .21 + i * .055, .08 + abs(i - 2) * .035, -.12, .05, (1, 2)[i % 2])
    if kind in ("horn", "flame"):
        for i in range(4): horn(s, cx - .13 + i * .085, .45, cx - .22 + i * .1, .1 + (i % 2) * .08, .1 if kind == "horn" else -.2, .045, 1 if kind == "horn" else 2)
    if kind == "snake":
        for i in range(4): horn(s, cx - .1 + i * .07, .45, cx - .2 + i * .115, .13 + (i % 2) * .07, .5 * (-1) ** i, .035, 2)
    for i, (x, w, h, y) in enumerate(((-.075, .115, .1, .78), (-.055, .14, .11, .68), (-.03, .17, .13, .57), (0, .205, .19, .4))):      # a wide dome, and under it plates that taper out along the arm
        s.poly([(cx + x + w * np.cos(t), y + h * np.sin(t) * (1 if np.sin(t) < 0 else .75) + x * .2 * np.cos(t)) for t in np.linspace(0, 2 * np.pi, 40)], 0, .75 + .12 * i); s.line(bezier([(cx + x - w * .93, y + h * .3), (cx + x - w * .5, y + h * .85), (cx + x + w * .5, y + h * .85), (cx + x + w * .93, y + h * .3)]), .016, 1)
    s.line(bezier([(cx + .1, .2), (cx + .19, .24), (cx + .22, .34), (cx + .2, .47)]), .035, 1, 1.15)                                      # the edge that guards the neck
    if kind == "dome": s.oval(cx, .42, .09, .09, 1)
    if kind == "skull": s.oval(cx, .4, .12, .14, 1, 1.2); s.oval(cx - .045, .4, .03, .035, 2, .4); s.oval(cx + .045, .4, .03, .035, 2, .4); s.poly([(cx - .06, .5), (cx + .06, .5), (cx + .04, .56), (cx - .04, .56)], 1)
    if kind == "bell": s.poly([(cx - .07, .22), (cx + .07, .22), (cx + .13, .5), (cx - .13, .5)], 1, 1.2); s.oval(cx, .51, .04, .04, 2)
    if kind == "gun": s.oval(cx, .3, .09, .08, 1); s.line([(cx - .02, .29), (cx - .2, .22)], .05, 0); s.oval(cx, .3, .04, .04, 2)
    if kind == "chain": s.poly([(cx - .2, .4), (cx + .2, .36), (cx + .22, .9), (cx + .1, .76), (cx, .93), (cx - .12, .78)], 1, .9); s.oval(cx, .36, .2, .17, 0)
    if kind == "scale": s.line([(cx - .17, .3), (cx + .17, .3)], .02, 1); s.oval(cx - .15, .5, .07, .03, 1); s.oval(cx + .15, .5, .07, .03, 1); s.oval(cx, .3, .05, .05, 2)
    return s.done(True)


def torso(s, words):
    if has(words, "cloak", "cape", "robe", "silk"): s.poly([(.3, .15), (.5, .3), (.5, .97), (.3, .95), (.17, .99), (.09, .94), (.2, .4)], 2, .7)       # behind him
    s.poly([(.16, .3), (.3, .16), (.41, .13), (.5, .22), (.5, .93), (.38, .9), (.27, .8), (.28, .6), (.22, .48)], 0)                       # the shell, its neck open
    s.poly([(.41, .13), (.5, .15), (.5, .235), (.45, .21)], 2, .3)
    if has(words, "breastplate", "armour", "plate"):
        for i in range(3): s.oval(.17 + .01 * i, .3 + .075 * i, .12 - .012 * i, .08, 1 if i == 0 else 0, 1.1 - .12 * i)
    s.oval(.36, .42, .13, .13, 0, 1.2); s.line([(.3, .62), (.5, .66)], .016, 1); s.line([(.29, .72), (.5, .77)], .016, 1); s.line([(.3, .82), (.5, .88)], .02, 1); s.oval(.5, .45, .08, .09, 2, 1.2)
    if has(words, "tusk", "horn", "ram"): horn(s, .3, .2, .1, .08, -.3, .05, 1)
    if has(words, "rib", "bones"):
        for i in range(5): s.line(bezier([(.5, .36 + i * .1), (.4, .33 + i * .1), (.3, .36 + i * .1), (.27, .45 + i * .085)]), .03, 1, 1.2)
    return s.done(True)


def spear(s, words):
    at = lambda t, o: (.1 + .8 * t + o * .7071, .9 - .8 * t + o * .7071); wood = [at(-.06, 0), at(.62, 0)]
    s.c = s.c[:1] + [s.c[1], s.c[2]]; keep = s.c; s.c = [(84, 60, 40)] * 3; s.line(wood, .05, 0); s.c = keep
    for t in (.08, .2, .5): s.line([at(t, -.03), at(t, .03)], .03, 1)
    blade = lambda a, b, w, o=0.0: s.poly([at(a, o - .02), at(a + (b - a) * .3, o - w), at(b, o), at(a + (b - a) * .3, o + w), at(a, o + .02)], 0, 1.25)
    if has(words, "trident"):
        s.line([at(.56, -.14), at(.56, .14)], .05, 0); blade(.54, .92, .035, -.14); blade(.54, 1.04, .045); blade(.54, .92, .035, .14)
    elif "five" in words:
        for o, e in ((-.2, .84), (-.11, 1.0), (.11, 1.0), (.2, .84)): s.poly([at(.58, 0), at(.66, o * .8), at(e, o), at(.72, o * .35)], 0, 1.1)
        blade(.58, 1.1, .05)
    else:
        blade(.56, 1.1, .1 if has(words, "wide", "leaf", "ray") else .075)
        if has(words, "side", "horn", "hook", "barb", "jagged"):
            for t in (.62, .74):
                for d in (-1, 1): s.poly([at(t, 0), at(t + .06, d * .05), at(t - .06, d * .2), at(t - .02, d * .05)], 0, 1.05)
        if "halo" in words:
            a = np.linspace(.4, 5.6, 40); s.line([(at(.8, 0)[0] + .19 * np.cos(i), at(.8, 0)[1] + .19 * np.sin(i)) for i in a], .03, 1, 1.2)
        s.line([at(.6, 0), at(1.02, 0)], .012, 1, 1.4)
    s.oval(*at(.56, 0), .055, .055, 1); s.oval(*at(.56, 0), .025, .025, 2, 1.4)
    if has(words, "tassel", "feather", "plume", "cloth", "cord"): horn(s, *at(.52, .02), *at(.36, .22), .3, .05, 2); horn(s, *at(.5, .02), *at(.28, .14), .3, .04, 2)
    return s.done()


def sword(s, words):
    at = lambda t, o: (.9 - .8 * t + o * .7071, .1 + .8 * t + o * .7071); broad = .085 if has(words, "broad", "wide", "colossal", "massive", "huge") else .055; bend = .1 if has(words, "curved") else 0
    q = np.linspace(0, 1, 30); t = .26 + .82 * q; c = bend * 4 * (q - .5) ** 2 - bend; w = broad * (1 - q ** 5 * .97) * (1 + .14 * np.sin(q * 26) * has(words, "jagged", "broken", "cracked", "spiral"))
    s.poly([at(a, b + r) for a, b, r in zip(t, c, w)] + [at(a, b - r) for a, b, r in list(zip(t, c, w))[::-1]], 0, 1.25); s.line([at(.28, 0), at(.8, -bend)], .014, 2, 1.3)
    s.line([at(-.02, 0), at(.24, 0)], .05, 1, .6); s.oval(*at(-.03, 0), .05, .05, 1, 1.2); s.line([at(.29, -.19), at(.25, 0), at(.29, .19)], .055, 1, 1.15); s.oval(*at(.25, 0), .045, .045, 2, 1.3); return s.done()


def hammer(s, words):
    at = lambda t, o: (.08 + .68 * t + o * .7071, .92 - .68 * t + o * .7071); box = lambda a, b, w, k=0, lit=1.1: s.poly([at(a, -w), at(b, -w), at(b, w), at(a, w)], k, lit)
    keep = s.c; s.c = [(84, 60, 40)] * 3; s.line([at(-.04, 0), at(.8, 0)], .055, 0); s.c = keep; s.oval(*at(-.04, 0), .045, .045, 1)
    for t in (.1, .24, .38): s.line([at(t, -.035), at(t, .035)], .028, 1)
    if has(words, "club"):
        s.poly([at(.4, -.04), at(.62, -.1), at(.95, -.13), at(1.03, -.07), at(1.03, .07), at(.95, .13), at(.62, .1), at(.4, .04)], 0, 1.1)
        for t in (.62, .74, .86, .97):
            for o in (-.09, 0, .09): s.oval(*at(t, o), .022, .022, 1, 1.3)
    elif has(words, "mace", "ball", "bulb"): s.oval(*at(.86, 0), .19, .19, 0, 1.1); s.oval(*at(.86, 0), .09, .09, 2, 1.2); box(.62, .7, .08, 1); box(1.04, 1.09, .05, 1)
    elif has(words, "axe"):
        for d in (-1, 1): s.poly([at(.72, d * .02), at(.6, d * .22), at(.78, d * .29), at(1.0, d * .22), at(.9, d * .02)], 0, 1.2)
        box(.7, .94, .055, 1)
    else:       # a block with two faces, or a barrel
        box(.7, .98, .2); box(.67, 1.01, .05, 2, 1.2)
        for d in (-1, 1): s.poly([at(.665, d * .19), at(1.015, d * .19), at(1.015, d * .26), at(.665, d * .26)], 1, 1.15)
    return s.done()


def axe(s, words):
    at = lambda t, o: (.08 + .76 * t + o * .7071, .92 - .76 * t + o * .7071)
    keep = s.c; s.c = [(84, 60, 40)] * 3; s.line([at(-.04, 0), at(1.02, 0)], .05, 0); s.c = keep; s.oval(*at(-.04, 0), .04, .04, 1)
    for t in (.1, .24, .38): s.line([at(t, -.03), at(t, .03)], .026, 1)
    for d in (-1, 1) if has(words, "double") else (1,): s.poly([at(.76, d * .02), at(.6, d * .2), at(.6, d * .3), at(.78, d * .36), at(.98, d * .32), at(1.02, d * .22), at(.92, d * .02)], 0, 1.2)
    if not has(words, "double"): s.poly([at(.78, -.02), at(.84, -.17), at(.9, -.02)], 0, 1.1)
    s.poly([at(.74, -.05), at(.94, -.05), at(.94, .05), at(.74, .05)], 1, 1.2); return s.done()


def staff(s, words):
    at = lambda t, o: (.06 + .88 * t + o * .7071, .94 - .88 * t + o * .7071); s.line([at(-.02, 0), at(.8, 0)], .045, 0)
    for t in (.06, .3, .54, .72): s.line([at(t, -.03), at(t, .03)], .03, 1)
    for d in (-1, 1): s.poly([at(.74, 0), at(.8, d * .16), at(.96, d * .14), at(.86, d * .09), at(.8, d * .02)], 1, 1.15)
    s.oval(*at(.88, 0), .1, .1, 2, 1.45); return s.done()


def orb(s, words):
    s.oval(.5, .5, .36, .36, 0, 1.15); s.oval(.42, .4, .13, .11, 2, 1.5); s.oval(.5, .85, .2, .06, 1); return s.done()


def daggers(s, words):
    kind = next((k for k, w in {"wavy": "wavy", "sickle": "sickle", "fang": "fang curved", "needle": "needle"}.items() if has(words, *w.split())), "wide")
    def one(flip):
        m = lambda p: [((1 - x) if flip else x, y) for x, y in p]; at = lambda t, o: (.14 + .72 * t + o * .7071, .88 - .74 * t + o * .7071)
        s.line(m([at(.0, 0), at(.24, 0)]), .055, 1, .8); s.oval(*m([at(-.01, 0)])[0], .045, .045, 1, 1.2)
        n = 24; t = np.linspace(.3, 1.05, n); q = np.linspace(0, 1, n)
        w = {"wide": .062 * (1 - q ** 3) + .012 * np.sin(q * 3), "wavy": .05 * (1 - q ** 2), "sickle": .045 * (1 - q ** 2), "fang": .07 * (1 - q ** 1.3), "needle": .03 * (1 - q ** 3)}[kind]
        c = {"wide": q * 0, "wavy": .03 * np.sin(q * 15), "sickle": -.26 * np.sin(q * 2.6) * q, "fang": -.1 * np.sin(q * np.pi), "needle": q * 0}[kind]
        s.poly(m([at(a, b + r) for a, b, r in zip(t, c, w)] + [at(a, b - r) for a, b, r in list(zip(t, c, w))[::-1]]), 2 if flip and has(words, "one ") else 0, 1.25)
        s.line(m([at(.27, -.12), at(.3, 0), at(.27, .12)]), .045, 1, 1.15)
    one(True); one(False); return s.done()


def claws(s, words):
    paw = has(words, "paw", "foot", "bird", "talon")
    s.poly([(.32, .97), (.68, .97), (.72, .7), (.28, .7)], 1, .85); s.line([(.28, .74), (.72, .74)], .035, 2, .9); s.line([(.31, .92), (.69, .92)], .03, 1, 1.2)
    s.poly([(.26, .72), (.74, .72), (.78, .52), (.68, .42), (.32, .42), (.22, .52)], 0); s.oval(.22, .62, .06, .09, 0, .85)
    for i, x in enumerate((.29, .43, .57, .71)):
        if paw: s.oval(x, .45, .085, .11, 0, 1.15)
        horn(s, x, .46, x + (x - .5) * .5 + .02, .05 + abs(i - 1.5) * .04, (.5 - x) * .9 + .12, .042, 1 if not paw else (1 if s.c[1] != s.c[0] else 2))
    s.oval(.5, .6, .085, .085, 2, 1.3); return s.done()


def glove(s, words):
    s.poly([(.33, .96), (.67, .96), (.75, .6), (.25, .6)], 0, .9); s.line([(.25, .62), (.75, .62)], .045, 1, 1.15); s.line([(.33, .94), (.67, .94)], .035, 1, 1.1); s.oval(.5, .78, .07, .08, 2, 1.2)
    s.line(bezier([(.3, .52), (.2, .46), (.17, .36), (.19, .28)]), .085, 0, .9)
    s.poly([(.29, .62), (.71, .62), (.75, .4), (.67, .33), (.33, .33), (.26, .42)], 0)
    if has(words, "fist", "clenched", "cestus", "boxing"):
        for x in (.33, .45, .57, .69): s.oval(x, .33, .068, .1, 0, 1.15); s.oval(x, .27, .04, .035, 1, 1.25)
    else:
        for i, x in enumerate((.32, .44, .56, .68)):
            top = .1 + abs(i - 1.4) * .045; s.line([(x, .36), (x + (x - .5) * .22, top)], .085, 0, 1.12)
            for t in (.35, .68): s.line([(x - .034 + (x - .5) * .22 * t, .36 + (top - .36) * t), (x + .034 + (x - .5) * .22 * t, .36 + (top - .36) * t)], .018, 1)
    s.oval(.5, .47, .09, .08, 2, 1.25); return s.done()


def bow(s, words):
    at = lambda x, y: (.5 + (x - .5) * .7071 + (y - .5) * -.7071, .5 + (x - .5) * .7071 + (y - .5) * .7071)      # drawn upright, then tipped to the right
    kind = "moon" if "crescent" in words and "crescent moon at" not in words else "sun" if has(words, "ray", "wing") else "gear" if "mechanical" in words else "recurve"; r = lambda p: [at(*q) for q in p]
    tips = {}
    for d in (-1, 1):
        y = lambda v: .5 + d * v
        limb = bezier([(.34, y(.03)), (.28, y(.2)), (.42, y(.36)), (.6, y(.46))]) if kind != "moon" else bezier([(.3, y(.0)), (.3, y(.25)), (.44, y(.42)), (.64, y(.47))]); w = np.linspace(.05, .016, len(limb)) * (1.35 if kind != "recurve" else 1.15)
        if kind in ("recurve", "gear"): limb += bezier([limb[-1], (.65, y(.485)), (.66, y(.52)), (.6, y(.56))], 8); w = np.concatenate([w, np.linspace(.016, .02, 8)])
        a = np.array(limb); t = np.gradient(a, axis=0); t /= np.maximum(np.hypot(*t.T)[:, None], 1e-6); u = np.stack([-t[:, 1], t[:, 0]], 1) * w[:, None]
        s.line(r([(.6, .5), a[int(len(a) * .9)]]), .007, 2, 1.7)
        if kind == "sun":
            for i in range(4, 22, 4): p = a[i]; horn(s, *at(*p), *at(p[0] - .15, p[1] + d * .05), .1, .03, 1)
        s.poly(r((a + u).tolist() + (a - u)[::-1].tolist()), 0, 1.1)
        for i in (5, 12): s.line(r([a[i] + u[i] * 1.2, a[i] - u[i] * 1.2]), .02, 1, 1.2)
        if kind == "gear": s.oval(*at(*a[-3]), .055, .055, 1); s.oval(*at(*a[-3]), .025, .025, 0, .5)
        tips[d] = a[int(len(a) * .9)]
    s.line(r([tips[-1], tips[1]]), .009, 2, 1.8); s.line(r([(.33, .42), (.33, .58)]), .075, 1, .9); s.oval(*at(.33, .5), .05, .05, 2, 1.3); return s.done()


def trident(s, words):
    at = lambda t, o: (.06 + .84 * t + o * .7071, .94 - .84 * t + o * .7071); keep = s.c; s.c = [(84, 60, 40)] * 3; s.line([at(-.02, 0), at(.62, 0)], .045, 0); s.c = keep
    for t in (.02, .2, .38, .56): s.line([at(t, -.03), at(t, .03)], .034, 1)
    s.line(bezier([at(.8, -.17), at(.62, -.17), at(.62, .17), at(.8, .17)]), .05, 0, 1.15)
    for o, e in ((-.17, .97), (0, 1.07), (.17, .97)):
        s.line([at(.64 if o == 0 else .76, o), at(e - .1, o)], .042, 0, 1.2); s.poly([at(e - .12, o - .055), at(e, o), at(e - .12, o + .055), at(e - .09, o)], 0, 1.35)
    s.oval(*at(.63, 0), .05, .05, 1, 1.2); s.oval(*at(.63, 0), .025, .025, 2, 1.5); return s.done()


def crossbow(s, words):
    at = lambda t, o: (.08 + .8 * t + o * .7071, .92 - .8 * t + o * .7071); box = lambda a, b, w0, w1, k=0, lit=1.0: s.poly([at(a, -w0), at(b, -w1), at(b, w1), at(a, w0)], k, lit)
    for d in (-1, 1): s.line([at(.62, d * .43), at(.4, 0)], .012, 2, 1.7)
    box(-.04, .2, .1, .07, 0, .85); box(.2, .42, .05, .06, 0, .95); box(.42, .94, .065, .055, 0, 1.0); box(-.06, .0, .11, .1, 1, 1.1)
    for d in (-1, 1): s.line(bezier([at(.9, 0), at(.97, d * .18), at(.86, d * .34), at(.62, d * .44)]), .07, 1, 1.2); s.oval(*at(.62, d * .43), .03, .03, 2, 1.2)
    s.line([at(.4, 0), at(1.02, 0)], .028, 2, 1.5); s.poly([at(1.0, -.04), at(1.1, 0), at(1.0, .04)], 1, 1.4); box(.36, .43, .05, .05, 1, 1.25); box(.86, .95, .08, .08, 1, 1.15); return s.done()


def knife(s, words):
    at = lambda t, o: (.12 + .76 * t + o * .7071, .88 - .76 * t + o * .7071); q = np.linspace(0, 1, 26); t = .34 + .68 * q; c = (-.09 * np.sin(q * 2.6) if has(words, "curved", "hooked", "tusk") else q * 0); w = (.075 if has(words, "broad", "leaf") else .055) * (1 - q ** 3) + .004
    s.line([at(-.01, 0), at(.3, 0)], .07, 1, .8); s.oval(*at(-.02, 0), .05, .05, 1, 1.2); s.poly([at(a, b + r) for a, b, r in zip(t, c, w)] + [at(a, b - r) for a, b, r in list(zip(t, c, w))[::-1]], 0, 1.25); s.line([at(.32, -.11), at(.33, .11)], .045, 1, 1.15); s.oval(*at(.32, 0), .035, .035, 2, 1.3); return s.done()


def shield(s, words):
    if has(words, "kite", "heater"): out = [(.14, .12), (.5, .07), (.86, .12), (.85, .5), (.7, .78), (.5, .96), (.3, .78), (.15, .5)]
    elif has(words, "tower"): out = [(.22, .08), (.5, .04), (.78, .08), (.8, .92), (.5, .97), (.2, .92)]
    elif has(words, "eight"): out = [(.5 + (.27 + .07 * np.cos(4 * a)) * np.cos(a) * 1.05, .5 + .44 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 60)]
    else: out = [(.5 + .42 * np.cos(a), .5 + .42 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 60)]
    k = np.array(out); m = k.mean(0); s.poly(k.tolist(), 1, 1.1); s.poly((m + (k - m) * .86).tolist(), 0, 1.05)
    if "cross" in words: s.line([(.5, .16), (.5, .82)], .09, 2, 1.1); s.line([(.24, .4), (.76, .4)], .09, 2, 1.1)
    else: s.oval(.5, .48, .16, .16, 1, 1.2); s.oval(.5, .48, .1, .1, 2, 1.2)
    if has(words, "feather"):
        for x in (.2, .35, .5, .65, .8): horn(s, x, .84, x, 1.02, 0, .035, 2)
    if has(words, "spikes"):
        for a in np.linspace(0, 2 * np.pi, 13)[:-1]: horn(s, .5 + .36 * np.cos(a), .5 + .36 * np.sin(a), .5 + .5 * np.cos(a), .5 + .5 * np.sin(a), 0, .03, 1)
    return s.done()


def book(s, words):
    s.poly([(.14, .24), (.62, .1), (.88, .24), (.88, .8), (.4, .95), (.14, .8)], 0, .8); s.poly([(.2, .8), (.4, .91), (.84, .77), (.84, .7), (.4, .84), (.2, .73)], 1, 1.5); s.poly([(.12, .2), (.6, .06), (.84, .2), (.84, .68), (.38, .82), (.12, .7)], 0, 1.1)
    s.line([(.17, .24), (.38, .33), (.8, .22)], .018, 1, 1.2); s.line([(.38, .33), (.38, .78)], .02, 1, 1.2); s.oval(.6, .46, .12, .13, 1, 1.2); s.oval(.6, .46, .07, .08, 2, 1.5)
    for x, y in ((.8, .25), (.8, .63), (.43, .36), (.43, .73)): s.oval(x, y, .035, .035, 1, 1.2)
    return s.done()


def belt(s, words):
    s.poly([(.04, .4), (.3, .47), (.5, .49), (.5, .7), (.3, .68), (.04, .58)], 0); s.line([(.05, .42), (.3, .49), (.5, .51)], .018, 1); s.line([(.05, .57), (.3, .665), (.5, .685)], .018, 1)
    if has(words, "kilt", "flap", "skirt", "loincloth", "shroud", "plates", "sash", "trousers", "cloth", "scarf", "strips"):
        for x in (.1, .22, .34, .44): s.poly([(x - .06, .62), (x + .06, .66), (x + .05, .88 + x * .12), (x, .96), (x - .06, .86 + x * .1)], 2, .9)
        s.poly([(.04, .4), (.3, .47), (.5, .49), (.5, .7), (.3, .68), (.04, .58)], 0)
    s.oval(.5, .57, .17, .18, 1, 1.15); s.oval(.5, .57, .1, .11, 2, 1.2); return s.done(True)


SKETCH = {"shoulders": (shoulders, .69), "torso": (torso, .69), "spear": (spear, .72), "daggers": (daggers, .685), "claws": (claws, .69), "bow": (bow, .71), "pants": (belt, .74), "sword": (sword, .74), "hammer": (hammer, .66), "arm": (glove, .72), "axe": (axe, .7), "staff": (staff, .76), "orb": (orb, .82), "crossbow": (crossbow, .56), "knife": (knife, .7), "shield": (shield, .74), "book": (book, .74), "trident": (trident, .57)}


def job(group, name):
    """(prompt, style, words to avoid, sketch or None, how far from it)"""
    if group in ("skill", "blow"): return {"skill": ABILITIES, "blow": BLOWS}[group][name], DEED, DEED_NO, None, 0
    if group == "tree": return PASSIVES[name], SIGN, DEED_NO, None, 0
    if group == "rune": a, k = name.rsplit("_", 1); return RUNES[a][int(k)], SIGN, DEED_NO, None, 0
    flip = False
    if group == "armor": kind = {"helm": "head", "chest": "torso", "boots": "legs"}[name.split("_")[0]]; words = ARMOR[name]
    else:
        r = REL[name]; flip = r["kind"] == "arm_r"; kind = r["weapon"] if r["kind"] == "weapon" else "arm" if r["kind"].startswith("arm") else r["kind"]; words = ITEMS[name]
        if r["set"] in SETS and name != "g_dragon_head": words += ", " + SETS[r["set"]]      # its scales would bring the dragon with them
    sk = SKETCH.get(kind); pic = None
    if sk and name not in ("g_storm_armr",): pic = sk[0](Sketch(colors(words)), words)
    if pic is not None and flip: pic = pic.transpose(Image.FLIP_LEFT_RIGHT)
    view = "one single archer's quiver lying diagonally, {}" if name == "g_storm_armr" else "one single royal crown standing alone, open ring, {}, three quarter view" if kind == "head" and has(words, "crown") and not has(words, "helmet") else "one single giant war club lying diagonally, {}, thick heavy end up" if kind == "hammer" and has(words, "club") else VIEW[kind]
    return view.format(words), ITEM, ITEM_NO + ", " + ALSO_NO.get(kind, "blur"), pic, sk[1] if sk else 0


def paint(group, name):
    out = os.path.join(OUT, group, name + ".png"); p, style, no, pic, dn = job(group, name); seed = zlib.crc32(name.encode()) % 100000 + int(os.environ.get("SEED", "0")) * 977
    if os.environ.get("FROM"): pic = Image.open(os.path.join(OUT, "item", os.environ["FROM"] + ".png")).convert("RGB"); dn = float(os.environ.get("DN", .7))      # from one that turned out well
    if pic is not None: sdxl.i2i(pic, out, p, seed=seed, denoise=float(os.environ.get("DN", dn)), neg=no, style=style)
    else: sdxl.t2i(out, p, seed=seed, w=SIDE, h=SIDE, neg=no, style=style)


REL = {r["id"]: r for r in relics()}
ALL = {"item": list(ITEMS), "armor": list(ARMOR), "skill": list(ABILITIES), "blow": list(BLOWS), "rune": [f"{a}_{k}" for a in RUNES for k in range(3)], "tree": list(PASSIVES)}
if __name__ == "__main__":
    todo = []
    for a in sys.argv[1:] or list(ALL):
        g, _, n = a.partition(":")
        todo += [(g, n)] if n else [(g, n) for n in ALL[g] if not os.path.exists(os.path.join(OUT, g, n + ".png"))]
    for g, n in todo: t = time.time(); paint(g, n); print(g, n, round(time.time() - t, 1), flush=True)
    for g in {g for g, _ in todo} & {"item", "armor"}:      # after all the painting: changing models takes longer than the work
        for n in ALL[g]:
            p, c = (os.path.join(OUT, g, n + e) for e in (".png", "_cut.png"))
            if os.path.exists(p) and (not os.path.exists(c) or os.path.getmtime(c) < os.path.getmtime(p)): sdxl.cut_file(p, c)
    print("done", flush=True)
