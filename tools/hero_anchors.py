"""Where the hero's head is in every painted frame -> art/hero/anchors.json: {"sheet/run_03": [x, y, degrees], ...} (pixels of
that frame; degrees: how far the head leans forward). The set looks (scripts/player/look.gd) pin crowns, pauldrons and wings to it.
The helm is matched, turned and scaled, against each frame; within a move the best path through the frames wins, so one bad
match cannot make a crown jump. Run: python tools/hero_anchors.py   ("sheet": also tools/_gen/anchors.png to check by eye)
"""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw
from scipy.signal import fftconvolve

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERO = os.path.join(ROOT, "art", "hero")
# helm boxes (a horn's tip to the chin) and how far that head leans; the figure is not drawn alike in every clip, so each lends its own
HEADS = [("sheet_real/idle_00", (116, 25, 148, 70), 0), ("sheet_real/run_00", (268, 12, 306, 56), 5), ("sheet_real/dead_02", (347, 91, 376, 149), 25), ("sheet_real/dead_05", (354, 193, 387, 244), 50),
         ("spear_paint_real/thrust2_04", (105, 0, 150, 55), 0), ("spear_paint_real/sweep_02", (320, 0, 368, 50), 0), ("spear_paint_real/special_01", (97, 0, 130, 48), 0),
         ("hammer_paint_real/quake_05", (130, 100, 165, 140), 25), ("hammer_paint_real/quake_10", (238, 52, 277, 105), 45), ("hammer_paint_real/slam_08", (222, 46, 268, 105), 30),
         ("hammer_paint_real/slam_12", (230, 56, 272, 120), 60), ("hammer_paint_real/dash_07", (179, 120, 218, 168), 5), ("claws_paint_real/dash_04", (219, 0, 252, 58), 5),
         ("claws_paint_real/special_02", (222, 0, 252, 50), 5), ("bow_paint_real/special_06", (47, 108, 87, 143), 10), ("daggers_paint_real/stab3_00", (62, 0, 90, 48), 0), ("sword_paint_real/cut2_10", (99, 150, 124, 197), 0)]
SIZES = (0.88, 1.0, 1.14)
Z = 2          # matched at half size


T = {}


def flat(a):
    return a[..., :3] * a[..., 3:] + 0.35 * (1 - a[..., 3:])


def templates(folder):
    out = []
    for name, (x0, y0, x1, y1), lean in HEADS:
        if not name.startswith((folder, "sheet_real/idle", "sheet_real/run")):
            continue
        im = Image.open(os.path.join(HERO, name + ".png")).convert("RGBA").crop((x0, y0, x1, y1))
        for t in range(-20, 31, 10):
            for s in SIZES:
                r = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS).rotate(-t, Image.BICUBIC, expand=True)
                r = r.resize((max(r.width // Z, 6), max(r.height // Z, 6)), Image.LANCZOS)
                a = np.asarray(r).astype(float) / 255
                m = a[..., 3] > 0.6
                f = flat(a)
                f = (f - f[m].mean(0)) * m[..., None]
                out.append((t + lean, s, f, m.astype(float), np.sqrt((f ** 2).sum())))
    return out


def candidates(name):
    """The best few places of the helm in this frame: [score, x, y, turn]."""
    folder = name.split("/")[0]
    if folder not in T:
        T[folder] = templates(folder)
    im = Image.open(os.path.join(HERO, name + ".png")).convert("RGBA")
    w, h = im.size
    im = im.resize((w // Z, h // Z), Image.LANCZOS)
    a = np.pad(np.asarray(im).astype(float) / 255, ((16, 16), (16, 16), (0, 0)))
    f = flat(a)
    best = []
    for t, s, k, m, kn in T[folder]:
        if k.shape[0] >= f.shape[0] or k.shape[1] >= f.shape[1]:
            continue
        n = m.sum()
        num = sum(fftconvolve(f[..., c], k[::-1, ::-1, c], "same") for c in range(3))
        var = sum(fftconvolve(f[..., c] ** 2, m[::-1, ::-1], "same") - fftconvolve(f[..., c], m[::-1, ::-1], "same") ** 2 / n for c in range(3))
        full = fftconvolve(a[..., 3], m[::-1, ::-1], "same") / n
        sc = num / (np.sqrt(np.maximum(var, 1e-3)) * kn) - 0.8 * np.maximum(0.9 - full, 0) 
        for _ in range(3):
            y, x = np.unravel_index(np.argmax(sc), sc.shape)
            best.append((float(sc[y, x]), float((x - 16) * Z), float((y - 16) * Z), t))
            sc[max(y - 5, 0):y + 6, max(x - 5, 0):x + 6] = -9
    best.sort(reverse=True)
    keep = []
    for b in best:
        if all(abs(b[1] - k[1]) + abs(b[2] - k[2]) > 8 for k in keep):
            keep.append(b)
        if len(keep) == 6:
            break
    return name, (w, h), keep


def feet_of(folder):
    p = os.path.join(HERO, folder, "index.json")
    return json.load(open(p)) if os.path.exists(p) else {}


def main():
    names = []
    for d in ["sheet_real"] + [f"{w}_paint_real" for w in ("sword", "spear", "hammer", "bow", "gun", "daggers", "claws")]:
        names += [f"{d}/{os.path.basename(p)[:-4]}" for p in sorted(glob.glob(os.path.join(HERO, d, "*.png")))]
    with Pool(8) as pool:
        got = {n: (sz, c) for n, sz, c in pool.imap_unordered(candidates, names, 4)}
    moves = {}
    for n in names:
        moves.setdefault(n.rsplit("_", 1)[0] if n.rsplit("_", 1)[1].isdigit() else n, []).append(n)
    out = {}
    for mv, fs in moves.items():
        folder, move = mv.split("/")
        feet = feet_of(folder).get(move, {}).get("feet") if "paint" in folder else None
        def at(i, c):   # from the feet, so the frames of a move share one ground
            sz = got[fs[i]][0]
            fx, fy = feet[i] if feet else (sz[0] / 2, sz[1])
            return c[1] - fx, c[2] - fy
        cost = [[-3 * c[0] for c in got[fs[0]][1]]]
        back = [[0] * len(cost[0])]
        for i in range(1, len(fs)):
            row, bk = [], []
            for c in got[fs[i]][1]:
                x, y = at(i, c)
                opts = []
                for j, p in enumerate(got[fs[i - 1]][1]):
                    px, py = at(i - 1, p)
                    opts.append(cost[-1][j] + min(((x - px) ** 2 + (y - py) ** 2) ** 0.5 / 45, 3) + abs(c[3] - p[3]) / 90)
                j = int(np.argmin(opts)); row.append(opts[j] - 3 * c[0]); bk.append(j)
            cost.append(row); back.append(bk)
        j = int(np.argmin(cost[-1])); path = [j]
        for i in range(len(fs) - 1, 0, -1):
            j = back[i][j]; path.append(j)
        path.reverse()
        pts = [got[f][1][k] for f, k in zip(fs, path)]
        turn = np.array([p[3] for p in pts], float)
        if len(turn) > 2:
            turn = np.convolve(np.pad(turn, 1, "edge"), [0.25, 0.5, 0.25], "valid")
        for f, p, t in zip(fs, pts, turn):
            out[f.replace("sheet_real", "sheet").replace("_paint_real", "")] = [round(p[1], 1), round(p[2], 1), round(float(t), 1), round(p[0], 2)]
    json.dump({k: v[:3] for k, v in out.items()}, open(os.path.join(HERO, "anchors.json"), "w"), separators=(",", ":"))
    bad = sorted((v[3], k) for k, v in out.items())[:12]
    print(len(out), "frames; weakest:", bad)
    if "sheet" in sys.argv:
        C, cols = 110, 30
        s = Image.new("RGB", (C * cols, C * (-(-len(names) // cols))), (92, 92, 102)); d = ImageDraw.Draw(s)
        for i, n in enumerate(names):
            im = Image.open(os.path.join(HERO, n + ".png")).convert("RGBA"); k = min((C - 4) / im.width, (C - 4) / im.height)
            x0, y0 = i % cols * C, i // cols * C
            r = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS); s.paste(r, (x0, y0), r)
            x, y, t = out[n.replace("sheet_real", "sheet").replace("_paint_real", "")][:3]
            cx, cy = x0 + x * k, y0 + y * k
            ux, uy = np.sin(np.radians(t)), -np.cos(np.radians(t))
            d.line((cx, cy, cx + ux * 16, cy + uy * 16), fill=(0, 255, 120), width=2); d.ellipse((cx - 4, cy - 4, cx + 4, cy + 4), outline=(255, 255, 0))
        s.save(os.path.join(ROOT, "tools", "_gen", "anchors.png"))


if __name__ == "__main__":
    main()
