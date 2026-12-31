"""Everything that stands or lies about on the floors, painted by the one hand (hand.py): props, what is dangerous to step on, what lies on the ground.
Run: <a python with torch, else it takes long> tools/by_hand.py [name ...]      The pictures as they were first are kept in tools/_gen/before_hand/, and it is always those that are painted: twice is the same as once.
"""
import glob, os, shutil, sys, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import hand
ROOT = os.environ.get("ROOT_DIR") or os.path.dirname(os.path.dirname(os.path.abspath(__file__))); KEEP = os.path.join(ROOT, "tools", "_gen", "before_hand"); OUT = os.environ.get("OUT_DIR") or ROOT
WHAT = ["art/props/real/*.png", "art/world/hazard_*.png", "art/decals/real/*.png"]


def save(rel, o):
    to = os.path.join(OUT, rel); os.makedirs(os.path.dirname(to), exist_ok=True); Image.fromarray(o.clip(0, 255).astype("uint8")).save(to)


def one(path):
    rel = os.path.relpath(path, ROOT).replace("\\", "/"); src = os.path.join(KEEP, rel)
    if not os.path.exists(src): os.makedirs(os.path.dirname(src), exist_ok=True); shutil.copy(path, src)
    q = np.asarray(Image.open(src).convert("RGBA")).astype(float); rgb, a = q[..., :3], q[..., 3] / 255
    if (a > .5).sum() < 200: return
    if "hazard" in rel and a.min() > .9: return save(rel, np.dstack([hand.ground(rgb, 5, 9, 4), a * 255]))      # it repeats, like the ground it lies in
    P = 6; rgb = np.pad(rgb, ((P, P), (P, P), (0, 0)), "edge"); a = np.pad(a, P); name = os.path.basename(path)[:-4]; r = int(np.clip(round(max(a.shape) / 100), 3, 6))
    neon = hand.G(((rgb.max(-1) - rgb.min(-1)) > 150) * a, 3) > .5; p, al = hand.paint(rgb, a, zlib.crc32(name.encode()) % 9999, r, True)
    grey = (p @ hand.LUM)[..., None]; fire = rgb.argmax(-1) == 0; p = grey + (p - grey) * np.where(neon & ~fire, .58, 1.0)[..., None]      # no neon: quieter than whoever fights among them
    p = np.where((neon & fire & (rgb.max(-1) > 200))[..., None], p * .35 + rgb * .65, p)                                                   # but what burns, burns
    o = np.dstack([p, np.minimum(a, al) * 255 if "decals" not in rel else a * 255])[P:-P, P:-P]; save(rel, o)


if __name__ == "__main__":
    n = 0
    for pat in WHAT:
        for f in sorted(glob.glob(os.path.join(ROOT, pat))):
            if sys.argv[1:] and os.path.basename(f)[:-4] not in sys.argv[1:]: continue
            one(f); n += 1
    print(n, "painted")
