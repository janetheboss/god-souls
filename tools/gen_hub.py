"""Generates hub NPC + training-dummy sprites (art/npcs/*) in the same pixel style as the enemies. Run: python tools/gen_hub.py"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
import pixel_engine as pe
from pixel_engine import Canvas, ramp, poly, ell, line, limb, curve, arcmask, W, H, G, CX, K
import gen_enemies as ge
from gen_enemies import R, humanoid, GOLD, DARK

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "npcs")

def dummy(pose, p):
    c = Canvas(); tilt = {"idle": 0, "hurt": 5}[pose]; wood = R("#6a4a2a"); dk = R("#3e2a18"); straw = R("#b8984a")
    c.add(poly([(CX - 26, G), (CX - 20, G - 9), (CX + 20, G - 9), (CX + 26, G)]), R("#4a3a30"), tex="rough")            # base
    c.add(limb((CX, G - 8), (CX + tilt * 0.4, G - 70), 9, 8), wood, tex="rough")                                    # post
    c.add(limb((CX - 30 + tilt, G - 62), (CX + 30 + tilt, G - 62), 6, 6), wood, tex="rough")                         # arms
    for sd in (-1, 1):
        c.add(limb((CX + sd * 30 + tilt, G - 62), (CX + sd * 32 + tilt, G - 54), 7, 5), straw, tex="cloth")           # hands of straw
        for k in range(3): c.add(line((CX + sd * 32 + tilt, G - 54), (CX + sd * (34 + k * 2) + tilt, G - 47 + k), 1.4), straw, ol=False, noise=0)
    c.add(poly([(CX - 15 + tilt, G - 74), (CX + 15 + tilt, G - 74), (CX + 13 + tilt, G - 40), (CX - 13 + tilt, G - 40)]), R("#8a7048"), tex="cloth")   # sack torso
    for k in range(4): c.add(line((CX - 12 + tilt, G - 70 + k * 8), (CX + 12 + tilt, G - 68 + k * 8), 1.4), R("#4a3a22"), ol=False, noise=0)   # ropes
    c.add(poly([(CX - 11 + tilt, G - 70), (CX + 11 + tilt, G - 70), (CX + 9 + tilt, G - 50), (CX, G - 44), (CX - 9 + tilt, G - 50)]), R("#5a5a68"), tex="metal")  # rusted plate
    c.add(arcmask((CX + tilt, G - 58), 6, 0, 6.28, 2), R("#a02828"), ol=False, noise=0); c.add(ell(CX + tilt, G - 58, 2, 2), R("#a02828"), ol=False)     # painted target
    c.add(ell(CX + tilt * 1.3, G - 86, 11, 12), R("#a08858"), tex="cloth")                                          # head sack
    c.add(line((CX - 5 + tilt * 1.3, G - 88), (CX - 1 + tilt * 1.3, G - 85), 1.5), DARK, ol=False); c.add(line((CX + 1 + tilt * 1.3, G - 88), (CX + 5 + tilt * 1.3, G - 85), 1.5), DARK, ol=False)
    c.add(line((CX - 5 + tilt * 1.3, G - 80), (CX + 5 + tilt * 1.3, G - 80), 1.3), DARK, ol=False)
    for k in range(5): c.add(poly([(CX - 8 + k * 4 + tilt * 1.3, G - 96), (CX - 6 + k * 4 + tilt * 1.3, G - 108 - (k % 2) * 3), (CX - 4 + k * 4 + tilt * 1.3, G - 96)]), straw, tex="cloth")   # straw tuft
    return c

NPCS = {
 "ferryman": (humanoid, dict(body="#46606e", cloth="#2a3c48", robe=True, torso="#35505c", sleeve="#35505c", head="hood", hcol="#2a3c48", eye="#b0f0ff", weapon="staff", wcol="#9fe8ff", skin="#8fb0b8", trim="#a89060", belt=True, beltc="#3a2a1e", s=1.0)),
 "keeper": (humanoid, dict(body="#6a2a4a", cloth="#3a1530", robe=True, torso="#5a2040", sleeve="#5a2040", head="hood", hcol="#3a1530", eye="#ffd060", skin="#c8a888", trim="#f0c050", halo="#ffd060", orbit="#ffd060", s=1.0)),
}

def bake():
    os.makedirs(OUT, exist_ok=True)
    jobs = {**{k: (v[0], v[1], ["idle", "tele"]) for k, v in NPCS.items()}, "dummy": (dummy, {}, ["idle", "hurt"])}
    for nid, (fn, params, poses) in jobs.items():
        pe.rng = np.random.default_rng(sum(map(ord, nid)))
        frames = [fn(pose, params).render() for pose in poses]
        un = np.any([np.array(f)[..., 3] > 0 for f in frames], axis=0); ys, xs = np.where(un)
        box = (max(xs.min() - 4, 0), max(ys.min() - 4, 0), min(xs.max() + 5, W * K), (G + 3) * K)
        for i, f in enumerate(frames): f.crop(box).save(os.path.join(OUT, f"{nid}_{i}.png"))
        print(nid, frames[0].crop(box).size)

if __name__ == "__main__":
    bake()
