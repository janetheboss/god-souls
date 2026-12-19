"""The hero's weapons, painted as one set in his own palette and pixel size (one sprite pixel = one hero-sheet pixel).

Navy steel with a light rim along the top edges, crimson wraps and gems, a 1 px ink outline, no gold: the same look as
his armour, scarf and cape. Each sprite lies flat with its business end on the right (the bow stands upright) and the
hand on ANCHORS[id]["grip"]; player.gd draws them in his hands from the rig (tools/rig_spear.py).

Writes art/hero/<id>/held.png for sword, hammer, daggers, claws and bow (spear: make_spear_held.py, gun: make_gun_held.py),
then the altar pictures art/ui/pick_<id>.png for all seven from those sprites. The first time, the previous altar
pictures are copied to art/ui/pick_orig/ (kept, never overwritten).
Run: python tools/paint_weapons.py
"""
import os
import shutil

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

from make_spear_held import CRIM, INK, NAVY

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERO = os.path.join(ROOT, "art", "hero")
UI = os.path.join(ROOT, "art", "ui")
IDS = ["sword", "spear", "hammer", "bow", "gun", "daggers", "claws"]

# hand position (and string tips for the bow) in each sprite's pixels; player.gd mirrors these
ANCHORS = {
    "sword": {"grip": (30, 30)},
    "hammer": {"grip": (104, 54)},
    "daggers": {"grip": (18, 17)},
    "claws": {"grip": (28, 22)},
    "bow": {"grip": (34, 60), "top": (12, 6), "bot": (12, 114)},
}


class Sprite:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts, c):
        self.d.polygon([tuple(map(float, p)) for p in pts], fill=(*c, 255))

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=(*c, 255))

    def line(self, pts, c, w=1):
        self.d.line([tuple(map(float, p)) for p in pts], fill=(*c, 255), width=w)

    def px(self, x, y, c):
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.im.putpixel((int(x), int(y)), (*c, 255))

    def finish(self):
        """Light rim on top edges (like the hero's armour), a shade on bottom edges, then a 1 px ink outline."""
        a = np.array(self.im)
        solid = a[..., 3] > 0
        ink = solid & (np.abs(a[..., :3].astype(int) - np.array(INK)).sum(-1) < 6)
        body = solid & ~ink
        up = np.zeros_like(body)
        up[1:] = ~solid[:-1]
        up[0] = True
        down = np.zeros_like(body)
        down[:-1] = ~solid[1:]
        steps = {tuple(NAVY[i]): NAVY[min(i + 2, 6)] for i in range(7)}
        steps.update({tuple(CRIM[i]): CRIM[min(i + 1, 3)] for i in range(4)})
        darker = {tuple(NAVY[i]): NAVY[max(i - 1, 0)] for i in range(7)}
        darker.update({tuple(CRIM[i]): CRIM[max(i - 1, 0)] for i in range(4)})
        out = a.copy()
        for y, x in zip(*np.nonzero(body & up)):
            out[y, x, :3] = steps.get(tuple(a[y, x, :3]), a[y, x, :3])
        for y, x in zip(*np.nonzero(body & down & ~up)):
            out[y, x, :3] = darker.get(tuple(a[y, x, :3]), a[y, x, :3])
        ring = ndi.binary_dilation(solid, structure=np.ones((3, 3))) & ~solid
        out[ring] = (*INK, 255)
        return Image.fromarray(out)


def sword():
    s = Sprite(236, 60)
    A = 30
    s.poly([(1, A), (8, A - 7), (15, A), (8, A + 7)], NAVY[3])                     # pommel
    s.poly([(5, A), (8, A - 3), (11, A), (8, A + 3)], CRIM[3])                      # pommel gem
    for x in range(14, 46):                                                         # crimson-wrapped grip
        s.line([(x, A - 4), (x, A + 4)], CRIM[2] if (x // 3) % 2 else CRIM[1])
    for sg in (-1, 1):                                                              # horned guard, the horns sweep forward
        s.poly([(44, A + sg * 4), (48, A + sg * 14), (56, A + sg * 24), (66, A + sg * 28), (58, A + sg * 20), (54, A + sg * 9), (54, A + sg * 3)], NAVY[2])
    s.poly([(44, A - 6), (54, A - 6), (57, A), (54, A + 6), (44, A + 6)], NAVY[4])
    s.poly([(47, A), (50, A - 3), (53, A), (50, A + 3)], CRIM[3])                   # guard gem
    spine = [(56, A - 10), (70, A - 11), (150, A - 10), (186, A - 11), (210, A - 8), (235, A)]   # swells before a clipped point
    edge = [(214, A + 5), (186, A + 10), (150, A + 9), (70, A + 10), (56, A + 10)]
    s.poly(spine + edge, NAVY[3])
    s.poly(spine + [(235, A), (56, A)], NAVY[4])                                    # upper bevel, lighter
    for x in (74, 86, 98):                                                          # notches in the spine
        s.poly([(x, A - 12), (x + 6, A - 12), (x + 3, A - 7)], INK)
    s.line([(62, A + 1), (176, A + 1)], CRIM[1], 3)                                 # crimson fuller
    for x in range(70, 170, 16):                                                    # glowing runes in it
        s.line([(x, A - 1), (x + 3, A + 3), (x + 6, A)], CRIM[3])
    return s.finish()

def spear():
    return Image.open(os.path.join(HERO, "spear", "held.png"))


def hammer():
    H0 = 278                                                                        # long war-maul: the head starts here, so it lands where the slam hits
    s = Sprite(H0 + 48, 108)
    A = 54
    s.poly([(0, A), (9, A - 5), (9, A + 5)], NAVY[4])                                # butt spike
    s.rect(8, A - 4, H0 + 4, A + 4, NAVY[1])                                        # haft
    for x0, x1 in ((60, 112), (130, 150), (H0 - 50, H0 - 40)):                      # wraps where the hands go, a band below the head
        for x in range(x0, x1):
            s.line([(x, A - 5), (x, A + 5)], CRIM[2] if (x // 3) % 2 else CRIM[1])
    s.rect(H0 - 10, A - 9, H0 + 4, A + 9, NAVY[3])                                  # collar
    for sg in (-1, 1):                                                              # head: an angled block, crowned with spikes
        s.poly([(H0, A + sg * 6), (H0, A + sg * 36), (H0 + 8, A + sg * 44), (H0 + 40, A + sg * 44), (H0 + 47, A + sg * 34), (H0 + 47, A + sg * 6)], NAVY[2])
        s.poly([(H0 + 8, A + sg * 44), (H0 + 13, A + sg * 53), (H0 + 18, A + sg * 44)], NAVY[4])
        s.poly([(H0 + 28, A + sg * 44), (H0 + 35, A + sg * 53), (H0 + 40, A + sg * 44)], NAVY[4])
        s.rect(H0 + 3, A + sg * 26 - 2, H0 + 44, A + sg * 26 + 2, NAVY[4])           # riveted bands
        for x in (8, 24, 38):
            s.px(H0 + x, A + sg * 26, CRIM[3])
    s.rect(H0, A - 7, H0 + 48, A + 7, NAVY[2])
    s.poly([(H0 + 12, A), (H0 + 23, A - 14), (H0 + 34, A), (H0 + 23, A + 14)], CRIM[1])   # the eye rune
    s.poly([(H0 + 17, A), (H0 + 23, A - 8), (H0 + 29, A), (H0 + 23, A + 8)], CRIM[3])
    s.poly([(H0, A - 14), (H0 - 22, A - 4), (H0 - 22, A + 4), (H0, A + 14)], NAVY[3])     # back spike
    return s.finish()


def daggers():
    s = Sprite(122, 34)
    A = 17
    s.poly([(0, A), (5, A - 4), (10, A), (5, A + 4)], NAVY[3])                       # pommel ring
    for x in range(8, 30):
        s.line([(x, A - 3), (x, A + 3)], CRIM[2] if (x // 3) % 2 else CRIM[1])
    s.poly([(29, A - 11), (36, A - 7), (36, A + 7), (29, A + 11), (32, A)], NAVY[2])   # guard
    s.poly([(36, A - 6), (96, A - 5), (121, A - 1), (104, A + 3), (36, A + 6)], NAVY[3])   # long blade, curved edge below
    s.poly([(36, A - 6), (96, A - 5), (121, A - 1), (36, A - 1)], NAVY[5])
    s.line([(42, A), (86, A)], CRIM[2])
    return s.finish()


def claws():
    s = Sprite(132, 44)
    A = 22
    s.poly([(0, A - 11), (20, A - 12), (24, A - 9), (24, A + 9), (20, A + 12), (0, A + 11)], NAVY[1])   # forearm bracer
    s.rect(6, A - 11, 11, A + 12, CRIM[2])                                           # crimson band
    s.poly([(22, A - 10), (30, A - 13), (34, A), (30, A + 13), (22, A + 10)], NAVY[3])   # back of the hand
    for dy in (-10, 0, 10):                                                          # three knuckle plates, one per blade
        s.poly([(31, A + dy - 4), (38, A + dy - 5), (41, A + dy), (38, A + dy + 5), (31, A + dy + 4)], NAVY[4])
        s.rect(34, A + dy - 1, 38, A + dy + 2, CRIM[3])
        top = [(40 + 90 * u, A + dy - 3 + (7 + dy * 0.3) * u * u) for u in (t / 12 for t in range(13))]
        bot = [(x, y + 6 * (1 - (x - 40) / 92) ** 0.8) for x, y in reversed(top)]
        s.poly(top + bot, NAVY[3])
        s.line(top[1:8], NAVY[5])                                                    # bright cutting edge
    return s.finish()


def bow():
    s = Sprite(48, 121)
    gx, gy = ANCHORS["bow"]["grip"]
    top, bot = ANCHORS["bow"]["top"], ANCHORS["bow"]["bot"]
    pts = []
    for i in range(41):
        u = i / 40
        y = top[1] + (bot[1] - top[1]) * u
        depth = (gx - top[0]) * np.sin(np.pi * u) ** 0.8
        curl = -4 * max(0.0, abs(u - 0.5) - 0.38) / 0.12                            # recurved tips flick back
        pts.append((top[0] + depth + curl, y))
    for w, c in ((7, NAVY[2]), (3, NAVY[4])):
        s.line(pts, c, w)
    s.line(pts[8:15], CRIM[2], 3)                                                    # crimson inlay on both limbs
    s.line(pts[26:33], CRIM[2], 3)
    s.rect(gx - 4, gy - 9, gx + 4, gy + 9, CRIM[2])                                  # grip wrap
    s.rect(gx - 4, gy - 2, gx + 4, gy + 2, CRIM[3])
    for p, sgn in ((top, -1), (bot, 1)):                                             # horned tips
        s.poly([(p[0] - 1, p[1]), (p[0] + 5, p[1] + sgn * 3), (p[0] - 4, p[1] - sgn * 5)], NAVY[5])
    return s.finish()


def gun():
    return Image.open(os.path.join(HERO, "gun", "held.png"))


PAINT = {"sword": sword, "spear": spear, "hammer": hammer, "bow": bow, "gun": gun, "daggers": daggers, "claws": claws}


def altar_picture(w, im):
    """Altar picture: the sprite trimmed at its own pixel size (the altar scales it by a whole number). Long blades and
    hafts tilt up 35 degrees, point up-right, to fill the frame; the daggers come as a crossed pair, as he carries two."""
    im = im.crop(im.getbbox())
    if w in ("sword", "spear", "hammer", "daggers", "claws"):
        im = im.rotate(35, resample=Image.NEAREST, expand=True)
        im = im.crop(im.getbbox())
    if w == "daggers":
        pair = im.transpose(Image.FLIP_LEFT_RIGHT)   # same box: the blades cross in the middle
        pair.alpha_composite(im)
        im = pair
    return im


def run():
    orig = os.path.join(UI, "pick_orig")
    if not os.path.isdir(orig):
        os.makedirs(orig)
        for w in IDS + ["whip"]:
            src = os.path.join(UI, f"pick_{w}.png")
            if os.path.exists(src):
                shutil.copy2(src, os.path.join(orig, f"pick_{w}.png"))
    out = {}
    for w in IDS:
        im = PAINT[w]()
        if w in ANCHORS:
            os.makedirs(os.path.join(HERO, w), exist_ok=True)
            im.save(os.path.join(HERO, w, "held.png"))
        altar_picture(w, im).save(os.path.join(UI, f"pick_{w}.png"))
        out[w] = im
    return out


if __name__ == "__main__":
    out = run()
    for w, im in out.items():
        a = np.array(im)
        rgb = a[..., :3][a[..., 3] > 0].astype(int)
        assert not ((rgb[:, 0] > 200) & (rgb[:, 1] > 150) & (rgb[:, 2] < 120)).any(), f"{w}: gold - the hero has none"
        if w in ANCHORS:
            gx, gy = ANCHORS[w]["grip"]
            assert a[gy, gx, 3] > 0, f"{w}: grip must be on the sprite"
    assert os.path.exists(os.path.join(UI, "pick_orig", "pick_sword.png")), "old altar pictures kept"
    print("ok", {w: im.size for w, im in out.items()})
