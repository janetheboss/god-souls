"""Cuts the creature clips (tools/comfy/gen_foe_moves.py) into game frames on one canvas per creature.
Enemies: art/enemies/anim/<id>/{idle_0,walk_N,attack_N}.png + meta.json. Bosses: art/bosses_real/<id>/<phase>_<pose>_N.png +
frames.json (phase two and on, "broken", is the same frame burning from within, so both phases move alike). Summons and the
training dummy are single pictures: art/allies/real/.
REJECT lists takes that fail by eye. A creature is installed only when every move has a take.
Run: python tools/install_foes.py [id ...]
"""
import glob, json, math, os, re, sys
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, "comfy"))
from gen_foes import ENEMY, ALLY, BOSS, BOSS2
from paint_fx_real import noise
from lift import gamma_of, lift

ROOT = os.path.dirname(HERE)
KEYS, SRC = os.path.join(ROOT, "tools", "_gen", "foes"), os.path.join(ROOT, "tools", "_gen", "foe_moves_704")
REJECT = set()          # "id/move__sN"
HIT = {}                # "id/move": source frame of the blow, by eye
# Cut by eye: id -> {pose: ["take:first-last*count", ...]}; poses not listed are cut automatically. Enemies: walk, attack, and
# "hit" = the strike's index in attack. first > last plays it backwards.
SEQ = {
    # enemies: "attack" winds up to frame `hit`, then follows through
    # walks that grow towards the camera, drop the weapon or leap use their good steps there and back
    "forge_cultist": {"walk": ["walk__s0:1-12*4", "walk__s0:12-1*4"], "attack": ["attack__s1:2-10*4", "attack__s1:12-22*4"], "hit": 4},
    "gate_hound": {"walk": ["stride__s0:4-48*12"]},
    "thorn_crawler": {"walk": ["stride__s0:4-20*8"]},
    "lava_hound": {"walk": ["pwalk__s0:0-32*12"], "attack": ["attack__s0:6-15*4", "attack__s0:18-24*4"], "hit": 4},
    "soulforge_mage": {"walk": ["walk__s0:0-12*4", "walk__s0:12-0*4"]},
    "spore_shaman": {"walk": ["walk__s0:1-15*4", "walk__s0:15-1*4"], "attack": ["attack__s0:9-18*4", "attack__s0:20-24*4"], "hit": 4},
    "root_stalker": {"attack": ["attack__s0:3-10*4", "attack__s0:12-22*4"], "hit": 4},
    "astral_sentinel": {"walk": ["walk__s0:1-10*4", "walk__s0:10-1*4"], "attack": ["attack__s0:2-8*4", "attack__s0:11-24*4"], "hit": 4},
    "gilded_lancer": {"attack": ["attack__s0:4-11*4", "attack__s0:14-24*4"], "hit": 4},
    "void_acolyte": {"walk": ["walk__s0:0-3*4", "walk__s0:3-0*4"], "attack": ["pattack__s0:0-17*5", "pattack__s0:21-30*4"], "hit": 5},
    "throne_guard": {"walk": ["walk__s0:1-14*4", "walk__s0:14-1*4"], "attack": ["attack__s0:2-7*4", "attack__s0:9-11*3"], "hit": 4},   # from 12 the shield melts
    "forge_sentinel": {"walk": ["walk__s1:0-12*4", "walk__s1:12-0*4"]},
    "bramble_brute": {"attack": ["attack__s1:11-18*4", "attack__s1:19-24*4"], "hit": 4},
    "shade_stalker": {"attack": ["attack__s1:4-11*4", "attack__s1:13-22*4"], "hit": 4},
    "fallen_champion": {"walk": ["walk__s0:2-16*4", "walk__s0:16-2*4"], "attack": ["attack__s0:3-10*4", "attack__s0:13-22*4"], "hit": 4},
    "voidbeast": {"walk": ["walk__s1:1-16*4", "walk__s1:16-1*4"], "attack": ["pattack__s0:0-17*4", "pattack__s0:21-30*4"], "hit": 4},
    "ash_thrall": {"attack": ["pattack__s0:0-0*1", "pattack__s0:9-17*3", "pattack__s0:21-30*4"], "hit": 4},
    "cinder_archer": {"attack": ["attack__s0:8-22*5", "attack__s0:23-24*2"], "hit": 5},   # stands his ground: barely steps in any take
    "chain_warden": {"attack": ["attack__s0:3-10*4", "attack__s0:13-18*4"], "hit": 5},
    "soul_wraith": {"walk": ["stride__s0:12-44*10"], "attack": ["attack__s0:9-15*4", "attack__s0:17-24*5"], "hit": 4},
    "cursed_sentinel": {"walk": ["walk__s1:2-26*4", "walk__s1:26-2*4"], "attack": ["pattack__s1:0-17*5", "pattack__s1:21-30*4"], "hit": 5},
    "spawnling": {"attack": ["attack__s0:3-9*4", "attack__s0:12-21*4"], "hit": 4},
    "infernal_slime": {"attack": ["attack__s0:6-15*4", "attack__s0:18-24*4"], "hit": 4},
    "soul_leaper": {"walk": ["walk__s1:2-28*4", "walk__s1:28-2*4"], "attack": ["pattack__s0:2-17*4", "pattack__s0:21-30*4"], "hit": 4},
    "gate_warden": {"cast_wind": ["cast__s1:6-14*8"], "cast": ["cast__s1:15-20*6"],
                    "slam_wind": ["cast__s0:14-28*8"], "slam_hit": ["hurt__s0:24-31*6"],   # his mightiest chop is in the clip meant for "hurt"
                    "bash_wind": ["slam__s1:17-30*7"], "bash": ["bash__s1:18-26*5"], "hurt": ["hurt__s0:22-22*1"]},
    "forge_titan": {"walk": ["walk__s1:1-27*8"], "cast_wind": ["pattack__s1:3-17*8"], "cast": ["pattack__s1:20-26*6"],   # raised, then the same way down
                    "bash_wind": ["hurt__s0:14-21*7"], "bash": ["hurt__s0:24-27*4"], "hurt": ["cast__s0:20-20*1"]},
    "heart_tree": {"walk": ["walk__s1:0-4*4", "walk__s1:4-0*4"], "cast_wind": ["cast__s0:6-24*8"], "cast": ["cast__s0:27-18*6"],
                   "bash_wind": ["hurt__s0:8-14*7"], "bash": ["bash__s0:15-15*1", "bash__s0:18-18*1"], "hurt": ["hurt__s0:12-12*1"]},
    "storm_archon": {"walk": ["walk__s1:2-14*4", "walk__s1:14-2*4"], "cast_wind": ["pattack__s1:3-17*8"], "cast": ["pattack__s1:20-27*6"],   # he hovers
                     "bash_wind": ["pattack__s1:6-16*7"], "bash": ["pattack__s1:21-24*4"], "hurt": ["walk__s1:20-20*1"]},   # bash smears his sword
    "god_king": {"walk": ["walk__s1:1-7*4", "walk__s1:7-1*4"], "cast_wind": ["cast__s0:2-28*8"], "cast": ["cast__s0:26-6*6"],   # the staff goes up, then strikes the floor
                 "bash_wind": ["bash__s0:1-9*7"], "bash": ["bash__s0:11-19*6"], "hurt": ["hurt__s0:19-19*1"]},
}
# Walks led by a drawn skeleton (tools/comfy/gen_foe_pose.py): one exact cycle of 24 frames, so every other one loops cleanly
POSED = ("ash_thrall", "cinder_archer", "chain_warden", "cursed_sentinel", "soul_leaper", "voidbeast", "forge_cultist", "ash_archer", "forge_sentinel", "soulforge_mage", "spore_shaman",
         "astral_sentinel", "gilded_lancer", "seraph_knight", "void_acolyte", "throne_guard", "shade_stalker", "fallen_champion", "gate_warden", "forge_titan", "heart_tree", "god_king")
for _f in POSED:
    if os.path.exists(os.path.join(SRC, _f, "pwalk__s0", "meta.json")):
        SEQ.setdefault(_f, {})["walk"] = [f"pwalk__s{1 if _f == 'spore_shaman' else 0}:8-30*12"]   # his first take walked off with the ground
ALLY_KEY = {"bat": 1, "crow": 1, "dread_knight": 1, "soldier": 1, "succubus": 1, "void_lord": 1, "wraith": 1, "guardian": 3}           # summon: take picked by eye
SCREEN_H = {"gate_warden": 270, "forge_titan": 285, "heart_tree": 232, "storm_archon": 275, "god_king": 275}
GLOW = {"gate_warden": (1.0, 0.42, 0.10), "forge_titan": (1.0, 0.50, 0.12), "heart_tree": (0.95, 0.12, 0.16), "storm_archon": (0.45, 0.70, 1.0), "god_king": (0.75, 0.25, 1.0)}
N_WALK, N_ATTACK = 8, 8


def mask(im):
    return np.asarray(im.getchannel("A")) > 110


def diff(a, b):
    return (a ^ b).sum() / max((a | b).sum(), 1)


GROUND = {"heart_tree": 40, "forge_sentinel": 10, "spore_shaman": 10}   # px a foot may reach past the leg above it


def no_ground(fid, a, al):
    """Painted ground stuck to the feet: in the lowest band only what stands under a leg stays, minus red cloth or moss."""
    if fid not in GROUND:
        return
    ys = np.nonzero((al > 128).any(1))[0]
    top = ys.max() - int((ys.max() - ys.min()) * (0.14 if fid == "heart_tree" else 0.09))
    legs = ndi.binary_dilation((al[top - 10:top] > 128).all(0), iterations=GROUND[fid])
    c = a[top:, :, :3].astype(int)
    bad = np.broadcast_to(~legs, c.shape[:2]).copy()
    if fid == "forge_sentinel":
        bad |= (c[..., 0] > c[..., 1] * 1.3) & (c[..., 0] > c[..., 2] * 1.15)
    elif fid == "spore_shaman":
        bad |= (c[..., 1] >= c[..., 0] * 0.8) & (c[..., 1] > c[..., 2] * 1.2) | (np.ptp(c, axis=-1) < 28)   # and its pale rim
    al[top:][bad] = 0


WHITE_BLADE = ("cursed_sentinel/pattack__s1", "storm_archon/pattack__s1")   # their swords came out as flat white shapes


def steel(a, al):
    """Flat white blades shaded as steel: a dark fuller down the middle, bright edges."""
    c = a[..., :3].astype(int)
    m = ndi.binary_opening((c.min(-1) > 176) & (np.ptp(c, axis=-1) < 34) & (al > 100), np.ones((3, 3)))
    lab, n = ndi.label(m)
    for i in range(1, n + 1):
        b = lab == i
        if b.sum() < 260:          # glints on the armour stay
            continue
        b = ndi.binary_dilation(b, iterations=3) & (c.min(-1) > 110) & (al > 60)
        t = ndi.distance_transform_edt(b)
        k = np.clip(t / max(np.percentile(t[b], 92), 1), 0, 1)
        shade = 168 - 96 * k + 26 * (ndi.gaussian_filter(np.random.default_rng(5).random(k.shape), 2.0) - 0.5) * 6
        a[..., :3][b] = np.clip(np.stack([shade * 0.97, shade, shade * 1.05], -1), 30, 215)[b].astype(np.uint8)


def load(d):
    """The clip's frames with matte haze and loose specks dropped."""
    out = []
    for f in sorted(glob.glob(os.path.join(d, "f*.png"))):
        a = np.asarray(Image.open(f).convert("RGBA")).copy()
        al = np.clip((a[..., 3].astype(float) - 30) * 255 / 215, 0, 255)
        off = np.abs(a[..., :3].astype(int) - 127).max(-1)
        flat = (off <= 3) & (al > 0)   # the clip's grey backdrop left in gaps of a robe
        lab, n = ndi.label(ndi.binary_opening(flat, np.ones((3, 3))))
        if n:
            sz = ndi.sum(np.ones_like(al), lab, range(1, n + 1))
            core = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s >= 60])
            al[ndi.binary_dilation(ndi.binary_dilation(core, iterations=12, mask=off <= 30), iterations=2)] = 0   # and its soft edge, never far from the core
        no_ground(os.path.basename(os.path.dirname(os.path.normpath(d))), a, al)
        if os.path.normpath(d).replace(os.sep, "/").endswith(WHITE_BLADE):
            steel(a, al)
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


_clips = {}


def bent(im, how, ph, meta):
    """One frame of a movement no clip gave: the painting itself bent. squash: a slime heaving along; drift: a shroud rippling;
    flap: wings beating about the shoulders. ph: 0-1 round the cycle."""
    a = np.asarray(im).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255
    H, W = a.shape[:2]
    u = meta["size"] / meta["side"]
    x0, y0, w, h = [v * u for v in meta["box"]]
    cx, foot = x0 + w / 2, y0 + h
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    s = np.sin(2 * np.pi * ph)
    up = np.clip((foot - yy) / h, 0, 1.2)                      # 0 at the feet, 1 at the head
    sx, sy = xx, yy
    if how == "squash":
        ky, kx = 0.97 + 0.09 * s, 1 - 0.075 * s
        lean = 0.10 * np.sin(2 * np.pi * (ph - 0.2)) * h * up ** 1.4
        sy = foot - (foot - yy) / ky
        sx = cx + (xx - cx - lean) / kx - 0.018 * w * np.sin(2 * np.pi * (ph + up * 1.3)) * (1 - up)
    elif how == "drift":
        low = np.clip(1 - up, 0, 1) ** 1.3
        sx = xx - w * (0.085 * np.sin(2 * np.pi * (ph + up * 1.1)) * low + 0.012 * s)
        sy = yy - h * 0.02 * np.sin(2 * np.pi * ph)
    elif how == "flap":
        side = (xx - cx) / (w / 2)
        out = np.clip((np.abs(side) - 0.24) / 0.76, 0, 1) * np.clip((up - 0.42) / 0.16, 0, 1)
        sy = yy - h * (0.20 * s * out ** 1.25 + 0.02 * np.cos(2 * np.pi * ph))
        sx = xx + np.sign(side) * w * 0.05 * (1 - np.cos(2 * np.pi * ph)) * out - w * 0.02 * np.sin(2 * np.pi * (ph + up)) * np.clip(0.45 - up, 0, 1)
    elif how == "rear":                                        # ph -1: drawn back and up; +1: thrown forward and down
        b = np.clip(up, 0, 1.2) ** 1.6
        sx = xx - w * 0.17 * ph * b
        sy = foot - (foot - yy) / (1 + (0.075 * -ph if ph < 0 else -0.06 * ph)) - h * 0.05 * max(ph, 0) * b * np.clip((xx - cx) / w * 2, 0, 1)
    elif how == "breathe":                                     # the chest fills, the weight shifts, the head follows late
        chest = np.exp(-((up - 0.62) / 0.24) ** 2)
        sx = cx + (xx - cx) / (1 + 0.032 * s * chest) - w * 0.012 * np.sin(2 * np.pi * (ph - 0.15)) * up ** 1.5
        sy = foot - (foot - yy) / (1 + 0.016 * s * np.clip(up * 1.6, 0, 1))
    elif how == "robe":                                        # drift, stronger at the hem and with a slow sway above
        low = np.clip(1 - up * 0.95, 0, 1) ** 1.2
        sx = xx - w * (0.075 * np.sin(2 * np.pi * (ph + up * 1.2)) * low + 0.014 * np.sin(2 * np.pi * ph) * up)
        sy = yy - h * (0.012 * np.sin(2 * np.pi * (ph + 0.2)) + 0.012 * np.sin(2 * np.pi * (ph + (xx - cx) / w * 1.5)) * low)
    elif how == "coil":                                        # a long body: a wave runs along it
        sy = yy - h * 0.035 * np.sin(2 * np.pi * (ph - (xx - cx) / w * 0.9)) * np.clip(0.3 + up, 0, 1)
        sx = xx - w * 0.022 * np.sin(2 * np.pi * (ph + up * 0.8)) * up
    elif how == "crawl":                                       # many legs: each lifts in its turn, the body rides above them
        legs = np.clip((0.62 - up) / 0.5, 0, 1)
        lift_ = np.clip(np.sin(2 * np.pi * (ph + (xx - cx) / w * 1.9)), 0, 1)
        sy = yy + h * (0.06 * lift_ * legs + 0.014 * np.sin(4 * np.pi * ph) * (1 - legs))
        sx = xx - w * 0.022 * np.sin(2 * np.pi * (ph + (xx - cx) / w * 1.9) + 1.2) * legs
    out4 = np.dstack([ndi.map_coordinates(a[..., c], [sy, sx], order=1, mode="constant") for c in range(4)])
    out4[..., :3] /= np.maximum(out4[..., 3:], 1) / 255
    return Image.fromarray(np.clip(out4, 0, 255).astype(np.uint8))


BENT = {"infernal_slime": ("squash", "walk__s0", 0), "storm_wisp": ("drift", "walk__s0", 0), "storm_archon": ("flap", "walk__s1", 4)}


def bent_walk(fid):
    how, take, k = BENT[fid]
    d = os.path.join(SRC, fid, take)
    meta = json.load(open(os.path.join(d, "meta.json")))
    im = load(d)[k]
    return [(bent(im, how, i / 12, meta), meta) for i in range(12)]


def cut(fid, parts):
    """[(frame, meta), ...] for SEQ's parts."""
    out = []
    for part in parts:
        name, a, b, n = re.match(r"(.+):(\d+)-(\d+)\*(\d+)$", part).groups()
        d = os.path.join(SRC, fid, name)
        if d not in _clips:
            _clips[d] = load(d), json.load(open(os.path.join(d, "meta.json")))
        fr, meta = _clips[d]
        out += [(fr[i], meta) for i in spread(int(a), int(b), int(n))]
    return out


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


def enemy(fid):
    own = SEQ.get(fid, {})
    sets, hit = {}, own.get("hit", 4)
    if fid in BENT:
        sets["walk"] = bent_walk(fid)
    elif "walk" in own:
        sets["walk"] = cut(fid, own["walk"])
    else:
        w = best(fid, "walk")
        cyc = loop(w[1], w[2], N_WALK) if w else None
        sets["walk"] = [(w[1][i], w[3]) for i in cyc] if cyc else None
    if "attack" in own:
        sets["attack"] = cut(fid, own["attack"])
    else:
        a = best(fid, "attack")
        if a:
            h = strike(fid, "attack", a[1], a[2])
            sets["attack"] = [(a[1][i], a[3]) for i in spread(1, h, 5) + spread(h, a[2][-1], 4)[1:]]
    if not (sets.get("walk") and sets.get("attack")):
        print("SKIP", fid, [k for k in ("walk", "attack") if not sets.get(k)]); return
    d0 = sorted(glob.glob(os.path.join(SRC, fid, "*__s*", "f000.png")))[0]
    meta0 = json.load(open(os.path.join(os.path.dirname(d0), "meta.json")))
    sets["idle"] = [(load(os.path.dirname(d0))[0], meta0)]
    key_w, key_h = meta0["box"][2:]
    out, size, anchor, fig = assemble(sets, min(230.0, 400.0 * key_h / key_w))
    d = os.path.join(ROOT, "art", "enemies", "anim", fid)
    os.makedirs(d, exist_ok=True)
    for f in glob.glob(os.path.join(d, "*.png")) + glob.glob(os.path.join(d, "*.png.import")):   # frames of a longer cut before this one
        if tuple(os.path.basename(f).split(".")[0].rsplit("_", 1)) not in {(p, str(k)) for p, k in out}:
            os.remove(f)
    g = gamma_of(out[("idle", 0)])
    for (pose, k), im in out.items():
        lift(im, g).save(os.path.join(d, f"{pose}_{k}.png"))
    json.dump({"size": size, "anchor": anchor, "fig": fig, "walk": len(sets["walk"]), "attack": len(sets["attack"]), "hit": hit}, open(os.path.join(d, "meta.json"), "w"))
    print("ok", fid, size, "walk", len(sets["walk"]), "attack", len(sets["attack"]), "hit", hit)


def still(fid):
    """The key painting itself, for the game's own lean-and-lunge motion: shown until the creature's clips are in (anim/ wins)."""
    from gen_foe_moves import KEY, MIRROR
    im = Image.open(os.path.join(KEYS, f"{fid}__{KEY.get(fid, 0)}.png")).convert("RGBA")
    if fid in MIRROR:
        im = ImageOps.mirror(im)
    d = os.path.join(ROOT, "art", "enemies", "real")
    h = Image.open(os.path.join(d, fid + "_0.png")).height   # the game scales by picture height: keep each creature's size
    im = im.resize((round(im.width * h / im.height), h), Image.LANCZOS)
    im = lift(im, gamma_of(im))
    for k in range(4):
        im.save(os.path.join(d, f"{fid}_{k}.png"))


def boss(fid):
    own = SEQ.get(fid, {})
    sets = {pose: cut(fid, parts) for pose, parts in own.items()}
    if fid in BENT:
        sets["walk"] = sets["idle"] = bent_walk(fid)
    for m in ("idle", "walk", "cast", "bash", "hurt") + (("slam",) if fid == "gate_warden" else ()):
        hit = "slam_hit" if m == "slam" else m
        need = (m,) if m in ("idle", "walk", "hurt") else (m + "_wind", hit)
        if all(p in sets for p in need):
            continue
        t = best(fid, m)
        if not t:
            print("SKIP", fid, m, "has no take"); return
        it = lambda idx: [(t[1][i], t[3]) for i in idx]
        if m in ("idle", "walk"):
            cyc = loop(t[1], t[2], N_WALK)
            if not cyc:
                print("SKIP", fid, m, "does not loop"); return
            sets[m] = it(cyc)
            continue
        h = strike(fid, m, t[1], t[2])
        if m == "hurt":
            sets[m] = it([h])
            continue
        wn, hn = {"cast": (4, 3), "bash": (3, 2), "slam": (4, 3)}[m]
        sets.setdefault(m + "_wind", it(spread(2, max(h - 3, 3), wn)))
        sets.setdefault(hit, it(spread(h - 1, min(h + 4, t[2][-1]), hn)))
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


# The sixteen later bosses: one set of frames (their second life is light the game adds), as .webp. CUT2: id -> {pose: "take:first-last*count"}
# where the even cut does not fit, by eye. Those who float have no walk of their own.
CUT2 = {
    "bellows_drake": {"bash": ["bash__s0:11-16*6"]},           # later his wing swallows the head
    "rime_colossus": {"cast_wind": ["cast__s0:1-9*8"], "cast": ["cast__s0:10-13*4"],      # later a loose rock lies at his fist
                      "bash_wind": ["bash__s0:8-17*6"], "bash": ["bash__s0:18-20*3"]},    # later the hand comes apart
    "comet_serpent": {"cast_wind": ["cast__s0:4-22*8"], "cast": ["cast__s0:21-8*7"]},    # the neck rears up, then comes down
    "rot_matron": {"bash_wind": ["bash__s0:8-22*8"], "bash": ["bash__s0:21-6*6"], "walk": ["walk__s0:0-5*6", "walk__s0:4-1*4"]},        # she stands up, then drops on him
    "casket_saint": {"cast_wind": ["cast__s0:4-17*8"], "cast": ["cast__s0:16-4*6"],       # it heaves itself up and drops; later it leaves the picture
                     "bash_wind": ["bash__s0:8-22*8"], "bash": ["bash__s0:21-8*6"]},      # it crouches and springs
    "pyre_saint": {"bash_wind": ["bash__s0:3-11*7"], "bash": ["bash__s0:13-21*7"]},
    "brass_magistrate": {"cast_wind": ["cast__s0:4-22*8"], "cast": ["cast__s0:21-6*6"]},  # the staff goes up, then strikes the floor
    "tidebound_hydra": {"cast_wind": ["bash__s0:20-12*8"], "cast": ["bash__s0:11-1*7"]},  # in his own cast clip a claw comes off
    "pale_huntress": {"cast_wind": ["cast__s0:1-3*2", "cast__s0:8-12*6"]},                # between them ice lies at her feet
    "frozen_choir": {"cast_wind": ["cast__s1:1-12*8"], "cast": ["cast__s1:13-23*7"], "bash_wind": ["cast__s1:1-10*7"], "bash": ["cast__s1:11-22*7"], "hurt": ["cast__s1:2-2*1"]},   # one painting, swayed
    "headsman": {"cast_wind": ["cast__s0:4-13*8"], "cast": ["cast__s0:14-22*7"],
                 "bash_wind": ["bash__s0:6-16*8"], "bash": ["bash__s0:17-24*7"],
                 "walk": ["walk__s0:1-14*8", "walk__s0:13-2*7"]},
}
BASE2 = {"frozen_choir": "cast__s1"}   # the take whose first frame idles
STILL, SWING, CASTS = 0.16, {"rime_colossus/bash", "antlered_hunger/cast", "brass_magistrate/bash", "tidebound_hydra/cast", "tidebound_hydra/bash"}, (0.2, 0.85, 1.0, 0.9, 0.65, 0.4, 0.15)
FLOATS = ("pyre_saint", "brass_magistrate", "eclipse_oracle", "comet_serpent", "mirror_queen", "abyss_priest", "pale_huntress", "frozen_choir")
# how the painting itself is bent where no clip was made: (idle, walk or "")
BEND2 = {"cinder_widow": ("breathe", "crawl"), "casket_saint": ("breathe", "crawl"), "tidebound_hydra": ("coil", ""), "comet_serpent": ("coil", ""), "frozen_choir": ("breathe", ""),
         "bellows_drake": ("breathe", ""), "antlered_hunger": ("breathe", ""), "rot_matron": ("breathe", ""), "headsman": ("breathe", ""), "rime_colossus": ("breathe", "")} | {
         f: ("robe", "") for f in ("pyre_saint", "brass_magistrate", "eclipse_oracle", "mirror_queen", "abyss_priest", "pale_huntress")}


def bent_of(fid, how, n):
    d = os.path.join(SRC, fid, BASE2.get(fid, "cast__s0"))
    meta = json.load(open(os.path.join(d, "meta.json")))
    if d not in _clips:
        _clips[d] = load(d), meta
    im = _clips[d][0][0]
    return [(bent(im, how, i / n, meta), meta) for i in range(n)]


def steady(items):
    """A walk filmed by a camera that creeps closer: every frame brought to the first one's height, feet on the same line."""
    top, foot = (lambda r: (r[0], r[-1]))(np.where(mask(items[0][0]).any(1))[0])
    out = []
    for im, m in items:
        ys = np.where(mask(im).any(1))[0]
        s = (foot - top) / max(ys[-1] - ys[0], 1)
        can = Image.new("RGBA", im.size)
        can.paste(im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS), (round(im.width * (1 - s) / 2), round(foot - ys[-1] * s)))
        out.append((can, m))
    return out


def boss2(fid):
    own = {"cast_wind": ["cast__s0:1-12*8"], "cast": ["cast__s0:13-23*7"],
           "bash_wind": ["bash__s0:1-10*7"], "bash": ["bash__s0:11-22*7"], "hurt": ["bash__s0:2-2*1"]} | CUT2.get(fid, {})
    if not BEND2[fid][1] and os.path.exists(os.path.join(SRC, fid, "walk__s0", "meta.json")):
        own.setdefault("walk", ["walk__s0:1-23*8", "walk__s0:21-3*7"])   # there and back, unless a clean cycle is given
    for part in sum(own.values(), []):
        if not os.path.exists(os.path.join(SRC, fid, part.split(":")[0], "meta.json")):
            return print("SKIP", fid, part.split(":")[0], "is not made yet")
    n = {}   # clips are of different lengths: the cuts are clipped to what is there
    def fitted(part):
        name, a, b, c = re.match(r"(.+):(\d+)-(\d+)\*(\d+)$", part).groups()
        last = n.setdefault(name, len(glob.glob(os.path.join(SRC, fid, name, "f*.png"))) - 1)
        return f"{name}:{min(int(a), last)}-{min(int(b), last)}*{c}"
    sets = {pose: cut(fid, [fitted(q) for q in parts]) for pose, parts in own.items()}
    for pose, path in (("cast", CASTS), ("bash", CASTS)):      # a clip that hardly moved gets the body's own swing on top
        both = sets[pose + "_wind"] + sets[pose]
        moved = max(diff(mask(both[0][0]), mask(x[0])) for x in both)
        print(" ", fid, pose, "moves", round(float(moved), 2), flush=True)
        if moved < STILL or f"{fid}/{pose}" in SWING:
            n1, n2 = len(sets[pose + "_wind"]), len(sets[pose])
            sets[pose + "_wind"] = [(bent(im, "rear", -math.sin((k + 1) / n1 * math.pi / 2), m), m) for k, (im, m) in enumerate(sets[pose + "_wind"])]
            sets[pose] = [(bent(im, "rear", path[min(int(k / n2 * len(path)), len(path) - 1)], m), m) for k, (im, m) in enumerate(sets[pose])]
    sets["idle"] = bent_of(fid, BEND2[fid][0], 16)
    if BEND2[fid][1]:
        sets["walk"] = bent_of(fid, BEND2[fid][1], 12)
    elif "walk" in sets:
        sets["walk"] = steady(sets["walk"])
    out, size, anchor, fig = assemble(sets, 380.0)
    d = os.path.join(ROOT, "art", "bosses_real", fid)
    os.makedirs(d, exist_ok=True)
    for f in glob.glob(os.path.join(d, "*.webp*")):
        os.remove(f)
    g = gamma_of(out[("idle", 0)], 0.25 if fid == "bellows_drake" else 0.33)   # he is black iron
    for (pose, k), im in out.items():
        lift(im, g).save(os.path.join(d, f"{pose}_{k}.webp"), quality=88, method=3)
    json.dump({"frames": {p: len(v) for p, v in sets.items()}, "size": size, "anchor": anchor, "fig_h": fig[1], "floats": fid in FLOATS}, open(os.path.join(d, "frames.json"), "w"), indent=1)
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
        (enemy if i in ENEMY else boss if i in BOSS else boss2 if i in BOSS2 else ally)(i)
