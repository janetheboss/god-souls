"""Cuts the painted attack clips (tools/comfy/gen_hero_attacks.py -> tools/_gen/hero_i2v/<weapon>/<move>/) into game frames:
the flat grey background keyed out (only grey joined to the frame's border, so steel inside the figure stays), scaled back to
the hero sheet's pixel size (the start image's own scale), cropped, and written to art/hero/<weapon>_paint/<move>_NN.png.
index.json: per move {"n": frames, "hit": frame of the strike, "feet": [[x, y] per frame]} (his feet in each frame, so
player.gd stands every frame on the same spot as the rig frames). The strike is the frame reaching farthest ahead.
Run: python tools/install_hero_attacks.py [weapon ...]
"""
import glob, json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "_gen", os.environ.get("HERO_I2V", "hero_i2v"))   # hero_i2v_real: the realistic hero
SUFFIX = os.environ.get("PAINT_SUFFIX", "_paint")   # art/hero/<w><SUFFIX>/
SKIP = {"sword_slash", "_fast"}   # the first test clip (copied in as sword/dash), rejected fast takes


def key_out(rgb):
    """Alpha for one frame: background = near the border's grey and joined to the border."""
    a = rgb.astype(float)
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    bg = np.median(border, 0)
    dist = np.abs(a - bg).max(-1)
    near = dist < 22
    lab, _ = ndi.label(near)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    back = np.isin(lab, edge[edge > 0])
    hole, n = ndi.label(near & ~back & (dist < 14))   # background shut in by the figure: inside a drawn bow, between arm and body
    if n:
        sizes = ndi.sum(np.ones_like(hole), hole, range(1, n + 1))
        back |= np.isin(hole, [i + 1 for i, s in enumerate(sizes) if s >= 300])
    fg = ~back
    lab, n = ndi.label(fg)
    if n:   # specks of noise in the background go
        sizes = ndi.sum(fg, lab, range(1, n + 1))
        fg = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= 60])
    fg = ndi.binary_opening(fg, np.ones((3, 3)))   # thin streaks the model leaves behind a swing
    soft = np.clip(ndi.gaussian_filter(fg.astype(float), 0.6) * 1.15, 0, 1)
    return (soft * 255).astype(np.uint8)


def _stats(rgb, al):
    """Silhouette area, colour histogram (4 levels per channel) and near-black share of the figure."""
    fg = al > 128
    px = rgb[fg]
    if px.shape[0] == 0:
        return 0, np.zeros(64), 1.0
    q = (px // 64).astype(int)
    h = np.bincount(q[:, 0] * 16 + q[:, 1] * 4 + q[:, 2], minlength=64).astype(float)
    return fg.sum(), h / h.sum(), float((px.max(1) < 30).mean())


def _ok(rgb, al, ref):
    """A frame passes when it still looks like him: about his size, his colours, no black slabs, not cut by the frame."""
    area, hist, black = _stats(rgb, al)
    ys, xs = np.nonzero(al > 128)
    if area == 0 or xs.min() <= 2 or ys.min() <= 2 or xs.max() >= al.shape[1] - 3 or ys.max() >= al.shape[0] - 3:
        return False
    lo, hi = (0.65, 1.45) if SUFFIX == "_paint" else (0.5, 2.0)   # the realistic hero is slimmer: his weapon swings change his area more
    return (lo < area / ref[0] < hi and np.abs(hist - ref[1]).sum() < 0.45 and black < ref[2] + 0.12)   # clips darken a little


KEEP = 16   # frames per move: wind-up, strike, follow-through (every accepted take has 16 good frames)


def take(md):
    """All frames of one clip: [(rgb, alpha, passes)], frame 0 (the start image) is the reference."""
    files = sorted(glob.glob(os.path.join(md, "f*.png")))
    if len(files) < 9:
        return []
    frames = []
    for f in files:
        rgb = np.asarray(Image.open(f).convert("RGB"))
        al = key_out(rgb)
        if SUFFIX != "_paint":   # the realistic clips paint a floor shadow under him
            from install_hero_moves import unshadow
            al = unshadow(rgb, al)
        frames.append((rgb, al))
    ref = _stats(*frames[0])
    out = []
    for i in range(1, len(frames)):
        rgb, al = frames[i]
        ok = _ok(rgb, al, ref) and _iou(frames[i - 1][1], al) >= (0.55 if SUFFIX == "_paint" else 0.4)   # a jump between neighbours is the model swapping him out
        out.append((rgb, al, ok))
    return out, frames[0][1]


def _iou(a, b):
    a, b = a > 128, b > 128
    return (a & b).sum() / max((a | b).sum(), 1)


def motion(fr, a0):
    """How far the take leaves its start pose: the most any passing frame's silhouette differs from it (1 - IoU)."""
    m0 = a0 > 128
    best = 0.0
    for rgb, al, ok in fr:
        if ok:
            m = al > 128
            best = max(best, 1.0 - (m & m0).sum() / max((m | m0).sum(), 1))
    return best


# Takes that pass the numbers but fail by eye (move__sN folder names, per weapon)
REJECT = {"spear": {"thrust1__s7",         # his torso melts into the cape
                    "thrust1__s11",        # snaps between two poses mid-clip
                    "thrust2__s6"},        # the spearhead melts into a white smear
          "hammer": {"quake__s11",         # the jump: he leaves the frame, the maul alone stays
                     "slam__s8"},          # the hammer head breaks into grey debris on impact
          "bow": {"shoot__s17",            # he turns into a smaller, different archer mid-clip
                  "shoot__s16",            # only lowers the bow: no draw, no release
                  "shoot__s14",            # his armour lightens and the cape turns into a flying ribbon
                  "shoot__s18"},           # jumps into a smaller, different figure mid-clip
          "gun": {"shot__s13",             # stands still, then becomes another figure
                  "shot__s19"},            # a different coat and figure, smoke blobs drifting off him
          "daggers": {"stab1__s7"},        # he turns his back and the blades vanish
          "claws": {"rake2__s6"}}          # he turns into another armoured figure   # passes the numbers, but his torso melts into the cape (seen by eye)
REJECT_REAL = {   # by-eye rejects among the realistic hero's second-pass takes (the first pass's list is in git history)
    "gun": {"shot__s0",            # a green spark, the pistol grows long
            "special__s0",         # a white smoke cloud fills the frame
            "special__s2"},        # ends in a white blast, the gun turns white
    "claws": {"rake1__s0",         # turns to face the camera, arms spread
              "rake2__s0",         # raises a bare fist, no blades
              "special__s0",       # a white smear
              "rake3__s1",         # a hunched walk, s0 slashes into a crouch
              "dash__s1"},         # a claw breaks off mid-lunge
    "hammer": {"slam__s0",         # lifts it overhead and never brings it down
               "slam__s2", "slam__s3",   # the same: lifted and held
               "swing__s0",        # the hammer grows a second head, he spins to face the camera
               "swing__s1",        # barely moves, then the head doubles
               "swing__s3",        # drags it along the floor
               "swing__s4",        # the hammer grows a second head
               "quake__s1",        # swings it up, no smash (s0 smashes)
               "special__s1",      # the head becomes a giant drum
               "dash__s0"},        # a stiff push; s1 swings up from the floor
    "sword": {"cut1__s1",          # the blade grows into a giant red slab
              "cut2__s0",          # turns his back to the camera
              "special__s0",       # barely moves
              "special__s1", "special__s2", "special__s3",   # weak turns; s4 spins with the cape flaring
              "cut2__s1"},         # the blade turns red and long
    "bow": {"special__s0"},        # tips the bow flat, the string vanishes
    "spear": {"thrust1__s1",       # stabs upward at an angle; s0 stays level
              "thrust2__s4",       # zooms in (s3 too; it fails the size check)
              "sweep__s4",         # zooms in on a crouch
              "thrust2__s5", "sweep__s5",   # stands still (no-zoom negative froze him)
              "thrust2__s6",       # zooms in
              "sweep__s6"},        # lifts the spear, no sweep
    "daggers": {"stab1__s0",       # turns to face the camera, arms spread
                "stab2__s0",       # twists away, blurred
                "stab2__s1",       # spins into a blur, then holds a long sword
                "stab2__s3"},      # the blade grows to a short sword
}
HIT_AT = {"hammer/slam": 13}   # the hammer is overhead at the farthest pose; it lands on the floor here
TRIM_AT_HIT = {"gun/shot", "gun/special"}   # after the shot the take's figure shrinks; he holds the aim instead (Player.GUN_AIM_HOLD)
COMBO = {"sword": ("cut1", "cut2", "cut3"), "spear": ("thrust1", "thrust2", "sweep"), "hammer": ("slam", "swing", "quake"),
         "daggers": ("stab1", "stab2", "stab3"), "claws": ("rake1", "rake2", "rake3"), "bow": ("shoot",), "gun": ("shot",)}   # player.gd MELEE_RIG / PAINT_COMBO
MIN_MOTION = 0.3
DRIFT = 30.0   # sheet px he may move off his spot in a clip   # below this he is just standing there (a take that "passes" by not attacking)


def install(weapon):
    d = os.path.join(SRC, weapon)
    out = os.path.join(ROOT, "art", "hero", weapon + SUFFIX)
    index = {}
    moves = {}
    for md in sorted(glob.glob(os.path.join(d, "*", ""))):   # move/ and move__sN/ are takes of one move
        moves.setdefault(os.path.basename(os.path.dirname(md)).split("__")[0], []).append(md)
    for move, takes in sorted(moves.items()):
        best = []
        for md in takes:
            got = take(md)
            if not got:
                continue
            fr, a0 = got
            good = [i for i, f in enumerate(fr) if f[2]]
            mo = motion(fr, a0)
            print(f"  {weapon}/{os.path.basename(os.path.dirname(md))}: {len(good)}/{len(fr)} frames pass, motion {mo:.2f}")
            if os.path.basename(os.path.dirname(md)) in (REJECT if SUFFIX == "_paint" else REJECT_REAL).get(weapon, ()):
                continue
            if mo >= MIN_MOTION and len(good) >= (16 if SUFFIX == "_paint" else 12) and len(good) > len(best):   # mostly him, and really moving
                best, best_fr, best_md, best_a0 = good, fr, md, a0
        if len(best) < 6:
            print(weapon, move, "no take passes: stays on the rig")
            continue
        print(f"  -> {weapon}/{os.path.basename(os.path.dirname(best_md))}")
        pick = [best[round(i * (len(best) - 1) / (KEEP - 1))] for i in range(KEEP)] if len(best) > KEEP else best
        own = os.path.join(best_md, "meta.json")   # a take's own framing; the first takes used the weapon's
        meta = json.load(open(own if os.path.exists(own) else os.path.join(d, "meta.json")))
        s, pad, feet = meta["scale"], meta["pad"], meta["feet"]
        fx, fy = pad[0] + feet[0] * s, pad[1] + feet[1] * s       # his feet in the 512 px frame
        os.makedirs(out, exist_ok=True)
        rec = {"n": 0, "feet": [], "reach": [], "tip": []}
        r0 = np.nonzero(best_a0.max(1) > 128)[0]
        band0 = best_a0[r0[-1] - max(4, int((r0[-1] - r0[0]) * 0.08)):r0[-1] + 1] > 128
        fx0_feet = float(np.median(np.nonzero(band0)[1]))   # his feet in the start frame
        for i in pick:
            rgb, al, _ = best_fr[i]
            im = Image.fromarray(np.dstack([rgb, al]), "RGBA")
            bb = im.getbbox()
            im = im.crop(bb)
            im = im.resize((max(1, round(im.width / s)), max(1, round(im.height / s))), Image.LANCZOS)
            im.save(os.path.join(out, f"{move}_{rec['n']:02d}.png"))
            rows = np.nonzero(al.max(1) > 128)[0]   # where his feet are now (the bottom band of the figure)
            band = al[rows[-1] - max(4, int((rows[-1] - rows[0]) * 0.08)):rows[-1] + 1] > 128
            drift = (float(np.median(np.nonzero(band)[1])) - fx0_feet) / s if band.any() else 0.0
            hold = drift - float(np.clip(drift, -DRIFT, DRIFT))   # a step is fine; walking off is not: keep him near his spot
            rec["feet"].append([round((fx - bb[0]) / s + hold, 1), round((fy - bb[1]) / s, 1)])
            cols = np.nonzero(al.max(0) > 128)[0]
            rec["reach"].append(round((cols[-1] - fx) / s, 1))
            ys = np.nonzero(al[:, cols[-1]] > 128)[0]
            rec["tip"].append([rec["reach"][-1], round((float(ys.mean()) - fy) / s, 1)])   # the front-most point, from his feet
            rec["n"] += 1
        r = rec["reach"]
        a0 = best_a0 > 128
        far = [1.0 - ((best_fr[i][1] > 128) & a0).sum() / max(((best_fr[i][1] > 128) | a0).sum(), 1) for i in pick]
        rec["hit"] = int(np.argmax(far[: max(3, int(len(far) * 0.7))]))   # the extreme pose (farthest from the start), before the recovery
        if SUFFIX != "_paint" and f"{weapon}/{move}" in HIT_AT:   # by eye: the farthest pose is not the blow
            rec["hit"] = HIT_AT[f"{weapon}/{move}"]
        if SUFFIX != "_paint" and f"{weapon}/{move}" in TRIM_AT_HIT:   # ends on the strike: the game holds it
            for k in range(rec["hit"] + 1, rec["n"]):
                os.remove(os.path.join(out, f"{move}_{k:02d}.png"))
            rec["n"] = rec["hit"] + 1
            for key in ("feet", "reach", "tip"):
                rec[key] = rec[key][:rec["n"]]
        index[move] = rec
        print(weapon, move, rec["n"], "frames, hit", rec["hit"], "reach", r[rec["hit"]])
    missing = [m for m in COMBO.get(weapon, ()) if m not in index]
    if missing:   # the game plays a combo all painted or all rigged: an incomplete set would never show
        print(weapon, "combo incomplete", missing, "- not installed, stays on the rig")
        import shutil
        shutil.rmtree(out, ignore_errors=True)
        return {}
    if index:
        json.dump(index, open(os.path.join(out, "index.json"), "w"), indent=0)
    for k, v in index.items():   # self-check: every frame has its feet, the strike sits inside the clip
        assert len(v["feet"]) == v["n"] and 0 <= v["hit"] < v["n"], (weapon, k)
    return index


if __name__ == "__main__":
    ws = sys.argv[1:] or [w for w in sorted(os.listdir(SRC)) if os.path.isdir(os.path.join(SRC, w)) and w not in SKIP]
    for w in ws:
        if os.path.exists(os.path.join(SRC, w, "meta.json")):
            install(w)
