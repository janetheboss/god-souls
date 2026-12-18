"""Installs attack poses from the clips made by tools/comfy/gen_attacks.py. For each character the clip's first frame (the standing
pose) and its peak frame (largest change from the first, among frames 5-14) are cut from the grey background at the same scale,
placed feet-aligned on one shared canvas, and saved as art/enemies/<id>_0..3.png (0 idle, 1 walk = idle, 2 attack/telegraph,
3 hurt = idle). Run: python tools/install_attacks.py [id ...]"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from cut_generated import cut
from install_hades import PICK, BOSS_H

ROOT = os.path.join(os.path.dirname(__file__), "..")
GEN = os.path.join(ROOT, "tools", "_gen")
OUT = os.path.join(ROOT, "art", "enemies")


def peak(d, n):
    """Frame with the largest change from the first, skipping blown-out frames (a magic flash washing the figure white)."""
    fr = [np.array(Image.open(os.path.join(d, f"f{i:03d}.png")).convert("RGB")).astype(float) for i in range(n)]
    lo, hi = (5, 15) if n <= 17 else (8, 29)
    white = lambda f: (f.min(-1) > 225).mean()
    ok = [i for i in range(lo, hi) if fr[i].mean() < fr[0].mean() + 10 and white(fr[i]) < white(fr[0]) + 0.02]
    if not ok: return 0, 0.0
    i = max(ok, key=lambda i: np.abs(fr[i] - fr[0]).mean())
    return i, float(np.abs(fr[i] - fr[0]).mean())


FIRST_PASS_ONLY = {"storm_wisp", "fallen_champion"}   # their second-pass clips drifted into a different creature / pose


LEAN = {"forge_sentinel": 14.0}   # clips never gave a usable attack: the attack pose leans the standing pose forward from the feet


def lean_pose(eid, deg):
    idle = Image.open(os.path.join(OUT, f"{eid}_0.png")).convert("RGBA")
    w, h = idle.size
    big = Image.new("RGBA", (w * 2, h), (0, 0, 0, 0)); big.alpha_composite(idle, (w // 2, 0))
    lean = big.rotate(-deg, resample=Image.BICUBIC, center=(w, h - 4), translate=(12, 0))
    spill = max(0, lean.getbbox()[2] - (w // 2 + w))
    cw = w + 2 * spill
    stand = Image.new("RGBA", (cw, h), (0, 0, 0, 0)); stand.alpha_composite(idle, (spill, 0))
    strike = Image.new("RGBA", (cw, h), (0, 0, 0, 0)); strike.alpha_composite(lean.crop((w // 2 - spill, 0, w // 2 + w + spill, h)), (0, 0))
    for slot, f in zip(range(4), (stand, stand, strike, stand)):
        f.save(os.path.join(OUT, f"{eid}_{slot}.png"))


def install(eid):
    dirs = [os.path.join(GEN, f"{p}_{eid}") for p in ("atk3", "atk2", "atk")]
    best = (-1.0, next(d for d in dirs if os.path.isdir(d)), 0)   # no clean peak anywhere: the attack slot falls back to the standing pose
    for d, n in ((os.path.join(GEN, f"atk3_{eid}"), 33), (os.path.join(GEN, f"atk2_{eid}"), 33), (os.path.join(GEN, f"atk_{eid}"), 17)):
        if os.path.exists(os.path.join(GEN, f"atk3_{eid}", "f032.png")) and "atk3_" not in d:
            continue                                   # a specific-action clip exists: it replaces the generic ones
        if n == 33 and eid in FIRST_PASS_ONLY and "atk2_" in d: continue
        if os.path.exists(os.path.join(d, f"f{n - 1:03d}.png")):
            i, sc = peak(d, n)
            if sc > best[0]: best = (sc, d, i)
    _, d, pk = best
    a, b = cut(os.path.join(d, "f000.png"), 0), cut(os.path.join(d, f"f{pk:03d}.png"), 0)
    cw, ch = max(a.width, b.width) + 6, max(a.height, b.height) + 6
    frames = []
    for im in (a, b):
        cv = Image.new("RGBA", (cw, ch), (0, 0, 0, 0)); cv.alpha_composite(im, ((cw - im.width) // 2, ch - 3 - im.height)); frames.append(cv)
    k = BOSS_H.get(eid, 256) / max(cw, ch)
    frames = [f.resize((round(cw * k), round(ch * k)), Image.LANCZOS) for f in frames]
    for slot, f in zip(range(4), (frames[0], frames[0], frames[1], frames[0])):
        f.save(os.path.join(OUT, f"{eid}_{slot}.png"))
    return pk, frames[0].size


if __name__ == "__main__":
    for eid in PICK:
        if len(sys.argv) > 1 and eid not in sys.argv[1:]: continue
        if any(os.path.exists(os.path.join(GEN, d, f)) for d, f in ((f"atk_{eid}", "f016.png"), (f"atk2_{eid}", "f032.png"), (f"atk3_{eid}", "f032.png"))):
            print(eid, install(eid))
        if eid in LEAN:
            lean_pose(eid, LEAN[eid])
