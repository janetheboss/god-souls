"""Cuts the realistic hero's movement clips (tools/comfy/gen_hero_moves.py -> tools/_gen/hero_moves/<move>__s<k>/) into game
frames in art/hero/sheet_real/<move>_NN.png, framed like the supplied sheet (art/hero/sheet/, left untouched): a fixed canvas,
feet a few px above its bottom, the standing figure FIG px tall. Each frame is placed by his torso (the camera may drift), the
ground line is the first frame's. run/walk/idle: the seamless loop is cut where two frames 8-24 apart match best, then
resampled to N frames. dead: the fall, sampled evenly. Bad frames (not his size or colours, cut by the frame) end a take.
Run: python tools/install_hero_moves.py [move ...]   (PICK=run:s1 forces a take)
"""
import glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from install_hero_attacks import key_out, _stats
from lift import gamma_of, lift

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "_gen", "hero_moves")
OUT = os.path.join(ROOT, "art", "hero", "sheet_real")
FIG = 262                     # standing figure height in px (the sheet's SHEET_H is 270 with its margin)
N = {"run": 12, "walk": 12, "idle": 8, "dead": 6}
CANVAS = {"run": (420, 300), "walk": (300, 300), "idle": (260, 300), "dead": (600, 330)}
FEET_PAD = 8
BY_EYE = {"run": "runm__s2", "dead": "dead__s1"}   # "move": "sN": by eye, where the loop score picks a take that barely moves
SPAN = {"walk": (26, 46), "run": (14, 34)}   # loops on a whole cycle (two steps), never one step
WARM = 8                      # clip frames spent getting going from the standing base


def unshadow(rgb, al):
    """The floor shadow the model paints under him: neutral mid-grey in the figure's bottom band (his boots are near-black)."""
    ys = np.nonzero(al.max(1) > 128)[0]
    if ys.size == 0:
        return al
    top, bot = ys.min(), ys.max()
    a = rgb.astype(int)
    lum = a.max(-1)
    shade = (a.max(-1) - a.min(-1) < 16) & (lum > 52) & (lum < 230)   # his boots are near-black; the cast shadow and its glare are not
    band = np.zeros_like(shade)
    band[int(bot - (bot - top) * 0.12):] = True
    out = al.copy()
    out[shade & band] = 0
    return out


def light(im):
    """The hero's exposure (tools/lift.py): one gamma measured on his base, so no move is brighter than another."""
    global _g
    if _g is None:
        _g = gamma_of(Image.open(os.path.join(ROOT, "tools", "_gen", "hero_base", "base_cut.png")), 0.22)
    return lift(im, _g, px=1.6, sat=0.86)   # a worn cape, not a bright one


_g = None


def matte(f):
    """(rgb, alpha) of a frame: its own alpha where BiRefNet cut it, else the grey keyed out (older clips)."""
    im = Image.open(f)
    if im.mode == "RGBA":
        px = np.asarray(im)
        al = np.clip((px[..., 3].astype(int) - 30) * 255 // 215, 0, 255).astype(np.uint8)
        lab, n = ndi.label(al > 60)
        if n > 1:   # loose specks
            sz = ndi.sum(al > 60, lab, range(1, n + 1))
            al = np.where(np.isin(lab, [i + 1 for i, v in enumerate(sz) if v < sz.max() * 0.01]), 0, al).astype(np.uint8)
        return px[..., :3], al
    rgb = np.asarray(im.convert("RGB"))
    return rgb, unshadow(rgb, key_out(rgb))


def frames(d):
    out = []
    for f in sorted(glob.glob(os.path.join(d, "f*.png"))):
        out.append(matte(f))
    return out


def good_run(fr):
    """Frames from the start while he still looks like himself (size and colours of frame 0, inside the frame)."""
    ref = _stats(*fr[0])
    ok = []
    for rgb, al in fr:
        area, hist, black = _stats(rgb, al)
        ys, xs = np.nonzero(al > 128)
        inside = area > 0 and xs.min() > 2 and xs.max() < al.shape[1] - 3 and ys.min() > 2
        if not (inside and 0.6 < area / max(ref[0], 1) < 1.6 and np.abs(hist - ref[1]).sum() < 0.5):
            break
        ok.append((rgb, al))
    return ok


def place(fr, move, scale, ground):
    """Each frame scaled and set on the canvas: torso centre at the middle, the ground line FEET_PAD above the bottom."""
    W, H = CANVAS[move]
    out = []
    for rgb, al in fr:
        ys, xs = np.nonzero(al > 128)
        top, bot = ys.min(), ys.max()
        band = (ys > top + (bot - top) * 0.15) & (ys < top + (bot - top) * 0.55)
        cx = float(np.median(xs[band])) if band.any() else float(np.median(xs))
        im = Image.fromarray(np.dstack([rgb, al]), "RGBA")
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
        can = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        low = max(ground, float(bot))   # lying down he reaches below his standing line: lifted, not cut off
        can.alpha_composite(im, (round(W / 2 - cx * scale), round(H - FEET_PAD - low * scale)))
        out.append(can)
    return out


def loop(placed, n, move):
    """The best seamless cycle: frames i..j-1 where frame j matches frame i, resampled to n frames."""
    masks = [np.asarray(p.getchannel("A").resize((p.width // 4, p.height // 4))) > 128 for p in placed]
    def diff(a, b):
        return (masks[a] ^ masks[b]).sum() / max((masks[a] | masks[b]).sum(), 1)
    lo, hi = SPAN.get(move, (8, 24))
    cuts = [(diff(i, j), i, j) for i in range(0 if move in SPAN else WARM, len(masks)) for j in range(i + lo, min(i + hi + 1, len(masks)))]
    if not cuts:   # skip the start (WARM), where he gets going from standing
        return None, 1.0
    seam = min(c[0] for c in cuts)
    # among near-seamless cuts, the one where he moves most (the closest match is often the stretch where he barely strides)
    near = [c for c in cuts if c[0] <= (seam if move in SPAN else seam * 1.5 + 0.02)]   # a walk's whole cycle always strides: cleanest seam
    d, i, j = max(near, key=lambda c: np.mean([diff(c[1], k) for k in range(c[1], c[2])]))
    cyc = placed[i:j]
    print("    cycle", i, j)
    return [cyc[round(k * len(cyc) / n) % len(cyc)] for k in range(n)], d


def install(move):
    takes = sorted(glob.glob(os.path.join(SRC, move + ("*" if move in ("walk", "run") else "") + "__s*")))   # also the mid-stride takes (walkm/runm)
    forced = dict(BY_EYE, **dict(p.split(":") for p in os.environ.get("PICK", "").split(",") if ":" in p))
    best = None
    ys = np.nonzero(matte(os.path.join(SRC, "idle__s0", "f000.png"))[1] > 128)[0]
    scale, ground = FIG / float(ys.max() - ys.min()), float(ys.max())   # every clip shows him at the size of the base standing still
    for d in takes:
        tag = os.path.basename(d)
        if move in forced and forced[move] != tag:
            continue
        raw = frames(d)
        if len(raw) < 33:   # still rendering
            continue
        fr = good_run(raw)
        if len(fr) < (10 if move == "dead" else 12):
            print(f"  {move}/{tag}: only {len(fr)} good frames")
            continue
        placed = place(fr, move, scale, ground)
        if move == "dead":
            pick, score = [placed[round(k * (len(placed) - 1) / (N[move] - 1))] for k in range(N[move])], 0.0
        else:
            pick, score = loop(placed, N[move], move)
        print(f"  {move}/{tag}: {len(fr)} good frames, loop mismatch {score:.3f}")
        if pick and (best is None or score < best[0]):
            best = (score, tag, pick)
    if best is None:
        print(move, "no take passes")
        return False
    os.makedirs(OUT, exist_ok=True)
    for k, im in enumerate(best[2]):
        light(im).save(os.path.join(OUT, f"{move}_{k:02d}.png"))
    assert len(best[2]) == N[move]
    print(f"{move} -> {best[1]} ({N[move]} frames)")
    return True


if __name__ == "__main__":
    for m in sys.argv[1:] or ["idle", "run", "walk", "dead"]:
        install(m)
