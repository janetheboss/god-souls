"""The painted things that stand against a rift's back walls become models: TRELLIS.2 through ComfyUI, then cut down, one high, on their foot.
Run: python tools/props3d.py make [f0_column ...]    -> tools/_gen/m3d/p_<id>.glb      (ComfyUI on 127.0.0.1)
     python tools/props3d.py install [f0_column ...] -> art/models/props/<id>.glb
Thin things (candles, branches, cloth) come out torn: they stay paintings. The two maps in the sky have no walls to stand at.
"""
import io, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "comfy")]
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(HERE)
KINDS = {0: "column brazier statue rune", 1: "column brazier statue pot", 2: "column crystal rune pot", 4: "column brazier statue rune", 6: "column brazier statue pot",
         7: "column brazier statue crystal rune", 10: "column brazier rune statue pot", 11: "column brazier statue rune", 12: "column crystal pot rune tree", 13: "pot statue brazier column",
         15: "column pot statue rune brazier", 16: "column brazier statue rune pot"}
ALL = [f"f{a}_{k}" for a, ks in KINDS.items() for k in ks.split()]


def cold(im):
    """a fire bowl without its flame: the game lights a real one"""
    a = np.asarray(im.convert("RGBA")).astype(float); hi, lo = a[..., :3].max(-1), a[..., :3].min(-1); H, W = hi.shape
    hot = (hi > 70) & ((hi - lo) > 38) & (a[..., 3] > 12); wide = np.where((a[..., 3] > 120).sum(1) > W * 0.55)[0]; rim = wide[0] if len(wide) else H // 3     # the first wide row is the bowl's lip
    top = np.zeros_like(hot); top[:rim + int(H * .02)] = True; a[..., 3] = np.where(top & ndi.binary_dilation(hot, iterations=9), 0, a[..., 3])
    lab, n = ndi.label(a[..., 3] > 60); s = ndi.sum(a[..., 3] > 60, lab, range(1, n + 1)); a[..., 3] *= ndi.binary_dilation(lab == int(np.argmax(s)) + 1, iterations=2)
    return Image.fromarray(a.astype("uint8"))


def make(ids):
    import gen_3d, install_world_real as w
    for i in ids:
        if os.path.exists(os.path.join(ROOT, "tools", "_gen", "m3d", f"p_{i}.glb")): continue
        im = w.src("prop", i).convert("RGBA"); im = cold(im) if i.endswith("brazier") else im
        a = np.asarray(im).astype(float) / 255; a[..., :3] = 0.06 + 0.94 * a[..., :3] ** 0.7       # dark shapes come out torn
        p = os.path.join(ROOT, "tools", "_gen", f"bright_p_{i}.png"); Image.fromarray((a * 255).clip(0, 255).astype("uint8")).save(p)
        try: gen_3d.make("p_" + i, p, 9000)
        except BaseException as e: print("FAILED", i, repr(e)[:300], flush=True)
    print("done", flush=True)


def install(ids):
    import rig3d
    os.makedirs(os.path.join(ROOT, "art", "models", "props"), exist_ok=True)
    for i in ids:
        src = os.path.join(rig3d.SRC, f"p_{i}.glb")
        if not os.path.exists(src): continue
        j, b, P, N, U, F, mats = rig3d.load_mesh(src); lo, hi = P.min(0), P.max(0)
        rig3d.write("props/" + i, j, b, (P - (lo + hi) / 2) / (hi[1] - lo[1]), N, U, F, mats, {"nodes": [{"name": "root", "translation": [0, 0, 0]}]}, [], {}, {}, {}, None, None)


if __name__ == "__main__":
    {"make": make, "install": install}[sys.argv[1]](sys.argv[2:] or ALL)
