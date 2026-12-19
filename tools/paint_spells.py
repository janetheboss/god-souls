"""Floor 1 spell sprites, pixel-painted at low resolution and scaled up nearest-neighbour to match the enemy sprites.

Sets (art/fx/spells/):
  <set>_bolt_<0-3>  a projectile, pointing +x (the game rotates it along its flight)
  <set>_mark        the ground warning, hit circle at MARK_R of the half canvas
  <set>_blast_<0-3> the strike itself, same scale as the mark
Run: python tools/paint_spells.py
"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "fx", "spells")
UP = 4                 # low-res pixel -> final pixels
MARK_R = 1.0 / 1.3     # the game draws marks/blasts at radius*2.6: hit circle = 1/1.3 of the half canvas
INK = (16, 8, 14, 255)

CINDER = [(70, 12, 10), (170, 34, 18), (240, 96, 26), (255, 176, 60), (255, 236, 170)]
SOUL = [(34, 10, 70), (86, 40, 170), (138, 92, 240), (196, 170, 255), (244, 238, 255)]
EMBER = [(80, 22, 10), (200, 70, 20), (255, 130, 36), (255, 204, 100), (255, 246, 210)]
IRON = [(26, 26, 36), (52, 54, 70), (92, 96, 120), (146, 152, 178), (204, 208, 226)]
MAGMA = [(40, 18, 14), (74, 40, 30), (190, 46, 14), (255, 120, 24), (255, 226, 120)]


def c(rgb, a=255):
    return tuple(rgb) + (a,)


def outline(im, col=INK):
    """1 low-res pixel ink outline round everything opaque (pixel-art edge)."""
    a = np.array(im)[:, :, 3] > 40
    d = a.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        d |= np.roll(np.roll(a, dx, 1), dy, 0)
    ring = d & ~a
    arr = np.array(im)
    arr[ring] = col
    return Image.fromarray(arr)


def finish(im, glow=None):
    im = outline(im)
    big = im.resize((im.width * UP, im.height * UP), Image.NEAREST)
    if glow:   # soft light round the hot parts, under the pixels
        g = Image.new("RGBA", big.size, c(glow, 0))
        a = big.split()[3].filter(ImageFilter.GaussianBlur(UP * 3)).point(lambda v: int(v * 0.55))
        g.putalpha(a)
        g.alpha_composite(big)
        big = g
    return big


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))


def ell(d, cx, cy, rx, ry, col):
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=col)


# --- bolts (64 px low-res, the hit point at the centre, flying +x) ------------------------------------------
def cinder_bolt(f):
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rnd = random.Random(f)
    for layer, (w, col) in enumerate([(9, CINDER[1]), (7, CINDER[2]), (5, CINDER[3]), (3, CINDER[4])]):
        pts = [(38 + w * 0.7, 32)]
        for i in range(9):   # flame tongue licking back, wavering per frame
            t = i / 8
            x = 38 - t * (26 - layer * 4)
            y = 32 + math.sin(t * 5 + f * 1.6) * 3 * t
            pts.append((x, y - w * (1 - t) * 0.9))
        pts.append((38 - (28 - layer * 4), 32 + math.sin(5 + f * 1.6) * 3))
        for i in range(8, -1, -1):
            t = i / 8
            x = 38 - t * (26 - layer * 4)
            y = 32 + math.sin(t * 5 + f * 1.6) * 3 * t
            pts.append((x, y + w * (1 - t) * 0.9))
        d.polygon(pts, fill=c(col))
    ell(d, 38, 32, 4, 4, c(CINDER[4]))
    for i in range(4):   # sparks thrown off behind
        x = rnd.randint(4, 22); y = 32 + rnd.randint(-7, 7)
        d.point((x, y), fill=c(CINDER[3 if i % 2 else 2]))
    return finish(im, CINDER[2])


def seal_bolt(f):
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for i in range(4):   # ember trail
        ell(d, 30 - i * 5, 32, 4 - i * 0.8, 4 - i * 0.8, c(EMBER[1 + (i < 2)], 230 - i * 40))
    ell(d, 34, 32, 7, 7, c(IRON[1])); ell(d, 34, 32, 6, 6, c(IRON[2]))
    ell(d, 34, 32, 4, 4, c(EMBER[2]))
    a = f * math.pi / 8   # the seal cross spins
    for k in range(2):
        aa = a + k * math.pi / 2
        dx, dy = math.cos(aa) * 4, math.sin(aa) * 4
        d.line((34 - dx, 32 - dy, 34 + dx, 32 + dy), fill=c(EMBER[4]), width=1)
    d.point((34, 32), fill=c(EMBER[4]))
    for k in range(4):   # rivets on the rim
        aa = a + k * math.pi / 2 + math.pi / 4
        d.point((round(34 + math.cos(aa) * 6), round(32 + math.sin(aa) * 6)), fill=c(IRON[4]))
    return finish(im, EMBER[2])


def bar_bolt(f):
    """A portcullis spike falling point first: iron shaft, crossbands, red-hot tip."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rnd = random.Random(10 + f)
    for i in range(5):   # sparks streaming off the back
        d.point((rnd.randint(0, 8), 32 + rnd.randint(-3, 3)), fill=c(EMBER[2 + i % 2]))
    d.rectangle((6, 29, 50, 35), fill=c(IRON[2]))
    d.line((6, 30, 50, 30), fill=c(IRON[3])); d.line((6, 35, 50, 35), fill=c(IRON[1]))
    for x in (14, 28, 42):   # cross bands with rivets
        d.rectangle((x, 27, x + 2, 37), fill=c(IRON[1])); d.point((x + 1, 28), fill=c(IRON[4])); d.point((x + 1, 36), fill=c(IRON[4]))
    d.polygon([(50, 27), (62, 32), (50, 37)], fill=c(EMBER[1 + (f % 2)]))
    d.polygon([(52, 30), (60, 32), (52, 34)], fill=c(EMBER[3 + (f % 2)]))
    return finish(im, EMBER[1])


# --- marks and blasts (96 px low-res; hit circle radius R) ---------------------------------------------------
S = 96; C0 = S / 2; R = C0 * MARK_R


def ring(d, r, w, col, n=72, gaps=0, phase=0.0):
    for i in range(n):
        if gaps and (i * gaps // n) % 2 == 1 and False:
            continue
        a = i / n * math.tau + phase
        ell(d, C0 + math.cos(a) * r, C0 + math.sin(a) * r * 0.62, w, w * 0.8, col)   # floor plane: squashed


def seal_mark():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    ring(d, R, 1.6, c(EMBER[2]))
    ring(d, R - 5, 0.8, c(EMBER[1], 220))
    for k in range(8):   # notches like a lock's wards
        a = k / 8 * math.tau
        x, y = C0 + math.cos(a) * R, C0 + math.sin(a) * R * 0.62
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=c(EMBER[4]))
    # keyhole in the middle
    ell(d, C0, C0 - 3, 4, 3, c(EMBER[3])); d.polygon([(C0 - 2, C0 - 1), (C0 + 2, C0 - 1), (C0 + 4, C0 + 6), (C0 - 4, C0 + 6)], fill=c(EMBER[3]))
    ell(d, C0, C0 - 3, 2, 1.5, c(EMBER[0])); d.line((C0, C0 - 2, C0, C0 + 4), fill=c(EMBER[0]))
    return finish(im, EMBER[2])


def seal_blast(f):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rnd = random.Random(20)
    k = (f + 1) / 4
    ell(d, C0, C0, R * 0.9 * (1 - k * 0.5), R * 0.55 * (1 - k * 0.5), c(EMBER[3 - (f > 1)], 255 - f * 40))   # the impact flash
    ring(d, R * (0.55 + 0.45 * k), 2.6 - f * 0.4, c(EMBER[2 + (f < 2)]))   # shockwave
    ring(d, R * (0.4 + 0.45 * k), 1.0, c(EMBER[1], 200))
    for i in range(10):   # iron shards flung out and up
        a = rnd.uniform(0, math.tau); dist = R * (0.3 + 0.7 * k) * rnd.uniform(0.6, 1.0)
        x = C0 + math.cos(a) * dist; y = C0 + math.sin(a) * dist * 0.62 - (1 - (k - 0.5) ** 2 * 4) * 10
        d.polygon([(x, y - 2), (x + 2, y), (x, y + 2), (x - 1, y)], fill=c(IRON[3 if i % 2 else 2]))
    if f < 2:
        ell(d, C0, C0, 5 - f * 2, 4 - f * 2, c(EMBER[4]))
    return finish(im, EMBER[2])


def soul_mark():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for i in range(14):   # a ring of wisp dashes
        a = i / 14 * math.tau
        for j in range(3):
            aa = a + j * 0.05
            ell(d, C0 + math.cos(aa) * R, C0 + math.sin(aa) * R * 0.62, 1.4 - j * 0.3, 1.2 - j * 0.3, c(SOUL[3 - j]))
    ring(d, R - 6, 0.7, c(SOUL[1], 200))
    # a skull glyph
    ell(d, C0, C0 - 2, 6, 5, c(SOUL[3])); d.rectangle((C0 - 3, C0 + 2, C0 + 3, C0 + 5), fill=c(SOUL[3]))
    ell(d, C0 - 2.5, C0 - 2, 1.5, 1.5, c(SOUL[0])); ell(d, C0 + 2.5, C0 - 2, 1.5, 1.5, c(SOUL[0]))
    d.line((C0 - 1, C0 + 4, C0 - 1, C0 + 5), fill=c(SOUL[0])); d.line((C0 + 1, C0 + 4, C0 + 1, C0 + 5), fill=c(SOUL[0]))
    return finish(im, SOUL[2])


def soul_blast(f):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rnd = random.Random(30)
    k = (f + 1) / 4
    ell(d, C0, C0, R * (0.6 + 0.4 * k), R * 0.62 * (0.6 + 0.4 * k), c(SOUL[1], 200 - f * 30))
    for i in range(9):   # soul flames rising out of the ground
        a = i / 9 * math.tau + 0.3; dist = R * rnd.uniform(0.15, 0.85)
        x = C0 + math.cos(a) * dist; y = C0 + math.sin(a) * dist * 0.62
        h = (16 + rnd.uniform(0, 12)) * (1.0 if f < 2 else 1.4 - f * 0.25) * (0.6 + 0.4 * min(1, k * 2))
        w = 3.5 - f * 0.5
        for layer, col in enumerate([SOUL[2], SOUL[3], SOUL[4]]):
            ww = w * (1 - layer * 0.3); hh = h * (1 - layer * 0.3)
            d.polygon([(x - ww, y), (x + ww, y), (x + math.sin(f + i) * 2, y - hh)], fill=c(col))
    if f < 2:
        ell(d, C0, C0, 6, 4, c(SOUL[4]))
    return finish(im, SOUL[2])


def magma_mark():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rnd = random.Random(40)
    ell(d, C0, C0, R * 0.8, R * 0.5, c(MAGMA[1], 200))
    for i in range(8):   # glowing cracks running out of a vent
        a = i / 8 * math.tau + rnd.uniform(-0.2, 0.2)
        x, y = C0, C0
        for s in range(5):
            a += rnd.uniform(-0.4, 0.4)
            nx = x + math.cos(a) * R * 0.2; ny = y + math.sin(a) * R * 0.2 * 0.62
            d.line((x, y, nx, ny), fill=c(MAGMA[3 if s < 3 else 2]), width=1)
            x, y = nx, ny
    ring(d, R, 1.2, c(MAGMA[3]))
    ell(d, C0, C0, 4, 3, c(MAGMA[4]))
    return finish(im, MAGMA[3])


def magma_blast(f):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rnd = random.Random(50)
    k = (f + 1) / 4
    ell(d, C0, C0, R * 0.95, R * 0.6, c(MAGMA[2], 230 - f * 30))
    ell(d, C0, C0, R * 0.6 * (1 - k * 0.4), R * 0.38 * (1 - k * 0.4), c(MAGMA[3]))
    h = 30 * (1 - abs(k - 0.5) * 1.4)   # the geyser rises and falls back
    d.polygon([(C0 - 7, C0), (C0 + 7, C0), (C0 + 4, C0 - h), (C0 - 4, C0 - h)], fill=c(MAGMA[3]))
    d.polygon([(C0 - 3, C0), (C0 + 3, C0), (C0 + 1, C0 - h * 0.9), (C0 - 1, C0 - h * 0.9)], fill=c(MAGMA[4]))
    ell(d, C0, C0 - h, 6, 4, c(MAGMA[3]))
    for i in range(12):   # lava blobs and rock
        a = rnd.uniform(0, math.tau); dist = R * k * rnd.uniform(0.4, 1.0)
        x = C0 + math.cos(a) * dist; y = C0 + math.sin(a) * dist * 0.62 - rnd.uniform(4, 18) * (1 - k * 0.6)
        ell(d, x, y, 1.5, 1.5, c(MAGMA[0] if i % 3 == 0 else MAGMA[3 + (i % 2)]))
    return finish(im, MAGMA[3])


def chain_ring(d, r, phase, col_a, col_b):
    n = 22
    for i in range(n):   # alternating flat and edge-on links
        a = i / n * math.tau + phase
        x, y = C0 + math.cos(a) * r, C0 + math.sin(a) * r * 0.62
        if i % 2:
            ell(d, x, y, 2.2, 1.6, col_a); ell(d, x, y, 1.0, 0.6, (0, 0, 0, 0))
        else:
            ell(d, x, y, 1.2, 1.2, col_b)


def chain_mark():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    chain_ring(d, R, 0.0, c(IRON[3]), c(IRON[2]))
    ring(d, R - 4, 0.7, c(EMBER[1], 220))
    x, y = C0, C0 + R * 0.62   # a padlock where the chain closes
    d.arc((x - 3, y - 7, x + 3, y - 1), 180, 360, fill=c(IRON[3]), width=1)
    d.rectangle((x - 4, y - 4, x + 4, y + 2), fill=c(IRON[2])); d.point((x, y - 2), fill=c(EMBER[3])); d.point((x, y - 1), fill=c(EMBER[3]))
    ell(d, C0, C0, 3, 2, c(EMBER[2]))
    return finish(im, EMBER[1])


def chain_blast(f):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    k = (f + 1) / 4
    ell(d, C0, C0, R * 0.8, R * 0.5, c(EMBER[1], 190 - f * 30))
    for i in range(7):   # chains whip up out of the floor
        a = i / 7 * math.tau + 0.2
        bx, by = C0 + math.cos(a) * R * 0.55, C0 + math.sin(a) * R * 0.55 * 0.62
        h = 26 * min(1.0, k * 1.8) * (1.0 if f < 3 else 0.7)
        for s in range(6):
            t = s / 5
            x = bx + math.sin(t * 3 + i) * 3; y = by - t * h
            if s % 2:
                ell(d, x, y, 1.6, 2.2, c(IRON[3])); d.point((round(x), round(y)), fill=(0, 0, 0, 0))
            else:
                ell(d, x, y, 1.1, 1.1, c(IRON[2]))
        ell(d, bx, by - h, 1.5, 1.5, c(EMBER[3]))
    ring(d, R * (0.5 + 0.5 * k), 1.3, c(EMBER[2]))
    return finish(im, EMBER[2])


SETS = {
    "cinder": {"bolt": cinder_bolt},
    "seal": {"bolt": seal_bolt, "mark": seal_mark, "blast": seal_blast},
    "bar": {"bolt": bar_bolt},
    "soul": {"mark": soul_mark, "blast": soul_blast},
    "magma": {"mark": magma_mark, "blast": magma_blast},
    "chain": {"mark": chain_mark, "blast": chain_blast},
}


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for name, parts in SETS.items():
        for part, fn in parts.items():
            if part == "mark":
                im = fn(); save(im, f"{name}_mark"); n += 1
                assert im.size == (S * UP, S * UP)
            else:
                for f in range(4):
                    im = fn(f); save(im, f"{name}_{part}_{f}"); n += 1
                    a = np.array(im)[:, :, 3]
                    assert a.max() > 200, (name, part, f)   # something was painted
                    assert a[0, :].max() < 80 and a[-1, :].max() < 80, (name, part, f, "touches the canvas edge")
    print("ok", n, "sprites")


if __name__ == "__main__":
    main()
