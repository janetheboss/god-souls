"""Cuts the creature clips (tools/comfy/gen_foe_moves.py) into game frames on one canvas per creature.
Enemies: art/enemies/anim/<id>/{idle_0,walk_N,attack_N}.png + meta.json. Bosses: art/bosses_real/<id>/<phase>_<pose>_N.png +
frames.json (phase two and on, "broken", is the same frame burning from within, so both phases move alike). Summons and the
training dummy are single pictures: art/allies/real/.
REJECT lists takes that fail by eye. A creature is installed only when every move has a take.
Run: python tools/install_foes.py [id ...]
"""
import glob, json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, "comfy"))
from gen_foes import ENEMY, ALLY, BOSS
from paint_fx_real import noise
from lift import gamma_of, lift

ROOT = os.path.dirname(HERE)
KEYS, SRC = os.path.join(ROOT, "tools", "_gen", "foes"), os.path.join(ROOT, "tools", "_gen", "foe_moves_704")
REJECT = set()          # "id/move__sN"
HIT = {}                # "id/move": source frame of the blow, by eye
ALLY_KEY = {"bat": 1, "crow": 1, "dread_knight": 1, "soldier": 1, "succubus": 1, "void_lord": 1, "wraith": 1, "guardian": 3}           # summon: take picked by eye
SCREEN_H = {"gate_warden": 270, "forge_titan": 285, "heart_tree": 290, "storm_archon": 275, "god_king": 275}
GLOW = {"gate_warden": (1.0, 0.42, 0.10), "forge_titan": (1.0, 0.50, 0.12), "heart_tree": (0.95, 0.12, 0.16), "storm_archon": (0.45, 0.70, 1.0), "god_king": (0.75, 0.25, 1.0)}
N_WALK, N_ATTACK = 8, 8


def mask(im):
    return np.asarray(im.getchannel("A")) > 110


def diff(a, b):
    return (a ^ b).sum() / max((a | b).sum(), 1)


def load(d):
    """The clip's frames with matte haze and loose specks dropped."""
    out = []
    for f in sorted(glob.glob(os.path.join(d, "f*.png"))):
        a = np.asarray(Image.open(f).convert("RGBA")).copy()
        al = np.clip((a[..., 3].astype(float) - 30) * 255 / 215, 0, 255)
        lab, n = ndi.label(al > 60)
        if n > 1:
            sz = ndi.sum(np.ones_like(al), lab, range(1, n + 1))
            al[np.isin(lab, [i + 1 for i, s in enumerate(sz) if s < sz.max() * 0.02])] = 0
        a[..., 3] = al.astype(np.uint8)
        out.append(Image.fromarray(a))
    return out


def ok_run(fr):
    """Frames up to where the figure stops looking like itself (size jumps, or it leaves the picture)."""
    ref = mask(fr[0]).sum()
    good = []
    for i, f in enumerate(fr):
        m = mask(f)
        if not 0.55 < m.sum() / max(ref, 1) < 1.8 or m[:, :2].any() or m[:, -2:].any():
            break
        good.append(i)
    return good


def loop(fr, idx, n):
    """n frames of the cleanest cycle that really moves."""
    ms = {i: mask(fr[i])[::4, ::4] for i in idx}
    lo = 8 if len(idx) > 26 else 6
    cuts = [(diff(ms[i], ms[j]), i, j) for i in idx if i >= 4 for j in idx if lo <= j - i <= 24]
    if not cuts:
        return None
    seam = min(c[0] for c in cuts)
    _, i, j = max((c for c in cuts if c[0] <= seam * 1.4 + 0.02), key=lambda c: np.mean([diff(ms[c[1]], ms[k]) for k in range(c[1], c[2])]))
    return [i + round(k * (j - i) / n) for k in range(n)]


def takes(fid, move):
    for d in sorted(glob.glob(os.path.join(SRC, fid, move + "__s*"))):
        if f"{fid}/{os.path.basename(d)}" not in REJECT and os.path.exists(os.path.join(d, "meta.json")):
            fr = load(d)
            good = ok_run(fr)
            if len(good) >= len(fr) * 0.55:
                yield d, fr, good, json.load(open(os.path.join(d, "meta.json")))


def best(fid, move):
    """The take that moves the most among those that hold together."""
    c = [(max(diff(mask(t[1][0]), mask(t[1][i])) for i in t[2]), t) for t in takes(fid, move)]
    return max(c, key=lambda x: x[0])[1] if c else None


def strike(fid, move, fr, good):
    m0 = mask(fr[0])
    return min(HIT.get(f"{fid}/{move}", max(good[2:], key=lambda i: diff(m0, mask(fr[i])))), good[-1])


def spread(a, b, n):
    return [round(a + (b - a) * k / max(n - 1, 1)) for k in range(n)]


def assemble(sets, fig_h):
    """{pose: [(frame, meta), ...]} -> placed on one canvas at figure height fig_h; returns frames, size, anchor, figure size."""
    placed, box = {}, [1e9, 1e9, -1e9, -1e9]
    fig = None
    for pose, items in sets.items():
        for k, (im, meta) in enumerate(items):
            x, y, w, h = meta["box"]
            s = fig_h / h * meta["side"] / meta["size"]           # clip px -> game px
            u = meta["size"] / meta["side"]
            im2 = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
            ax, ay = (x + w / 2) * u * s, (y + h) * u * s         # the key's bottom centre
            bb = im2.getbbox()
            fig = (round(w * fig_h / h), round(fig_h))
            box = [min(box[0], bb[0] - ax), min(box[1], bb[1] - ay), max(box[2], bb[2] - ax), max(box[3], bb[3] - ay)]
            placed[(pose, k)] = (im2, ax, ay)
    W, H = int(box[2] - box[0]) + 4, int(box[3] - box[1]) + 4
    anchor = (round(-box[0]) + 2, round(-box[1]) + 2)
    out = {}
    for key, (im2, ax, ay) in placed.items():
        can = Image.new("RGBA", (W, H))
        can.paste(im2, (round(anchor[0] - ax), round(anchor[1] - ay)))
        out[key] = can
    return out, (W, H), anchor, fig


def burning(im, col, anchor, fig):
    """Phase two: scorched, with glowing cracks that sit on the body (noise fixed to the figure's box)."""
    a = np.asarray(im).astype(float) / 255
    h, w = a.shape[:2]
    veins = np.exp(-((np.abs(noise(h, w, (h / fig[1] * 7, w / fig[1] * 7), 4, seed=77) - 0.5) * 2) / 0.055) ** 2)
    lum = a[..., :3] @ [0.299, 0.587, 0.114]
    v = veins * np.clip(1.25 - lum * 1.1, 0.2, 1) * (a[..., 3] > 0.5)
    g = np.clip(v * 0.95 + ndi.gaussian_filter(v, 5) * 0.8, 0, 1)[..., None]
    rgb = a[..., :3] * 0.82
    rgb = rgb * (1 - g * 0.6) + np.array(col) * g * 1.15 + (v ** 3)[..., None] * 0.35
    return Image.fromarray((np.dstack([np.clip(rgb, 0, 1), a[..., 3]]) * 255).astype(np.uint8))


def key_item(fid, t):
    return t[1][0], t[3]


def enemy(fid):
    w, a = best(fid, "walk"), best(fid, "attack")
    cyc = loop(w[1], w[2], N_WALK) if w else None
    if not (w and a and cyc):
        print("SKIP", fid, "walk" if not (w and cyc) else "", "attack" if not a else ""); return
    hit = strike(fid, "attack", a[1], a[2])
    wind = spread(1, hit, 5)
    pick = wind + spread(hit, a[2][-1], 4)[1:]
    sets = {"idle": [key_item(fid, w)], "walk": [(w[1][i], w[3]) for i in cyc], "attack": [(a[1][i], a[3]) for i in pick]}
    key_w, key_h = w[3]["box"][2:]
    out, size, anchor, fig = assemble(sets, min(230.0, 400.0 * key_h / key_w))
    d = os.path.join(ROOT, "art", "enemies", "anim", fid)
    os.makedirs(d, exist_ok=True)
    g = gamma_of(out[("idle", 0)])
    for (pose, k), im in out.items():
        lift(im, g).save(os.path.join(d, f"{pose}_{k}.png"))
    json.dump({"size": size, "anchor": anchor, "fig": fig, "walk": N_WALK, "attack": len(pick), "hit": 4}, open(os.path.join(d, "meta.json"), "w"))
    print("ok", fid, size, "hit", hit)


def still(fid):
    """The key painting itself, for the game's own lean-and-lunge motion: shown until the creature's clips are in (anim/ wins)."""
    from gen_foe_moves import KEY
    im = Image.open(os.path.join(KEYS, f"{fid}__{KEY.get(fid, 0)}.png")).convert("RGBA")
    d = os.path.join(ROOT, "art", "enemies", "real")
    h = Image.open(os.path.join(d, fid + "_0.png")).height   # the game scales by picture height: keep each creature's size
    im = im.resize((round(im.width * h / im.height), h), Image.LANCZOS)
    im = lift(im, gamma_of(im))
    for k in range(4):
        im.save(os.path.join(d, f"{fid}_{k}.png"))


def boss(fid):
    t = {m: best(fid, m) for m in ("idle", "walk", "cast", "bash", "hurt") + (("slam",) if fid == "gate_warden" else ())}
    cyc = {m: loop(t[m][1], t[m][2], N_WALK) for m in ("idle", "walk") if t[m]}
    if not all(t.values()) or not all(cyc.values()) or len(cyc) < 2:
        print("SKIP", fid, [m for m in t if not t[m]], cyc); return
    it = lambda m, idx: [(t[m][1][i], t[m][3]) for i in idx]
    sets = {m: it(m, cyc[m]) for m in cyc}
    for m, wn, hn in (("cast", 4, 3), ("bash", 3, 2), ("slam", 4, 3)):
        if m in t:
            h = strike(fid, m, t[m][1], t[m][2])
            hit = "slam_hit" if m == "slam" else m
            sets[m + "_wind"], sets[hit] = it(m, spread(2, max(h - 3, 3), wn)), it(m, spread(h - 1, min(h + 4, t[m][2][-1]), hn))
    h = strike(fid, "hurt", t["hurt"][1], t["hurt"][2])
    sets["hurt"] = it("hurt", [h])
    out, size, anchor, fig = assemble(sets, 380.0)
    d = os.path.join(ROOT, "art", "bosses_real", fid)
    for f in glob.glob(os.path.join(d, "*.png")) + glob.glob(os.path.join(d, "*.import")):   # the older repaint this tool replaces (kept in git)
        os.remove(f)
    g = gamma_of(out[("idle", 0)], 0.36)
    for (pose, k), im in out.items():
        im = lift(im, g)
        im.save(os.path.join(d, f"sealed_{pose}_{k}.png"))
        burning(im, GLOW[fid], anchor, fig).save(os.path.join(d, f"broken_{pose}_{k}.png"))
    json.dump({"frames": {p: len(v) for p, v in sets.items()}, "size": size, "anchor": anchor, "fig_h": fig[1], "screen_h": SCREEN_H[fid]},
              open(os.path.join(d, "frames.json"), "w"), indent=1)
    print("ok", fid, size, {p: len(v) for p, v in sets.items()})


def ally(aid):
    from install_world_real import fit
    im = Image.open(os.path.join(KEYS, f"{aid}__{ALLY_KEY.get(aid, 0)}.png")).convert("RGBA")
    p = os.path.join(ROOT, "art", "allies", "real", aid + ".png")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im = fit(im, h=260, w=360)
    lift(im, gamma_of(im)).save(p)


if __name__ == "__main__":
    if sys.argv[1:] == ["stills"]:
        for i in ENEMY:
            still(i)
        sys.exit(print("ok", len(ENEMY), "stills"))
    for i in sys.argv[1:] or [*ENEMY, *BOSS, *ALLY]:
        (enemy if i in ENEMY else boss if i in BOSS else ally)(i)
