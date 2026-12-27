"""The Debtor's sack -> art/models/w_sack.glb: a bulging bag tied with rope, coins running out of it. python tools/sack.py [picture.png]"""
import sys
import numpy as np
sys.path.insert(0, "tools")
from solid import Room, join, noise, picture, skin, write
R = Room((-.42, -.40, -.40), (.42, .62, .40), .021); a = np.arctan2(R.X, R.Z); q = np.hypot(R.X, R.Z)
y = np.clip((R.Y + .34) / .74, 0, 1); prof = np.interp(y, [0, .06, .22, .45, .68, .82, .88, .94, 1.0], [.10, .24, .335, .345, .26, .10, .075, .12, .16]); folds = 1 + .05 * np.sin(a * 9 + 3 * noise(R.P * 3)) * np.interp(y, [0, .3, .7, 1], [.3, .5, 1.6, 2.2]) + .10 * (noise(R.P * 4.5) - .5)
bag = np.maximum(q - prof * folds, np.maximum(-.34 - R.Y, R.Y - .40)) * .75
rope = join(R.ring((0, .295, 0), (0, 1, 0), .085, .022), R.ring((0, .325, 0), (.1, 1, 0), .082, .020), .01); rope = join(rope, R.tube([(.08, .30, .05), (.16, .20, .16), (.17, .06, .24)], [.02, .017, .013], .01), .01)
g = np.random.default_rng(4); coins = R.none()
for i in range(26):
    t = g.uniform(0, 2 * np.pi); r = g.uniform(0, .11); c = np.array([np.cos(t) * r, .40 + g.uniform(-.02, .07), np.sin(t) * r]) if i < 15 else np.array([np.cos(t) * .30, g.uniform(-.30, .15), np.sin(t) * .30]); n = g.normal(size=3); n /= np.linalg.norm(n); d = R.P - c; up = d @ n; coins = join(coins, np.maximum(np.linalg.norm(d - up[..., None] * n, axis=-1) - .048, np.abs(up) - .010).astype(np.float32))
parts = [("bag", bag.astype(np.float32), {"col": (.44, .30, .17), "metal": 0, "rough": .92}), ("rope", rope, {"col": (.62, .50, .30), "rough": .9}), ("coins", coins, {"col": (1.0, .70, .18), "metal": .7, "rough": .28, "glow": (.9, .5, .06), "much": .8})]
whole = np.minimum.reduce([p[1] for p in parts]); out = [(n, skin(R, D, whole if "glow" not in m else None), m) for n, D, m in parts]; write("art/models/w_sack.glb", out); print(sum(len(p[1][3]) for p in out), "faces")
if len(sys.argv) > 1:
    from PIL import Image
    Image.fromarray(picture(out, 420, 400, .4, .5, (0, .06, 0))).save(sys.argv[1])
