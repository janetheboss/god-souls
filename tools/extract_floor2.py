"""Cuts the supplied floor-2 board (art/source/floor2_forge.png, original untouched) into per-frame transparent PNGs, one folder per enemy
under tools/_x2/, plus a numbered contact sheet each. Figures are separated from the dark panel background by brightness (THR), closed and
hole-filled, glow ring kept soft. Run: python tools/extract_floor2.py   then   python tools/bake_floor2.py"""
import os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "art", "source", "floor2_forge.png")
OUT = os.path.join(ROOT, "tools", "_x2")
THR = 17
# enemy panel -> (x0, y0, x1, y1) of the figure strip (below the title bar)
PANELS = {
    "forge_cultist": (14, 106, 762, 224), "flame_golem": (778, 106, 1522, 224),
    "ash_archer": (14, 266, 762, 380), "lava_hound": (778, 266, 1522, 380),
    "forge_sentinel": (14, 420, 784, 536), "soulforge_mage": (800, 420, 1522, 536),
    "chained_brute": (14, 575, 808, 706), "spirit_wraith": (824, 575, 1522, 706),
    "forge_titan": (14, 772, 1522, 1010),
}


COUNTS = {"forge_cultist": 7, "flame_golem": 6, "ash_archer": 6, "lava_hound": 4, "forge_sentinel": 6, "soulforge_mage": 5,
          "chained_brute": 5, "spirit_wraith": 5, "forge_titan": 9}


def valley_cuts(core, n):
    """Cut points between the n poses of a strip: the n-1 emptiest columns (greedy, kept at least a third of a pose-width apart)."""
    w = core.shape[1]; col = ndi.uniform_filter1d(core.sum(axis=0).astype(float), 5)
    sep = w // (n * 3); cuts = []
    for i in np.argsort(col):
        if 8 < i < w - 8 and all(abs(i - c) >= sep for c in cuts): cuts.append(int(i))
        if len(cuts) == n - 1: break
    return [0] + sorted(cuts) + [w]


CORE_THR = {"forge_titan": 24}   # the boss strip is dark armour on a dark floor: a lower brightness bar keeps the whole body
FIXED_CUTS = {"lava_hound": [0, 176, 360, 545, 744], "forge_titan": [0, 181, 351, 521, 686, 866, 1031, 1186, 1331, 1496]}   # strip-relative x of each pose boundary where the valley search picks a wrong gap


def cut(img, box, n, eid=""):
    """Silhouette of each pose from its bright detail (core), closed and hole-filled, so dark armour and cloth inside it are kept and the
    background haze outside it is dropped; a soft glow ring is added around the silhouette. Panel-corner ornaments are dropped by size."""
    a = np.array(img.crop(box).convert("RGB")); mx = a.max(axis=2)
    core = ndi.binary_opening(mx > CORE_THR.get(eid, 45), iterations=1)
    if eid in CORE_THR:   # keep dark armour only near the bright detail so the cave haze behind the boss is dropped
        core &= ndi.binary_dilation(ndi.binary_fill_holes(ndi.binary_closing(mx > 45, iterations=5)), iterations=10)
    cuts = FIXED_CUTS.get(eid) or valley_cuts(ndi.binary_closing(core, iterations=2), n)
    out = []
    for x0, x1 in zip(cuts, cuts[1:]):
        c = core[:, x0:x1]; m = mx[:, x0:x1]
        closed = ndi.binary_fill_holes(ndi.binary_closing(c, iterations=5))
        lab, k = ndi.label(closed)
        if k == 0: continue
        sizes = ndi.sum(closed, lab, range(1, k + 1))
        hull = np.isin(lab, [i + 1 for i, z in enumerate(sizes) if z >= 0.1 * sizes.max()])
        body = ndi.binary_fill_holes((ndi.binary_dilation(hull, iterations=2) & (m > 11)) | hull)
        glow = ndi.binary_dilation(body, iterations=3)
        alpha = np.where(body, 255, np.clip((m.astype(float) - 30) * 6, 0, 255) * glow).astype(np.uint8)
        im = Image.fromarray(np.dstack([a[:, x0:x1], alpha]), "RGBA"); bb = im.getbbox()
        if bb: out.append(im.crop(bb))
    return out


def split_even(fr, n):
    """The boss strip's poses touch (sparks, cape tips): cut the widest frame into n pieces at the emptiest column near each even boundary."""
    big = max(fr, key=lambda f: f.width); w = big.width
    col = np.array(big)[..., 3].astype(float).sum(axis=0)
    cuts = [0]
    for k in range(1, n):
        c = int(k * w / n); lo, hi = max(c - w // (n * 3), 1), min(c + w // (n * 3), w - 1)
        cuts.append(lo + int(np.argmin(col[lo:hi])))
    cuts.append(w)
    out = []
    for a, b in zip(cuts, cuts[1:]):
        piece = big.crop((a, 0, b, big.height)); bb = piece.getbbox()
        if bb: out.append(piece.crop(bb))
    return out


def main():
    img = Image.open(SRC)
    for eid, box in PANELS.items():
        fr = cut(img, box, COUNTS[eid], eid)
        d = os.path.join(OUT, eid); os.makedirs(d, exist_ok=True)
        for i, f in enumerate(fr): f.save(os.path.join(d, f"{i:02d}.png"))
        cw = max(f.width for f in fr) + 8; ch = max(f.height for f in fr) + 20
        cols = 9
        cs = Image.new("RGBA", (cw * min(cols, len(fr)), ch * ((len(fr) + cols - 1) // cols)), (70, 66, 74, 255))
        dr = ImageDraw.Draw(cs)
        for i, f in enumerate(fr):
            x, y = (i % cols) * cw, (i // cols) * ch
            cs.alpha_composite(f, (x + 4, y + 16)); dr.text((x + 4, y + 2), str(i), fill=(255, 255, 0, 255))
        cs.save(os.path.join(OUT, f"{eid}_sheet.png")); print(eid, len(fr), "frames")


if __name__ == "__main__":
    main()
