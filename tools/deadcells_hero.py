"""Dead Cells-style pass over the hero's frames (his own sheet art, so the design and every animation stay his). Dead Cells renders
3D models to low-res pixel sprites with normal-map lighting; this approximates that look on 2D art:
  - pixels: the frame is reduced to a pixel grid (BLOCK source px per art pixel, ~130 art px for the hero's height),
  - volumetric light: a pseudo normal map from the silhouette's distance field plus the art's own luminance, lit from the upper
    left/front and banded into 3 cel steps, with deep shadows,
  - a cool rim light on the far edge, saturated colour, a small palette (no dithering),
  - a selective outline: each edge pixel outlined in a darkened version of its own colour, not flat black.
Works in place on art/hero/sheet and art/hero/<weapon>; run it right after the extract_* scripts and gen_death.py.
Usage: python tools/deadcells_hero.py [file.png ...]   (no args: all hero frames)"""
import glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
BLOCK = 4
LIGHT = np.array([-0.55, -0.65, 0.52])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
RIM = np.array([120.0, 205.0, 255.0])


def style(im, block=BLOCK, colors=48, keep=0.5, outline=True):
    im = im.convert("RGBA")
    w, h = im.size
    sw, sh = max(1, round(w / block)), max(1, round(h / block))
    a = np.array(im.resize((sw, sh), Image.BOX)).astype(float)
    rgb, solid = a[..., :3], a[..., 3] > 110
    if not solid.any():
        return im
    # pseudo normal map: rounded silhouette (distance field) + the painting's own value as relief
    dist = ndi.distance_transform_edt(solid)
    height = np.sqrt(np.clip(dist, 0, 6) / 6.0) + 0.35 * rgb.mean(-1) / 255.0
    height = ndi.gaussian_filter(height, 0.8)
    gy, gx = np.gradient(height)
    n = np.dstack([-gx * 3.0, -gy * 3.0, np.ones_like(gx)])
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    diff = np.clip((n * LIGHT).sum(-1), 0, 1)
    band = np.where(diff > 0.78, 1.25, np.where(diff > 0.5, 1.0, 0.7))   # 3 cel steps, deep shadow
    g = rgb.mean(-1, keepdims=True)
    vivid = g + (rgb - g) * 1.35
    col = vivid * (band[..., None] * (1 - keep) + keep * (0.85 + 0.3 * diff[..., None]))   # keep part of the painting's own shading/detail
    # cool rim light on the edge turned away from the key light
    edge = solid & ~ndi.binary_erosion(solid)
    away = np.clip(n[..., 0] * 0.9 + n[..., 1] * 0.2, 0, 1)
    k = (edge * np.clip(away * 1.6, 0, 1))[..., None] * 0.55
    col = col * (1 - k) + RIM * k
    col = np.clip(col, 0, 255).astype(np.uint8)
    q = np.array(Image.fromarray(col).quantize(colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")).astype(float)
    out = np.zeros((sh, sw, 4), np.uint8)
    out[..., :3] = q
    out[..., 3] = np.where(solid, 255, 0)
    # selective outline: darkened neighbour colour, not black
    ring = (ndi.binary_dilation(solid) & ~solid) if outline else np.zeros_like(solid)
    nb = np.dstack([ndi.maximum_filter(np.where(solid, q[..., c], 0), size=3) for c in range(3)])
    out[ring, :3] = (nb[ring] * 0.28 + np.array([12, 6, 14]) * 0.72).astype(np.uint8)
    out[ring, 3] = 255
    big = Image.fromarray(out, "RGBA").resize((sw * block, sh * block), Image.NEAREST)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    canvas.alpha_composite(big.crop((0, 0, min(w, big.width), min(h, big.height))))
    return canvas


## Source px per art pixel per frame set, so the hero is ~130 art pixels tall in every set (the sets were drawn at different
## scales: Player draws idle/walk/death with ref 270 px, the run with 300, each weapon's attacks with ATTACKS[w].ref ~93-140).
BLOCKS = {"idle": 2, "walk": 2, "dead": 2, "run": 3, "sword": 1, "hammer": 1,
          "spear": 1, "bow": 1, "gun": 1, "daggers": 1, "claws": 1}   # these sheets are already small and noisy: light and palette only


def block_for(path):
    d = os.path.basename(os.path.dirname(path))
    return BLOCKS[os.path.basename(path).split("_")[0]] if d == "sheet" else BLOCKS[d]


def clean_edges(im, passes=2, dark=46):
    """Peel near-black pixels off the silhouette's outer edge (leftover sheet background), a pass at a time."""
    a = np.array(im.convert("RGBA"))
    for _ in range(passes):
        solid = a[..., 3] > 0
        edge = solid & ~ndi.binary_erosion(solid)
        kill = edge & (a[..., :3].max(-1) < dark)
        if not kill.any():
            break
        a[kill] = 0
    return Image.fromarray(a, "RGBA")


## Stray-bit removal for attack frames: sheet divider bars, ground lines, and pieces of neighbouring poses that the slot cut left
## hanging on the hero (recognised by the straight side where the slot boundary clipped them).
def _run(col):
    best = cur = 0
    for v in col:
        cur = cur + 1 if v else 0
        best = max(best, cur)
    return best

def _clipped(m, run=12):
    """A piece with a long straight vertical side: a neighbouring pose cut off at its slot boundary on the sheet."""
    return max(_run(m[:, 0]), _run(m[:, -1])) >= run

def _lines(solid, rgb):
    """Sheet panel dividers (straight vertical strokes <=3 px wide) and ground lines (flat strokes in the bottom tenth)."""
    out = np.zeros_like(solid)
    h = solid.shape[0]
    for axis, gap, maxw in ((1, 3, 3), (1, 6, 9), (0, 3, 3)):
        thin = solid & ~np.roll(solid, gap, axis) & ~np.roll(solid, -gap, axis)
        lab, n = ndi.label(thin, np.ones((3, 3)))
        for i, sl in enumerate(ndi.find_objects(lab), 1):
            ln = (sl[0] if axis == 1 else sl[1]).stop - (sl[0] if axis == 1 else sl[1]).start
            wd = (sl[1] if axis == 1 else sl[0]).stop - (sl[1] if axis == 1 else sl[0]).start
            if rgb[sl][lab[sl] == i].mean() > 110:   # bright: an effect spike, not a dark sheet line
                continue
            if axis == 1 and ln >= 30 and wd <= maxw or axis == 0 and ln >= 40 and wd <= 3 and sl[0].start >= 0.9 * h:
                out[sl] |= lab[sl] == i
    return ndi.binary_dilation(out, iterations=1) & solid

def drop_strays(im, big=0.25, crumb=0.004, necks=(2, 4)):
    a = np.array(im.convert("RGBA"))
    solid = a[..., 3] > 0
    if not solid.any(): return im
    solid &= ~_lines(solid, a[..., :3].astype(float))
    # neighbouring poses' pieces hang on the hero by thin necks: split at 4 px then 8 px necks and cut away pieces with a straight
    # slot-boundary side (big effects are never cut)
    for r in necks:
        core = ndi.binary_opening(solid, iterations=r)
        lab, n = ndi.label(core, np.ones((3, 3)))
        if n < 2: continue
        sizes = ndi.sum(core, lab, range(1, n + 1))
        main = 1 + int(np.argmax(sizes))
        guard = ndi.binary_dilation(lab == main, iterations=r)
        for i, sl in enumerate(ndi.find_objects(lab), 1):
            m = lab[sl] == i
            if i != main and sizes[i - 1] < big * sizes[main - 1] and _clipped(m):
                piece = np.zeros_like(solid); piece[sl] = m
                solid &= ~(ndi.binary_dilation(piece, iterations=r + 1) & ~guard)
    lab, n = ndi.label(solid, np.ones((3, 3)))   # crumbs left floating on their own
    if n > 1:
        sizes = ndi.sum(solid, lab, range(1, n + 1))
        solid &= np.concatenate([[False], sizes >= crumb * sizes.sum()])[lab]
    a[~solid] = 0
    return Image.fromarray(a, "RGBA")

SAFE = {"hammer/basic_03"}   # its hammer head is clipped by the slot boundary itself: only split at thin necks there


def strays_for(path):
    d = os.path.basename(os.path.dirname(path))
    key = d + "/" + os.path.basename(path)[:-4]
    return (2,) if key in SAFE else (2, 4)


def frames():
    out = []
    for d in ["sheet", "sword", "spear", "hammer", "bow", "gun", "daggers", "claws"]:
        out += sorted(glob.glob(os.path.join(ROOT, "art", "hero", d, "*.png")))
    return out


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "strays":   # only the stray-bit pass, on the current attack frames
        fs = [f for f in frames() if os.path.basename(os.path.dirname(f)) != "sheet"]
        for f in fs:
            for _ in range(5):
                try:
                    drop_strays(Image.open(f), necks=strays_for(f)).save(f); break
                except OSError:
                    import time; time.sleep(0.5)
        print(len(fs), "attack frames cleaned of stray bits")
    elif a and a[0].isdigit():   # explicit block for other art: python tools/deadcells_hero.py 4 file.png ...
        for f in a[1:]:
            style(Image.open(f), int(a[0])).save(f)
        print(len(a) - 1, "images styled, block", a[0])
    else:
        fs = a or frames()
        for f in fs:
            im = clean_edges(style(clean_edges(Image.open(f), 3), block_for(f), outline=False), 2)   # hero: no extra outline
            if os.path.basename(os.path.dirname(f)) != "sheet":
                im = drop_strays(im, necks=strays_for(f))
            im.save(f)
        print(len(fs), "frames styled")
        if not a:   # full rebuild only: lengthening is not safe to run twice on the same frames
            import extend_reach
            extend_reach.run()
            import make_bow_aim
            make_bow_aim.run()
            import make_spear_held
            make_spear_held.run()
            import make_gun_held
            make_gun_held.run()
            import paint_weapons   # the rest of the set (and the bow), plus the altar pictures, in the hero's palette
            paint_weapons.run()
            import rig_spear       # full-body spear, bow and gun moves, rigged from the rebuilt walk frames
            rig_spear.build()
