"""Shared frame cutter for the hero attack sheets (tools/extract_*_attacks.py).
The old cut clipped every frame at a hand-measured slot boundary, so poses and slashes that reach past it were cut off. Here each
connected figure (with its slash) belongs to the slot holding its centre and is kept whole; only a blob that spans neighbouring poses
(two figures joined by an effect) is still clipped, with a small overlap. The sheet's ground line (a long, thin horizontal strip) is
removed. Frames of one attack share a canvas centred on the slot centre with the feet on the bottom edge, so swapping never jitters."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def ground_strip(mask):
    """Long, thin straight runs: the panel's floor line and divider lines, not part of the hero or his effects."""
    long_h = ndi.binary_opening(mask, structure=np.ones((1, 41), bool))
    thick_v = ndi.binary_opening(mask, structure=np.ones((9, 1), bool))
    long_v = ndi.binary_opening(mask, structure=np.ones((22, 1), bool))
    thick_h = ndi.binary_opening(mask, structure=np.ones((1, 6), bool))
    return (long_h & ~ndi.binary_dilation(thick_v, iterations=2)) | (long_v & ~ndi.binary_dilation(thick_h, iterations=2))


def cut_panel(a, xs, solid, alpha_full, panel_h, out_dir, name):
    slots = list(zip(xs[:-1], xs[1:]))
    centres = [(xa + xb) / 2 for xa, xb in slots]
    sw = max(xb - xa for xa, xb in slots)
    lab, n = ndi.label(solid)
    sizes = ndi.sum(solid, lab, range(1, n + 1))
    masks = [np.zeros_like(solid) for _ in slots]
    for i, sl in enumerate(ndi.find_objects(lab)):
        if sizes[i] < 500: continue
        comp = lab == i + 1
        x0, x1 = sl[1].start, sl[1].stop
        if not xs[0] <= (x0 + x1) / 2 < xs[-1]:      # the row also holds the neighbouring attack's figures
            continue
        colmass = comp.sum(axis=0)
        cores = [k for k, (xa, xb) in enumerate(slots)
                 if colmass[int(xa + (xb - xa) * 0.3):int(xb - (xb - xa) * 0.3)].sum() > 0.08 * sizes[i]]
        if len(cores) >= 2:                            # joins two poses (an effect bridging them): split at the slot boundaries, 12 px overlap
            for k, (xa, xb) in enumerate(slots):
                part = comp.copy(); part[:, :max(xs[0] - 12, 0)] = False; part[:, xs[-1] + 12:] = False; part[:, :max(xa - 12, 0)] = False; part[:, xb + 12:] = False
                masks[k] |= part
        else:
            cx = (x0 + x1) / 2
            masks[int(np.argmin([abs(cx - c) for c in centres]))] |= comp
    def span(m):
        c = np.where(m.any(axis=0))[0]
        return c.max() - c.min() + 1 if len(c) else 0
    if any(not m.any() for m in masks) or any(span(m) > 2.2 * sw for m in masks):
        # effect-heavy panel (haze joins every pose): fall back to slot cutting, 6 px overlap, big pieces only
        masks = []
        for xa, xb in slots:
            m = solid.copy(); m[:, :max(xa - 6, 0)] = False; m[:, xb + 6:] = False
            l2, n2 = ndi.label(m)
            if n2: m = np.isin(l2, [j + 1 for j, z in enumerate(ndi.sum(m, l2, range(1, n2 + 1))) if z >= 500])
            masks.append(m)
    bottoms = [np.where(m.any(axis=1))[0].max() for m in masks if m.any()]
    base = min(int(np.percentile(bottoms, 70)) + 3, panel_h - 1)   # ground line shared by the whole attack
    ch = base + 1
    reach = 0
    for k, m in enumerate(masks):
        if m.any():
            cols = np.where(m.any(axis=0))[0]
            reach = max(reach, int(np.ceil(max(centres[k] - cols.min(), cols.max() + 1 - centres[k]))))
    cw = 2 * reach + 8
    for k, m in enumerate(masks):
        keep = ndi.binary_dilation(m, iterations=3)
        keep &= ~ground_strip(keep)
        rgba = np.dstack([a, np.where(keep, alpha_full, 0)])[:ch]
        cv = np.zeros((ch, cw, 4), np.uint8)
        x_src0 = int(round(centres[k])) - cw // 2
        s0, s1 = max(x_src0, 0), min(x_src0 + cw, a.shape[1])
        cv[:rgba.shape[0], s0 - x_src0:s1 - x_src0] = rgba[:, s0:s1]
        Image.fromarray(cv, "RGBA").save(os.path.join(out_dir, f"{name}_{k:02d}.png"))
    print(name, len(slots), "frames, canvas", (cw, ch), "ground", base)
