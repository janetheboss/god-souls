"""art/models/clips.glb: one skeleton and every clip the bodies use, from the two Universal Animation Libraries by Quaternius (CC0;
tools/_gen/anims/ual1, ual2) and a few blows made here (OWN). The second library's man has other bones: its poses are carried over
bone by bone as turns from the T pose. Run: python tools/merge_clips.py
"""
import json, os, struct, sys
import numpy as np
from scipy.spatial.transform import Rotation as R, Slerp
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig3d as g

A = os.path.join(g.ROOT, "tools", "_gen", "anims")
FPS = 30
ONE = ["Idle_Loop", "Walk_Loop", "Walk_Formal_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Sword_Idle", "Sword_Attack", "Punch_Cross", "Punch_Jab", "Spell_Simple_Enter", "Spell_Simple_Idle_Loop", "Spell_Simple_Shoot",
       "Hit_Chest", "Hit_Head", "Death01", "Idle_Torch_Loop", "Idle_Talking_Loop", "Pistol_Idle_Loop", "Pistol_Shoot", "Pistol_Aim_Neutral", "Roll", "Jump_Start", "Jump_Loop", "Jump_Land", "Crouch_Fwd_Loop", "Crouch_Idle_Loop", "Interact"]
TWO = ["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C", "Sword_Regular_Combo", "Sword_Block", "TreeChopping_Loop", "OverhandThrow", "Melee_Hook", "Hit_Knockback", "Zombie_Idle_Loop", "Zombie_Scratch", "Zombie_Walk_Fwd_Loop",
       "NinjaJump_Start", "NinjaJump_Idle_Loop", "NinjaJump_Land", "Idle_Shield_Loop", "Shield_OneShot", "Idle_Lantern_Loop", "Idle_FoldArms_Loop", "Consume"]
NAMES = {"root": "root", "DEF-hips": "pelvis", "DEF-spine.001": "spine_01", "DEF-spine.002": "spine_02", "DEF-spine.003": "spine_03", "DEF-neck": "neck_01", "DEF-head": "Head"}
for s, t in (("L", "l"), ("R", "r")):
    NAMES |= {f"DEF-shoulder.{s}": f"clavicle_{t}", f"DEF-upper_arm.{s}": f"upperarm_{t}", f"DEF-forearm.{s}": f"lowerarm_{t}", f"DEF-hand.{s}": f"hand_{t}", f"DEF-thigh.{s}": f"thigh_{t}", f"DEF-shin.{s}": f"calf_{t}",
              f"DEF-foot.{s}": f"foot_{t}", f"DEF-toe.{s}": f"ball_{t}", f"DEF-thumb.01.{s}": f"thumb_01_{t}", f"DEF-thumb.02.{s}": f"thumb_02_{t}", f"DEF-thumb.03.{s}": f"thumb_03_{t}"}
    for f in ("index", "middle", "pinky", "ring"):
        for i in (1, 2, 3): NAMES[f"DEF-f_{f}.0{i}.{s}"] = f"{f}_0{i}_{t}"


class Lib:
    def __init__(s, path):
        s.j, s.b = g.read(path); s.jo = s.j["skins"][0]["joints"]; _, s.up = g.world(s.j)
        s.name = {i: s.j["nodes"][i]["name"] for i in s.jo}; s.by = {v: k for k, v in s.name.items()}
        s.rest = {i: g.mat(s.j["nodes"][i]) for i in s.jo}
        s.order = []
        def go(i):
            if i in s.name: s.order.append(i)
            for c in s.j["nodes"][i].get("children", []): go(c)
        go(s.jo[0])

    def clip(s, name):
        """times, {bone: turns}, where the hips are"""
        a = next(a for a in s.j["animations"] if a["name"] == name); tr = {}
        end = max(s.j["accessors"][q["input"]]["max"][0] for q in a["samplers"])
        t = np.linspace(0, end, max(round(end * FPS) + 1, 2)); hips = None
        for c in a["channels"]:
            i = c["target"]["node"]
            if i not in s.name: continue
            q = a["samplers"][c["sampler"]]; k = g.acc(s.j, s.b, q["input"]).ravel().astype(float); v = g.acc(s.j, s.b, q["output"]).astype(float)
            if c["target"]["path"] == "rotation":
                tr[s.name[i]] = R.from_quat(np.repeat(v[:1], len(t), 0)) if len(k) < 2 else Slerp(k, R.from_quat(v))(np.clip(t, k[0], k[-1]))
            elif c["target"]["path"] == "translation" and s.name[i] in ("DEF-hips", "pelvis"):
                hips = np.stack([np.interp(t, k, v[:, d]) for d in range(3)], 1) if len(k) > 1 else np.repeat(v[:1], len(t), 0)
        for i in s.jo:
            if s.name[i] not in tr: tr[s.name[i]] = R.from_matrix(np.repeat((s.rest[i][:3, :3] / np.linalg.norm(s.rest[i][:3, :3], axis=0))[None], len(t), 0))
        if hips is None: hips = np.repeat(s.rest[s.by["DEF-hips" if "DEF-hips" in s.by else "pelvis"]][:3, 3][None], len(t), 0)
        return t, tr, hips

    def whole(s, tr):
        """bone turns in the world"""
        w = {}
        for i in s.order:
            p = s.up.get(i); w[s.name[i]] = w[s.name[p]] * tr[s.name[i]] if p in s.name else tr[s.name[i]]
        return w


def carry(b, a, name, tb, ta, k):
    """library b's clip on library a's bones: how far each bone is turned from the T pose, in the world"""
    t, tr, hips = b.clip(name); w = b.whole(tr); out, done = {}, {}
    fix = lambda n: w["root"][0].inv()          # its man may stand turned in his root
    r0 = tb["root"]
    for i in a.order:
        n = a.name[i]; o = NAMES.get(n)
        base = R.from_quat(np.repeat(ta[n].as_quat()[None], len(t), 0))
        if o is None or n == "root": now = base
        else:
            d = w[o] * R.from_quat(np.repeat(tb[o].inv().as_quat()[None], len(t), 0))
            now = d * base
        done[n] = now; p = a.up.get(i)
        out[n] = done[a.name[p]].inv() * now if p in a.name else now
    rb = b.whole({q: v for q, v in tr.items()})["root"]
    h = rb.apply(hips) if True else hips
    h = (h - H2) * k + H1
    ra = ta["root"].inv().apply(h)
    return t, out, ra


def pose_dir(a, w, n, way):
    """turn bone n (world turns w, one moment) so it points along `way`"""
    y = w[n].apply([0, 1, 0]); w[n] = R.from_matrix(g.turn(y, np.asarray(way, float))) * w[n]


def own(a, name):
    """keyed poses over a clip's first moment: (second, bend of the back, {bone: direction}, hips dropped); x is his left, z ahead"""
    base, keys = OWN[name]
    t0, tr, hips = a.clip(base); times = np.array([k[0] for k in keys]); quats = {n: [] for n in tr}; hp = []
    for _, bend, dirs, drop, twist in keys:
        loc = {n: v[0] for n, v in tr.items()}; w = {}
        for i in a.order:
            n = a.name[i]; p = a.up.get(i)
            w[n] = w[a.name[p]] * loc[n] if p in a.name else loc[n]
            if n.startswith("DEF-spine"): w[n] = R.from_euler("YX", [twist / 3, bend / 3], degrees=True) * w[n]
            if n in dirs: pose_dir(a, w, n, dirs[n])
            loc[n] = w[a.name[p]].inv() * w[n] if p in a.name else w[n]
            quats[n].append(loc[n].as_quat())
        hp.append(hips[0] + a_root_inv(a, tr).apply([0, -drop, 0]))
    t = np.linspace(0, times[-1], round(times[-1] * FPS) + 1); ease = lambda x: x * x * (3 - 2 * x)
    k = np.clip(np.searchsorted(times, t, "right") - 1, 0, len(times) - 2); u = ease((t - times[k]) / (times[k + 1] - times[k])); tt = times[k] + u * (times[k + 1] - times[k])
    return t, {n: Slerp(times, R.from_quat(np.array(v)))(tt) for n, v in quats.items()}, np.stack([np.interp(tt, times, np.array(hp)[:, d]) for d in range(3)], 1)


def a_root_inv(a, tr): return tr["root"][0].inv()


def arms(l1, l2, r1, r2): return {"DEF-upper_arm.L": l1, "DEF-forearm.L": l2, "DEF-hand.L": l2, "DEF-upper_arm.R": r1, "DEF-forearm.R": r2, "DEF-hand.R": r2}
REST = arms((0.35, -0.9, 0.05), (0.2, -0.8, 0.5), (-0.35, -0.9, 0.05), (-0.2, -0.8, 0.5))
OWN = {   # lands at the third key
    "Slam": ("Sword_Idle", [(0.0, 5, REST, 0, 0), (0.45, -22, arms((0.45, 0.9, -0.1), (-0.15, 0.85, -0.5), (-0.45, 0.9, -0.1), (0.15, 0.85, -0.5)), -0.02, 0), (0.6, 48, arms((0.2, -0.45, 0.9), (0.02, -0.75, 0.65), (-0.2, -0.45, 0.9), (-0.02, -0.75, 0.65)), 0.16, 0),
                            (0.85, 44, arms((0.2, -0.5, 0.85), (0.02, -0.8, 0.6), (-0.2, -0.5, 0.85), (-0.02, -0.8, 0.6)), 0.15, 0), (1.3, 5, REST, 0, 0)]),
    "Call": ("Idle_Loop", [(0.0, 0, REST, 0, 0), (0.4, 14, arms((0.5, -0.6, 0.5), (-0.3, -0.1, 0.9), (-0.5, -0.6, 0.5), (0.3, -0.1, 0.9)), 0.06, 0), (0.6, -18, arms((0.85, 0.45, 0.15), (0.45, 0.9, 0.1), (-0.85, 0.45, 0.15), (-0.45, 0.9, 0.1)), -0.03, 0),
                           (1.1, -16, arms((0.85, 0.5, 0.1), (0.4, 0.92, 0.05), (-0.85, 0.5, 0.1), (-0.4, 0.92, 0.05)), -0.03, 0), (1.5, 0, REST, 0, 0)]),
    "Thrust": ("Sword_Idle", [(0.0, 5, REST, 0, 0), (0.4, 0, arms((0.45, -0.35, 0.8), (-0.35, 0.05, 0.9), (-0.6, -0.45, -0.7), (0.05, -0.1, 0.95)), 0.05, -42), (0.52, 22, arms((0.5, -0.4, 0.5), (0.0, -0.1, 0.95), (-0.12, -0.05, 1.0), (0.02, 0.0, 1.0)), 0.1, 38),
                              (0.75, 20, arms((0.5, -0.4, 0.5), (0.0, -0.1, 0.95), (-0.12, -0.05, 1.0), (0.02, 0.0, 1.0)), 0.1, 36), (1.15, 5, REST, 0, 0)]),
}

# --- the hero's own: both arms, the blade in each fist and the back, keyed; the legs may be those of a library clip
def K(t, bend=0, twist=0, drop=0.0, L=None, R=None, bl=None, br=None, lt=None): return dict(t=t, bend=bend, twist=twist, drop=drop, L=L, R=R, bl=bl, br=br, lt=lt)
DOWN_L, DOWN_R = ((0.3, -0.92, 0.1), (0.15, -0.6, 0.75)), ((-0.3, -0.92, 0.1), (-0.15, -0.6, 0.75))
HERO = {
    # spear: both hands on the shaft, the left one leading
    "SpearIdle": ("Sword_Idle", None, [K(0, 6, -25, 0.02, ((0.35, -0.75, 0.55), (-0.35, 0.1, 0.9)), ((-0.45, -0.8, -0.35), (0.15, -0.15, 0.95)), br=(0.25, 0.1, 1)), K(1.0, 8, -23, 0.035, ((0.35, -0.75, 0.55), (-0.35, 0.08, 0.9)), ((-0.45, -0.8, -0.35), (0.15, -0.18, 0.95)), br=(0.25, 0.08, 1)), K(2.0, 6, -25, 0.02, ((0.35, -0.75, 0.55), (-0.35, 0.1, 0.9)), ((-0.45, -0.8, -0.35), (0.15, -0.15, 0.95)), br=(0.25, 0.1, 1))]),
    "SpearThrust": ("Sword_Idle", "Sword_Attack", [K(0, 6, -25, 0.02, ((0.35, -0.75, 0.55), (-0.35, 0.1, 0.9)), ((-0.45, -0.8, -0.35), (0.15, -0.15, 0.95)), br=(0.25, 0.1, 1), lt=0), K(0.16, 0, -52, 0.05, ((0.5, -0.35, 0.8), (-0.55, 0.15, 0.8)), ((-0.5, -0.45, -0.85), (0.1, 0.0, 1)), br=(0.1, 0.02, 1), lt=0.25), K(0.26, 24, 34, 0.1, ((0.55, -0.55, 0.4), (-0.3, -0.05, 0.95)), ((-0.15, -0.15, 1), (0.02, 0.02, 1)), br=(0.02, 0.0, 1), lt=0.5), K(0.36, 22, 32, 0.1, ((0.55, -0.55, 0.4), (-0.3, -0.05, 0.95)), ((-0.15, -0.15, 1), (0.02, 0.02, 1)), br=(0.02, 0.0, 1), lt=0.6), K(0.6, 6, -25, 0.02, ((0.35, -0.75, 0.55), (-0.35, 0.1, 0.9)), ((-0.45, -0.8, -0.35), (0.15, -0.15, 0.95)), br=(0.25, 0.1, 1), lt=1.2)]),
    "SpearSweep": ("Sword_Idle", "Sword_Regular_B", [K(0, 4, -40, 0.03, ((0.2, -0.4, 0.9), (-0.7, 0.1, 0.6)), ((-0.8, -0.4, -0.4), (-0.6, 0.1, 0.5)), br=(-1, 0.15, -0.2), lt=0.1), K(0.14, 2, -70, 0.05, ((-0.1, -0.3, 0.9), (-0.9, 0.1, 0.3)), ((-0.9, -0.2, -0.5), (-0.9, 0.1, -0.1)), br=(-0.8, 0.2, -0.7), lt=0.18), K(0.26, 14, 10, 0.1, ((0.5, -0.4, 0.7), (0.0, 0.0, 1)), ((-0.5, -0.2, 0.9), (0.1, 0.0, 1)), br=(0.1, 0.0, 1), lt=0.3), K(0.38, 12, 75, 0.1, ((0.9, -0.3, 0.1), (0.9, 0.1, 0.3)), ((0.3, -0.2, 0.95), (0.9, 0.1, 0.4)), br=(1, 0.1, 0.0), lt=0.45), K(0.62, 6, -25, 0.02, ((0.35, -0.75, 0.55), (-0.35, 0.1, 0.9)), ((-0.45, -0.8, -0.35), (0.15, -0.15, 0.95)), br=(0.25, 0.1, 1), lt=0.53)]),
    # sword: three blows that run into one another. R: from over his right shoulder across to his left; L: back again, rising; Over: both hands, straight down.
    # each ends drawn back for the next; the edge crosses his front at 0.1
    "SwordGuard": ("Sword_Idle", None, [K(0, 8, -22, 0.05, ((0.45, -0.75, 0.45), (-0.25, 0.0, 0.95)), ((-0.55, -0.75, -0.1), (-0.15, -0.35, 0.9)), br=(0.15, 0.55, 0.8)), K(1.0, 11, -20, 0.065, ((0.45, -0.76, 0.42), (-0.25, -0.05, 0.95)), ((-0.55, -0.76, -0.1), (-0.15, -0.4, 0.9)), br=(0.15, 0.5, 0.82)), K(2.0, 8, -22, 0.05, ((0.45, -0.75, 0.45), (-0.25, 0.0, 0.95)), ((-0.55, -0.75, -0.1), (-0.15, -0.35, 0.9)), br=(0.15, 0.55, 0.8))]),
    "SwordR": ("Sword_Idle", "Sword_Attack", [K(0, 2, -62, 0.05, ((0.35, -0.2, 0.9), (-0.45, 0.15, 0.85)), ((-0.85, 0.3, -0.35), (-0.35, 0.8, -0.35)), br=(-0.35, 0.55, -0.8), lt=0.1), K(0.05, 8, -38, 0.08, ((0.45, -0.3, 0.8), (-0.3, 0.1, 0.9)), ((-0.8, 0.1, 0.35), (-0.55, 0.35, 0.7)), br=(-0.85, 0.35, 0.35), lt=0.3), K(0.1, 18, 8, 0.12, ((0.7, -0.45, 0.35), (0.1, -0.1, 0.9)), ((-0.2, -0.15, 0.97), (0.15, -0.1, 1)), br=(0.05, 0.02, 1), lt=0.48),
                                               K(0.18, 24, 52, 0.14, ((0.8, -0.55, -0.25), (0.5, -0.35, -0.5)), ((0.5, -0.35, 0.8), (0.9, -0.25, 0.35)), br=(1, -0.25, 0.1), lt=0.52), K(0.28, 26, 74, 0.15, ((0.75, -0.6, -0.4), (0.45, -0.4, -0.6)), ((0.7, -0.5, 0.5), (0.85, -0.5, -0.1)), br=(0.35, -0.75, -0.6), lt=0.56), K(0.42, 8, 50, 0.07, ((0.6, -0.6, 0.2), (0.15, -0.1, 0.8)), ((0.55, -0.15, 0.8), (0.75, 0.3, 0.1)), br=(0.55, 0.6, -0.6), lt=0.62)]),
    "SwordL": ("Sword_Idle", "Sword_Attack", [K(0, 8, 50, 0.07, ((0.6, -0.6, 0.2), (0.15, -0.1, 0.8)), ((0.55, -0.15, 0.8), (0.75, 0.3, 0.1)), br=(0.55, 0.6, -0.6), lt=0.6), K(0.05, 14, 32, 0.11, ((0.75, -0.55, 0.1), (0.3, -0.25, 0.8)), ((0.35, -0.25, 0.9), (0.6, 0.05, 0.75)), br=(0.95, 0.2, 0.3), lt=0.55), K(0.1, 14, -8, 0.12, ((0.6, -0.5, 0.5), (0.0, 0.0, 0.95)), ((-0.25, -0.12, 0.97), (-0.1, 0.05, 1)), br=(-0.05, 0.1, 1), lt=0.5),
                                               K(0.18, 6, -52, 0.09, ((0.4, -0.3, 0.85), (-0.2, 0.1, 0.95)), ((-0.85, 0.12, 0.45), (-0.9, 0.3, 0.3)), br=(-0.95, 0.35, 0.2), lt=0.45), K(0.29, 0, -66, 0.06, ((0.3, -0.1, 0.95), (-0.35, 0.2, 0.9)), ((-0.9, 0.3, -0.15), (-0.75, 0.6, -0.2)), br=(-0.75, 0.6, -0.5), lt=0.38), K(0.42, -6, -46, 0.02, ((0.15, 0.4, 0.85), (-0.35, 0.6, 0.4)), ((-0.65, 0.65, -0.1), (-0.05, 0.9, -0.35)), br=(-0.15, 0.6, -0.85), lt=0.3)]),
    "SwordOver": ("Sword_Idle", "Sword_Attack", [K(0, -20, -26, -0.04, ((0.15, 0.8, 0.5), (-0.4, 0.75, -0.2)), ((-0.4, 0.88, 0.05), (0.15, 0.8, -0.5)), br=(0.05, 0.35, -1), lt=0.28), K(0.06, -4, -10, 0.0, ((0.12, 0.65, 0.75), (-0.35, 0.6, 0.5)), ((-0.3, 0.75, 0.6), (0.12, 0.75, 0.55)), br=(0.02, 0.95, 0.35), lt=0.42), K(0.1, 26, 4, 0.12, ((0.1, -0.05, 1), (-0.28, -0.3, 0.9)), ((-0.2, -0.05, 1), (0.1, -0.3, 0.95)), br=(0.02, 0.05, 1), lt=0.5),
                                                  K(0.18, 44, 8, 0.19, ((0.1, -0.55, 0.85), (-0.25, -0.8, 0.55)), ((-0.2, -0.55, 0.85), (0.1, -0.8, 0.55)), br=(0.02, -0.7, 0.75), lt=0.56), K(0.27, 46, 8, 0.2, ((0.1, -0.6, 0.8), (-0.25, -0.85, 0.5)), ((-0.2, -0.6, 0.8), (0.1, -0.85, 0.5)), br=(0.02, -0.75, 0.7), lt=0.6), K(0.5, 14, -40, 0.07, ((0.4, -0.5, 0.75), (-0.35, 0.05, 0.9)), ((-0.65, -0.5, -0.1), (-0.3, 0.1, 0.6)), br=(-0.4, 0.5, 0.3), lt=0.9)]),
    # hammer
    "HammerIdle": ("Sword_Idle", None, [K(0, 6, -12, 0.03, ((0.3, -0.8, 0.5), (-0.6, -0.1, 0.75)), ((-0.35, -0.85, 0.25), (0.1, -0.35, 0.9)), br=(0.5, 0.45, 0.7)), K(1.0, 9, -12, 0.045, ((0.3, -0.8, 0.5), (-0.6, -0.12, 0.75)), ((-0.35, -0.85, 0.25), (0.1, -0.38, 0.9)), br=(0.5, 0.42, 0.7)), K(2.0, 6, -12, 0.03, ((0.3, -0.8, 0.5), (-0.6, -0.1, 0.75)), ((-0.35, -0.85, 0.25), (0.1, -0.35, 0.9)), br=(0.5, 0.45, 0.7))]),
    "HammerOver": ("Sword_Idle", "Sword_Attack", [K(0, 6, -12, 0.03, ((0.3, -0.8, 0.5), (-0.6, -0.1, 0.75)), ((-0.35, -0.85, 0.25), (0.1, -0.35, 0.9)), br=(0.5, 0.45, 0.7), lt=0), K(0.3, -26, -18, -0.02, ((0.15, 0.85, 0.4), (-0.35, 0.8, -0.4)), ((-0.35, 0.9, 0.1), (0.2, 0.75, -0.55)), br=(0.1, 0.25, -1), lt=0.28), K(0.42, 40, 8, 0.14, ((0.1, -0.35, 0.95), (-0.25, -0.7, 0.7)), ((-0.2, -0.35, 0.95), (0.1, -0.7, 0.75)), br=(0.02, -0.45, 1), lt=0.5), K(0.58, 42, 8, 0.15, ((0.1, -0.4, 0.95), (-0.25, -0.75, 0.65)), ((-0.2, -0.4, 0.95), (0.1, -0.75, 0.7)), br=(0.02, -0.5, 1), lt=0.62), K(0.95, 6, -12, 0.03, ((0.3, -0.8, 0.5), (-0.6, -0.1, 0.75)), ((-0.35, -0.85, 0.25), (0.1, -0.35, 0.9)), br=(0.5, 0.45, 0.7), lt=1.3)]),
    "HammerSide": ("Sword_Idle", "Sword_Regular_B", [K(0, 6, -12, 0.03, ((0.3, -0.8, 0.5), (-0.6, -0.1, 0.75)), ((-0.35, -0.85, 0.25), (0.1, -0.35, 0.9)), br=(0.5, 0.45, 0.7), lt=0.05), K(0.3, 0, -78, 0.06, ((-0.4, -0.2, 0.9), (-0.95, 0.0, 0.1)), ((-0.8, -0.1, -0.7), (-0.8, 0.15, -0.5)), br=(-0.5, 0.3, -1), lt=0.18), K(0.42, 20, 5, 0.12, ((0.4, -0.35, 0.85), (-0.2, -0.3, 0.95)), ((-0.4, -0.3, 0.9), (0.0, -0.3, 1)), br=(0.0, -0.1, 1), lt=0.3), K(0.56, 14, 78, 0.1, ((0.95, -0.2, 0.1), (0.9, 0.05, 0.2)), ((0.4, -0.15, 0.9), (0.95, 0.05, 0.2)), br=(1, 0.15, -0.2), lt=0.45), K(0.95, 6, -12, 0.03, ((0.3, -0.8, 0.5), (-0.6, -0.1, 0.75)), ((-0.35, -0.85, 0.25), (0.1, -0.35, 0.9)), br=(0.5, 0.45, 0.7), lt=0.53)]),
    # bow: the left hand holds it, upright; the right draws to the jaw
    "BowIdle": ("Idle_Loop", None, [K(0, 2, 8, 0, ((0.45, -0.85, 0.2), (0.15, -0.7, 0.65)), DOWN_R, bl=(0.25, 0.7, 0.6)), K(1.2, 3, 8, 0.01, ((0.45, -0.86, 0.2), (0.15, -0.72, 0.65)), DOWN_R, bl=(0.25, 0.7, 0.6)), K(2.4, 2, 8, 0, ((0.45, -0.85, 0.2), (0.15, -0.7, 0.65)), DOWN_R, bl=(0.25, 0.7, 0.6))]),
    "BowShot": ("Sword_Idle", None, [K(0, 0, -30, 0.02, ((0.35, -0.2, 0.9), (0.1, 0.0, 1)), ((-0.3, -0.3, 0.9), (0.45, 0.2, 0.85)), bl=(0.05, 1, 0)), K(0.22, -3, -62, 0.05, ((0.3, 0.05, 0.95), (0.05, 0.03, 1)), ((-0.85, 0.05, -0.45), (0.55, 0.12, 0.8)), bl=(0.08, 1, 0)), K(0.28, -4, -66, 0.05, ((0.3, 0.05, 0.95), (0.05, 0.05, 1)), ((-0.9, 0.0, -0.6), (-0.35, 0.15, 0.7)), bl=(0.12, 1, 0.1)), K(0.42, -2, -60, 0.05, ((0.32, 0.02, 0.95), (0.05, 0.02, 1)), ((-0.9, -0.1, -0.6), (-0.5, 0.05, 0.6)), bl=(0.1, 1, 0.05)), K(0.62, 0, -20, 0.02, ((0.4, -0.6, 0.6), (0.1, -0.3, 0.9)), DOWN_R, bl=(0.2, 0.9, 0.3))]),
    "BowSky": ("Sword_Idle", None, [K(0, 0, -30, 0.02, ((0.35, 0.1, 0.9), (0.1, 0.3, 1)), ((-0.3, 0.0, 0.9), (0.45, 0.4, 0.85)), bl=(0.05, 1, -0.3)), K(0.2, -20, -55, 0.06, ((0.25, 0.75, 0.6), (0.05, 0.75, 0.65)), ((-0.8, 0.25, -0.5), (0.5, 0.6, 0.55)), bl=(0.05, 0.65, -0.75)), K(0.28, -24, -58, 0.06, ((0.25, 0.78, 0.58), (0.05, 0.78, 0.6)), ((-0.9, 0.0, -0.6), (-0.4, 0.3, 0.5)), bl=(0.08, 0.6, -0.8)), K(0.45, -18, -50, 0.05, ((0.25, 0.7, 0.6), (0.05, 0.7, 0.65)), ((-0.9, -0.1, -0.6), (-0.5, 0.1, 0.6)), bl=(0.05, 0.65, -0.75)), K(0.7, 0, -20, 0.02, ((0.4, -0.6, 0.6), (0.1, -0.3, 0.9)), DOWN_R, bl=(0.2, 0.9, 0.3))]),
    # daggers
    "DaggerIdle": ("Sword_Idle", "Crouch_Idle_Loop", [K(0, 24, -14, 0.0, ((0.5, -0.65, 0.45), (-0.35, 0.25, 0.85)), ((-0.5, -0.7, 0.2), (0.3, 0.15, 0.9)), bl=(-0.55, 0.6, 0.55), br=(0.45, 0.6, 0.65), lt=0.0), K(0.8, 27, -12, 0.0, ((0.5, -0.65, 0.45), (-0.35, 0.22, 0.85)), ((-0.5, -0.7, 0.2), (0.3, 0.12, 0.9)), bl=(-0.55, 0.6, 0.55), br=(0.45, 0.6, 0.65), lt=0.6), K(1.6, 24, -14, 0.0, ((0.5, -0.65, 0.45), (-0.35, 0.25, 0.85)), ((-0.5, -0.7, 0.2), (0.3, 0.15, 0.9)), bl=(-0.55, 0.6, 0.55), br=(0.45, 0.6, 0.65), lt=0.0)]),
    "StabR": ("Sword_Idle", "Punch_Cross", [K(0, 14, -48, 0.06, ((0.4, -0.5, 0.7), (-0.4, 0.3, 0.85)), ((-0.6, -0.3, -0.7), (0.1, 0.1, 0.95)), bl=(-0.6, 0.6, 0.5), br=(0.3, 0.2, 1), lt=0.1), K(0.09, 26, 40, 0.12, ((0.7, -0.6, -0.2), (0.0, 0.2, 0.9)), ((-0.12, -0.08, 1), (0.05, 0.02, 1)), bl=(-0.4, 0.7, 0.5), br=(0.15, 0.05, 1), lt=0.32), K(0.17, 24, 36, 0.12, ((0.7, -0.6, -0.2), (0.0, 0.2, 0.9)), ((-0.12, -0.08, 1), (0.05, 0.02, 1)), bl=(-0.4, 0.7, 0.5), br=(0.15, 0.05, 1), lt=0.45), K(0.36, 20, -14, 0.04, ((0.5, -0.65, 0.45), (-0.35, 0.25, 0.85)), ((-0.5, -0.7, 0.2), (0.3, 0.15, 0.9)), bl=(-0.55, 0.6, 0.55), br=(0.45, 0.6, 0.65), lt=0.9)]),
    "StabL": ("Sword_Idle", "Punch_Cross", [K(0, 14, 48, 0.06, ((0.6, -0.3, -0.7), (-0.1, 0.1, 0.95)), ((-0.4, -0.5, 0.7), (0.4, 0.3, 0.85)), bl=(-0.3, 0.2, 1), br=(0.6, 0.6, 0.5), lt=0.6), K(0.09, 26, -40, 0.12, ((0.12, -0.08, 1), (-0.05, 0.02, 1)), ((-0.7, -0.6, -0.2), (0.0, 0.2, 0.9)), bl=(-0.15, 0.05, 1), br=(0.4, 0.7, 0.5), lt=0.4), K(0.17, 24, -36, 0.12, ((0.12, -0.08, 1), (-0.05, 0.02, 1)), ((-0.7, -0.6, -0.2), (0.0, 0.2, 0.9)), bl=(-0.15, 0.05, 1), br=(0.4, 0.7, 0.5), lt=0.35), K(0.36, 20, -14, 0.04, ((0.5, -0.65, 0.45), (-0.35, 0.25, 0.85)), ((-0.5, -0.7, 0.2), (0.3, 0.15, 0.9)), bl=(-0.55, 0.6, 0.55), br=(0.45, 0.6, 0.65), lt=0.9)]),
    "StabX": ("Sword_Idle", "Sword_Attack", [K(0, -8, 0, 0.0, ((0.95, 0.2, -0.2), (0.7, 0.6, 0.2)), ((-0.95, 0.2, -0.2), (-0.7, 0.6, 0.2)), bl=(0.5, 0.8, 0.2), br=(-0.5, 0.8, 0.2), lt=0.25), K(0.1, 34, 0, 0.14, ((-0.15, -0.35, 0.95), (-0.75, -0.3, 0.6)), ((0.15, -0.3, 0.95), (0.75, -0.3, 0.6)), bl=(-0.95, -0.1, 0.4), br=(0.95, -0.1, 0.4), lt=0.5), K(0.2, 34, 0, 0.14, ((-0.1, -0.4, 0.95), (-0.8, -0.35, 0.5)), ((0.1, -0.35, 0.95), (0.8, -0.35, 0.5)), bl=(-1, -0.1, 0.2), br=(1, -0.1, 0.2), lt=0.6), K(0.42, 20, -14, 0.04, ((0.5, -0.65, 0.45), (-0.35, 0.25, 0.85)), ((-0.5, -0.7, 0.2), (0.3, 0.15, 0.9)), bl=(-0.55, 0.6, 0.55), br=(0.45, 0.6, 0.65), lt=1.2)]),
    # claws: the whole back goes into every rake
    "ClawIdle": ("Sword_Idle", "Crouch_Idle_Loop", [K(0, 34, 0, 0.0, ((0.7, -0.6, 0.3), (0.1, -0.35, 0.9)), ((-0.7, -0.6, 0.3), (-0.1, -0.35, 0.9)), lt=0.0), K(0.7, 38, 0, 0.0, ((0.75, -0.55, 0.3), (0.12, -0.4, 0.9)), ((-0.75, -0.55, 0.3), (-0.12, -0.4, 0.9)), lt=0.5), K(1.4, 34, 0, 0.0, ((0.7, -0.6, 0.3), (0.1, -0.35, 0.9)), ((-0.7, -0.6, 0.3), (-0.1, -0.35, 0.9)), lt=0.0)]),
    "RakeR": ("Sword_Idle", "Zombie_Scratch", [K(0, 6, -55, 0.05, ((0.6, -0.6, 0.4), (0.0, -0.1, 1)), ((-0.85, 0.5, -0.3), (-0.4, 0.85, 0.1)), lt=0.4), K(0.1, 36, 30, 0.14, ((0.8, -0.5, -0.3), (0.3, -0.4, 0.8)), ((0.05, -0.1, 1), (0.55, -0.45, 0.75)), lt=0.62), K(0.2, 40, 58, 0.15, ((0.8, -0.5, -0.4), (0.3, -0.4, 0.8)), ((0.45, -0.5, 0.75), (0.9, -0.45, 0.2)), lt=0.8), K(0.38, 34, 0, 0.06, ((0.7, -0.6, 0.3), (0.1, -0.35, 0.9)), ((-0.7, -0.6, 0.3), (-0.1, -0.35, 0.9)), lt=1.2)]),
    "RakeL": ("Sword_Idle", "Zombie_Scratch", [K(0, 6, 55, 0.05, ((0.85, 0.5, -0.3), (0.4, 0.85, 0.1)), ((-0.6, -0.6, 0.4), (0.0, -0.1, 1)), lt=0.55), K(0.1, 36, -30, 0.14, ((-0.05, -0.1, 1), (-0.55, -0.45, 0.75)), ((-0.8, -0.5, -0.3), (-0.3, -0.4, 0.8)), lt=0.7), K(0.2, 40, -58, 0.15, ((-0.45, -0.5, 0.75), (-0.9, -0.45, 0.2)), ((-0.8, -0.5, -0.4), (-0.3, -0.4, 0.8)), lt=0.85), K(0.38, 34, 0, 0.06, ((0.7, -0.6, 0.3), (0.1, -0.35, 0.9)), ((-0.7, -0.6, 0.3), (-0.1, -0.35, 0.9)), lt=1.2)]),
    "RakeX": ("Sword_Idle", "Zombie_Scratch", [K(0, -14, 0, -0.02, ((0.8, 0.65, -0.3), (0.4, 0.9, 0.0)), ((-0.8, 0.65, -0.3), (-0.4, 0.9, 0.0)), lt=0.45), K(0.11, 40, 0, 0.15, ((0.05, -0.2, 1), (-0.45, -0.5, 0.75)), ((-0.05, -0.2, 1), (0.45, -0.5, 0.75)), lt=0.65), K(0.22, 46, 0, 0.17, ((-0.2, -0.6, 0.75), (-0.8, -0.55, 0.2)), ((0.2, -0.6, 0.75), (0.8, -0.55, 0.2)), lt=0.85), K(0.44, 34, 0, 0.06, ((0.7, -0.6, 0.3), (0.1, -0.35, 0.9)), ((-0.7, -0.6, 0.3), (-0.1, -0.35, 0.9)), lt=1.2)]),
    # for any of them
    "Spin": ("Sword_Idle", None, [K(0, 12, 30, 0.12, ((0.95, 0.0, 0.2), (0.95, 0.1, 0.1)), ((-0.95, -0.05, 0.2), (-0.98, 0.0, 0.1)), bl=(1, 0.05, -0.1), br=(-1, 0.02, 0.05)), K(0.2, 14, 32, 0.13, ((0.95, 0.03, 0.2), (0.95, 0.12, 0.1)), ((-0.95, -0.02, 0.2), (-0.98, 0.02, 0.1)), bl=(1, 0.05, -0.1), br=(-1, 0.02, 0.05)), K(0.4, 12, 30, 0.12, ((0.95, 0.0, 0.2), (0.95, 0.1, 0.1)), ((-0.95, -0.05, 0.2), (-0.98, 0.0, 0.1)), bl=(1, 0.05, -0.1), br=(-1, 0.02, 0.05))]),
    "Leap": ("Sword_Idle", "NinjaJump_Idle_Loop", [K(0, -10, 0, -0.05, ((0.35, 0.8, 0.2), (-0.25, 0.9, -0.2)), ((-0.35, 0.8, 0.2), (0.25, 0.9, -0.2)), bl=(0.0, 0.5, -0.9), br=(0.0, 0.5, -0.9), lt=0), K(0.24, -26, 0, -0.05, ((0.3, 0.9, 0.0), (-0.25, 0.8, -0.5)), ((-0.3, 0.9, 0.0), (0.25, 0.8, -0.5)), bl=(0.0, 0.1, -1), br=(0.0, 0.1, -1), lt=0.2), K(0.36, 38, 0, 0.05, ((0.15, -0.3, 0.95), (-0.15, -0.7, 0.7)), ((-0.15, -0.3, 0.95), (0.15, -0.7, 0.7)), bl=(0, -0.6, 0.85), br=(0, -0.6, 0.85), lt=0.3), K(0.6, 46, 0, 0.16, ((0.15, -0.45, 0.9), (-0.15, -0.8, 0.6)), ((-0.15, -0.45, 0.9), (0.15, -0.8, 0.6)), bl=(0, -0.7, 0.75), br=(0, -0.7, 0.75), lt=0.3), K(0.9, 8, 0, 0.03, DOWN_L, DOWN_R, lt=0.3)]),
    "Dash": ("Sprint_Loop", "Sprint_Loop", [K(0, 38, 0, 0.12, ((0.5, -0.4, -0.85), (0.35, -0.1, -0.95)), ((-0.5, -0.4, -0.85), (-0.35, -0.1, -0.95)), bl=(0.1, 0.1, -1), br=(-0.1, 0.1, -1), lt=0.12), K(0.2, 40, 0, 0.13, ((0.5, -0.4, -0.85), (0.35, -0.1, -0.95)), ((-0.5, -0.4, -0.85), (-0.35, -0.1, -0.95)), bl=(0.1, 0.1, -1), br=(-0.1, 0.1, -1), lt=0.3)]),
}
LOOPS = ("SwordGuard", "SpearIdle", "HammerIdle", "BowIdle", "DaggerIdle", "ClawIdle", "Spin")


def fist(w, n, way):
    """turn a fist so that what it holds points along `way`, the fingers as near the forearm's line as that allows"""
    z = np.asarray(way, float); z = z / np.linalg.norm(z); y = w[n].apply([0, 1, 0]); y = y - z * (y @ z)
    if np.linalg.norm(y) < 1e-3: y = np.cross(z, [1, 0, 0])
    y = y / np.linalg.norm(y); w[n] = R.from_matrix(np.stack([np.cross(y, z), y, z], 1))


def hero(a, name):
    base, legs, keys = HERO[name]
    _, tr, hips = a.clip(base); low = LEGS(legs) if legs else None
    times = np.array([k["t"] for k in keys]); quats = {n: [] for n in tr}; hp = []
    LOW = ("DEF-hips", "DEF-thigh", "DEF-shin", "DEF-foot", "DEF-toe")
    inv = tr["root"][0].inv()
    for k in keys:
        i0 = 0 if low is None else min(int(round((k["lt"] or 0) * FPS)), len(low[0]) - 1)
        loc = {n: (low[1][n][i0] if low is not None and n.startswith(LOW) else v[0]) for n, v in tr.items()}; w = {}
        dirs = {}
        for s in SIDE2:
            if k[s]: dirs |= {f"DEF-upper_arm.{s}": k[s][0], f"DEF-forearm.{s}": k[s][1], f"DEF-hand.{s}": k[s][1]}
        up0 = None
        for i in a.order:
            n = a.name[i]; p = a.up.get(i)
            w[n] = w[a.name[p]] * loc[n] if p in a.name else loc[n]
            if n == "DEF-spine.001" and low is not None:      # the back starts from upright, whatever the legs' clip does with it
                w[n] = R.from_quat(R.concatenate([w[n], REST_UP[n]]).as_quat()[1])
            if n.startswith("DEF-spine"): w[n] = R.from_euler("YX", [k["twist"] / 3, k["bend"] * 0.66 / 3], degrees=True) * w[n]
            if n in ("DEF-neck", "DEF-head"): w[n] = R.from_euler("YX", [-k["twist"] * 0.45, -max(k["bend"], 0) * 0.34], degrees=True) * w[n]    # he looks where he strikes
            if n in dirs: pose_dir(a, w, n, dirs[n])
            if n == "DEF-hand.L" and k["bl"]: fist(w, n, k["bl"])
            if n == "DEF-hand.R" and k["br"]: fist(w, n, k["br"])
            loc[n] = w[a.name[p]].inv() * w[n] if p in a.name else w[n]
            quats[n].append(loc[n].as_quat())
        hp.append((low[2][i0] if low is not None else hips[0]) + inv.apply([0, -k["drop"], 0]))
    t = np.linspace(0, times[-1], max(round(times[-1] * FPS), 2) + 1); ease = lambda x: x * x * (3 - 2 * x)
    q = np.clip(np.searchsorted(times, t, "right") - 1, 0, len(times) - 2); u = ease((t - times[q]) / (times[q + 1] - times[q])); tt = times[q] + u * (times[q + 1] - times[q])
    return t, {n: Slerp(times, R.from_quat(np.array(v)))(tt) for n, v in quats.items()}, np.stack([np.interp(tt, times, np.array(hp)[:, d]) for d in range(3)], 1)


SIDE2 = ("L", "R")
REST_UP = {}
LEGS = None      # a clip of either library, on the first one's bones

if __name__ == "__main__":
    a, b = Lib(os.path.join(A, "ual1", "lib.glb")), Lib(os.path.join(A, "ual2", "lib.glb"))
    ta = {n: v[0] for n, v in a.whole(a.clip("A_TPose")[1]).items()}; tb = {n: v[0] for n, v in b.whole(b.clip("A_TPose")[1]).items()}
    H1 = ta["root"].apply(a.clip("A_TPose")[2][0]); H2 = tb["root"].apply(b.clip("A_TPose")[2][0]); k = H1[1] / H2[1]
    print("hips", H1, H2, k)
    REST_UP["DEF-spine.001"] = ta["DEF-spine.001"]
    LEGS = lambda n: a.clip(n) if any(q["name"] == n for q in a.j["animations"]) else carry(b, a, n, tb, ta, k)
    clips = {n: a.clip(n) for n in ONE} | {n: carry(b, a, n, tb, ta, k) for n in TWO} | {n: own(a, n) for n in OWN} | {n + ("_Loop" if n in LOOPS else ""): hero(a, n) for n in HERO}
    buf, views, accs = bytearray(), [], []
    def put(x, t, mm=False):
        x = np.ascontiguousarray(x.astype("f4")); views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": x.nbytes}); buf.extend(x.tobytes())
        accs.append({"bufferView": len(views) - 1, "componentType": 5126, "count": len(x), "type": t} | ({"min": [float(x.min())], "max": [float(x.max())]} if mm else {})); return len(accs) - 1
    num = {i: q + 1 for q, i in enumerate(a.jo)}
    nodes = [{"name": "Rig", "children": [num[a.jo[0]], len(a.jo) + 1]}] + [{q: v for q, v in a.j["nodes"][i].items() if q in ("name", "translation", "rotation", "scale")} | ({"children": [num[c] for c in a.j["nodes"][i]["children"]]} if a.j["nodes"][i].get("children") else {}) for i in a.jo] + [{"name": "Speck", "mesh": 0, "skin": 0}]
    w, _ = g.world(a.j)
    speck = {"POSITION": put(np.zeros((3, 3)) + np.eye(3) * 1e-4, "VEC3")}   # a skin needs a mesh, a speck will do
    accs[-1] |= {"min": [0, 0, 0], "max": [1e-4] * 3}
    x = np.zeros((3, 4), "u1"); views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": x.nbytes}); buf.extend(x.tobytes()); accs.append({"bufferView": len(views) - 1, "componentType": 5121, "count": 3, "type": "VEC4"}); speck["JOINTS_0"] = len(accs) - 1
    speck["WEIGHTS_0"] = put(np.tile([1.0, 0, 0, 0], (3, 1)), "VEC4")
    ibm = put(np.stack([np.linalg.inv(w[i]).T.ravel() for i in a.jo]), "MAT4")
    anims = []
    for n, (t, tr, hips) in clips.items():
        s, c, ti = [], [], put(t, "SCALAR", True)
        for i in a.jo:
            q = tr[a.name[i]].as_quat()
            for m in range(1, len(q)):
                if q[m] @ q[m - 1] < 0: q[m] *= -1
            if np.abs(q - q[0]).max() < 1e-3: tt, q = put(t[:1], "SCALAR", True), q[:1]
            else: tt = ti
            s.append({"input": tt, "output": put(q, "VEC4"), "interpolation": "LINEAR"}); c.append({"sampler": len(s) - 1, "target": {"node": num[i], "path": "rotation"}})
        s.append({"input": ti, "output": put(hips, "VEC3"), "interpolation": "LINEAR"}); c.append({"sampler": len(s) - 1, "target": {"node": num[a.by["DEF-hips"]], "path": "translation"}})
        anims.append({"name": n, "samplers": s, "channels": c})
    out = {"asset": {"version": "2.0", "copyright": "Universal Animation Library 1 & 2 by Quaternius, CC0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nodes, "accessors": accs, "bufferViews": views, "meshes": [{"primitives": [{"attributes": speck}]}],
           "skins": [{"joints": [num[i] for i in a.jo], "inverseBindMatrices": ibm}], "animations": anims, "buffers": [{"byteLength": len(buf)}]}
    s = json.dumps(out).encode(); s += b" " * (-len(s) % 4)
    while len(buf) % 4: buf.append(0)
    p = os.path.join(g.OUT, "clips.glb"); open(p, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(buf)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(buf), 0x004E4942) + buf)
    print("ok", len(anims), "clips", os.path.getsize(p) // 1024, "KB")
