"""The Paragon Stone of the town -> art/models/p_paragon.glb: a tall four-sided stone on three steps, bound in gold, a rune burning on each side, and a cut jewel held
over it by four claws. python tools/paragon_stone.py [picture.png]"""
import sys
import numpy as np
sys.path.insert(0, "tools")
from solid import Room, cut, join, noise, picture, skin, unit, write
R = Room((-.86, -.02, -.86), (.86, 2.62, .86), .0225); X, Y, Z = R.X, R.Y, R.Z; ax, az = np.abs(X), np.abs(Z)
eight = np.maximum(np.maximum(ax, az), (ax + az) * .7071 * 1.02); steps = np.minimum.reduce([np.maximum(eight - r, np.maximum(-Y, Y - t)) for r, t in ((.80, .12), (.66, .25), (.52, .40))])
half = np.interp(Y, [.38, .52, .62, 1.72, 1.80, 1.92], [.40, .38, .305, .215, .25, .17]).astype(np.float32); shaft = np.maximum(np.maximum(ax, az) - half, np.maximum((ax + az) * .7071 - half * 1.24, np.maximum(.38 - Y, Y - 1.92))) * .92
side = np.maximum(ax, az); low = np.minimum(ax, az)      # every side the same: how far from its middle line, and out from the core
niche = np.maximum(np.maximum(low - .135 * np.clip(1.0 - (Y - .70) * .22, .5, 1), np.abs(Y - 1.13) - .40), half - .035 - side); shaft = cut(shaft, niche, .02)
chips = np.clip(np.abs(noise(R.P * 4.2) * 2 - 1) * 2.2, 0, 1); steps = steps + .022 * (1 - chips); shaft = shaft + .014 * (1 - chips); stone = join(steps, shaft, .03)
gold = R.none()
for y, w, t in ((.56, .012, .050), (1.62, .014, .045), (1.80, .024, .040)): gold = join(gold, np.maximum(np.maximum(side - half - w, half - .05 - side), np.maximum((ax + az) * .7071 - half * 1.24 - w, np.abs(Y - y) - t)) * .9)
for i in range(4):
    a = np.pi / 2 * i + np.pi / 4; d = np.array([np.sin(a), 0, np.cos(a)]); up = lambda r, y: d * r + (0, y, 0)
    gold = join(gold, R.tube([up(.16, 1.86), up(.29, 1.98), up(.335, 2.15), up(.27, 2.33), up(.145, 2.44)], [.060, .052, .040, .028, .005], .015), .03); gold = join(gold, R.tube([up(.30, 2.02), up(.42, 2.05), up(.49, 2.15)], [.036, .022, .004], .01), .015)
    gold = join(gold, R.tube([up(.50, .40), up(.52, .50), up(.45, .62), up(.37, .80)], [.050, .046, .030, .005], .01), .02)
    e = np.pi / 2 * i; n = np.array([np.sin(e), 0, np.cos(e)]); s = np.array([np.cos(e), 0, -np.sin(e)]); f = lambda u, y: n * (np.interp(y, [.62, 1.72], [.305, .215]) - .028) + s * u + (0, y, 0)
    lines = [[(0, .78), (0, 1.48)], [(-.075, 1.30), (0, 1.40), (.075, 1.30)], [(-.075, 1.16), (0, 1.26), (.075, 1.16)], [(0, .92), (-.07, 1.00), (0, 1.08), (.07, 1.00), (0, .92)]]
    for l in lines: rune = R.tube([f(*p) for p in l], .0165) if i == 0 and l is lines[0] else join(rune, R.tube([f(*p) for p in l], .0165))
q = np.stack([X, Y - 2.16, Z], -1); jewel = np.full(R.dim, -9.0, np.float32)
for i in range(8):
    a = np.pi / 4 * i + .2
    for v, r in ((.95, .175), (-.75, .185), (.18, .200)): jewel = np.maximum(jewel, (q @ unit(np.array([np.sin(a), v, np.cos(a)])).astype(np.float32)) - r)
jewel = np.maximum(jewel, np.abs(Y - 2.16) - .27)
parts = [("stone", stone, {"col": (.46, .43, .42), "metal": 0, "rough": .85}), ("gold", gold, {"col": (1.0, .66, .22), "metal": .75, "rough": .3}), ("rune", rune, {"col": (.50, .24, .05), "rough": .5, "glow": (1, .45, .08), "much": 2.4}), ("jewel", jewel, {"col": (.62, .30, .05), "rough": .08, "glow": (1, .40, .06), "much": 1.0})]
whole = np.minimum.reduce([p[1] for p in parts]); out = [(n, skin(R, D, whole if "glow" not in m else None), m) for n, D, m in parts]; write("art/models/p_paragon.glb", out); print(sum(len(p[1][3]) for p in out), "faces")
if len(sys.argv) > 1:
    from PIL import Image
    Image.fromarray(np.hstack([picture(out, 640, 230, .907, .5, (0, 1.25, 0)), picture(out, 640, 230, .15, .5, (0, 1.25, 0))])).save(sys.argv[1])
