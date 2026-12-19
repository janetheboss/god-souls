"""Lengthen melee weapons in the hero attack frames so the drawn tip reaches the weapon's hit range.

For each attack, E = (hit range - the attack's farthest drawn tip), in frame pixels. In every frame whose tip is out in
front (>= 70% of that peak), the weapon is traced back from its tip and its shaft (between the hands and the head, which
keeps its shape) is widened by E, only in the rows the weapon occupies; the frame is padded by E on the left so the hero
stays centred. Frames with no clean shaft (wide slashes, swipes) and specials are left as they are.

Not safe to run twice: it runs once, at the end of a full hero rebuild (tools/deadcells_hero.py with no arguments).
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERO_H = 84.0    # on-screen hero height (player.gd HERO_H)
BODY = 14.0      # on-screen half-width of the hero's body: the weapon starts past this
# weapon: (figure height in its frames = player.gd ATTACKS ref, hit reach on screen from weapons_data.gd, attacks the game plays)
# reach: the attack's range. The hammer is left out: its head is not a thin shaft to lengthen, and its frames are
# already drawn bigger (player.gd ATTACKS ref) so the head lands near the slam point. The spear is left out too:
# player.gd draws a held spear sprite over its frames, out to its reach (tools/make_spear_held.py).
ATTACKS = {
    "sword": (135.0, 95.0, {"light": [0, 2, 3, 4, 5, 6], "upward": [0, 1, 2, 3, 4], "heavy": [0, 1, 2, 3, 4], "dash": [0, 1, 2, 3, 4]}),
    "daggers": (112.0, 62.0, {"light": [0, 1, 2, 3, 4, 5, 6], "heavy": [0, 1, 2, 3, 4], "dash": [0, 1, 2, 3]}),
    "claws": (105.0, 72.0, {"light": [0, 1, 2, 3, 4, 5, 6], "heavy": [0, 1, 2, 3, 4], "dash": [0, 1, 2, 3]}),
}


def forward(a):
    """Farthest opaque column past the frame centre (frames face right, centred on the hero)."""
    cols = np.where((a[..., 3] > 40).any(0))[0]
    return int(cols.max()) - a.shape[1] / 2.0


def _trace(m, x, ys, start, thick):
    """Follow a thin stroke left from column x (rows ys). Returns (stop column, row0, row1, stroke pixel count)."""
    tip = x
    lo, hi = int(ys.min()), int(ys.max())
    r0, r1, px = lo, hi, len(ys)
    while x - 1 >= start:
        top = max(0, lo - 2)
        ys = np.where(m[top:hi + 3, x - 1])[0]
        split = len(ys) > 1 and (np.diff(ys) > 3).any()   # a 1-2 px seam in a blade is not a fork
        if len(ys) == 0 or (tip - x > 12 and (split or ys.max() - ys.min() + 1 > thick)):   # gap, a fork (streaks)
            break                                                       # or the hands/body: stop (the first 12 px may be a wide head)
        lo, hi = top + int(ys.min()), top + int(ys.max())
        r0, r1, px = min(r0, lo), max(r1, hi), px + len(ys)
        x -= 1
    return x, r0, r1, px


def weapon_span(a, body):
    """Trace the weapon back from its tip: (hand, head, row0, row1) = the thin shaft columns [hand, head) and the rows
    the weapon occupies, or None when there is no clean shaft (wide slash, swipe, streaks, a foot or the floor)."""
    m = a[..., 3] > 40
    h, w = m.shape
    start = int(w / 2.0 + body)
    thick = max(6, int(0.10 * h))
    lab, n = ndimage.label(m, np.ones((3, 3)))
    far = int(np.where(m.any(0))[0].max())
    best = None
    for box_i, box in enumerate(ndimage.find_objects(lab)):   # every piece reaching near the front is a tip candidate
        x = box[1].stop - 1
        if x < far - 20:
            continue
        ys = np.where(lab[:, x] == box_i + 1)[0]
        t = _trace(m, x, ys, start, thick)
        if best is None or x - t[0] > best[1] - best[0][0]:
            best = (t, x)
    (hand, r0, r1, px), tip = best
    head = tip - max(12, int(0.22 * (tip - hand)))
    if head - hand < 6 or r1 > 0.85 * h:                       # too short, or it is a foot / floor bit
        return None
    if m[r0:r1 + 1, hand:tip + 1].sum() > 2 * px:              # other strokes share the rows: motion streaks
        return None
    return hand, head, max(0, r0 - 2), min(h, r1 + 3)


def extend(im, e, body):
    """Widen the weapon's shaft by e px (only the rows the weapon is in) and pad e px on the left so the hero stays
    centred. None if the frame has no clean shaft."""
    a = np.array(im.convert("RGBA"))
    span = weapon_span(a, body)
    if e <= 0 or span is None:
        return None
    hand, head, r0, r1 = span
    h, w = a.shape[:2]
    out = np.zeros((h, w + 2 * e, 4), np.uint8)
    out[:, e:e + w] = a
    b = a[r0:r1]
    out[r0:r1, e:] = 0
    out[r0:r1, e:e + hand] = b[:, :hand]
    out[r0:r1, e + hand:e + head + e] = np.array(Image.fromarray(b[:, hand:head]).resize((head - hand + e, r1 - r0), Image.NEAREST))
    out[r0:r1, 2 * e + head:] = b[:, head:]
    return Image.fromarray(out)


def plan(weapon):
    """[(path, extra px)] for every frame of the weapon that gets lengthened."""
    ref, reach, attacks = ATTACKS[weapon]
    k = HERO_H / ref
    out = []
    for name, idx in attacks.items():
        paths = [os.path.join(ROOT, "art", "hero", weapon, f"{name}_{i:02d}.png") for i in idx]
        fw = [forward(np.array(Image.open(p).convert("RGBA"))) for p in paths]
        e = int(round((reach - max(fw) * k) / k))
        if e > 0:
            out += [(p, e) for p, f in zip(paths, fw) if f >= 0.7 * max(fw)]
    return out


def run():
    n = 0
    for weapon, (ref, _, _) in ATTACKS.items():
        for p, e in plan(weapon):
            im = extend(Image.open(p), e, BODY * ref / HERO_H)
            if im is not None:
                im.save(p)
                n += 1
    print(n, "attack frames lengthened to their weapon's reach")


if __name__ == "__main__":
    run()
