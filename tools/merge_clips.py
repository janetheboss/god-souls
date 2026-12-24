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

if __name__ == "__main__":
    a, b = Lib(os.path.join(A, "ual1", "lib.glb")), Lib(os.path.join(A, "ual2", "lib.glb"))
    ta = {n: v[0] for n, v in a.whole(a.clip("A_TPose")[1]).items()}; tb = {n: v[0] for n, v in b.whole(b.clip("A_TPose")[1]).items()}
    H1 = ta["root"].apply(a.clip("A_TPose")[2][0]); H2 = tb["root"].apply(b.clip("A_TPose")[2][0]); k = H1[1] / H2[1]
    print("hips", H1, H2, k)
    clips = {n: a.clip(n) for n in ONE} | {n: carry(b, a, n, tb, ta, k) for n in TWO} | {n: own(a, n) for n in OWN}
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
