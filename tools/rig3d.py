"""Gives a model (tools/_gen/m3d/<id>.glb, from tools/comfy/gen_3d.py) the skeleton of the animation library (art/models/clips.glb, CC0),
fitted to its own body, so every clip of the library moves it. Joints are marked by eye on its front view (tools/rig_marks.json):
{"<id>": {"neck": [x, y], ...}} in fractions of the figure's box, x to the right of the picture, y down; a third number, when given,
is the depth (0 back, 1 front) of the body there, else its middle; a fourth number makes it the depth in the whole box.
Skinning is by distance through the body (a solid made of small cubes), so a hand beside a thigh does not pull it along.
Run: python tools/rig3d.py <id> ...   -> art/models/<id>.glb
"""
import io, json, os, re, struct, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi, sparse
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, OUT = os.path.join(ROOT, "tools", "_gen", "m3d"), os.path.join(ROOT, "art", "models")
TYPES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
COMP = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
GRID = 190            # cubes along the body's longest side: fine enough that a hand beside the hip does not touch it


def read(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def acc(j, bin_, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
    k = TYPES[a["type"]]; t = np.dtype(COMP[a["componentType"]])
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0); step = v.get("byteStride", 0) or k * t.itemsize
    raw = np.frombuffer(bin_, np.uint8, count=(a["count"] - 1) * step + k * t.itemsize, offset=o)
    out = np.lib.stride_tricks.as_strided(raw, (a["count"], k * t.itemsize), (step, 1)).copy().view(t).reshape(a["count"], k)
    if a.get("normalized"): out = out / np.iinfo(t).max
    return out


def mat(n):
    if "matrix" in n: return np.array(n["matrix"], float).reshape(4, 4).T
    m = np.eye(4); x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def quat(r):
    from scipy.spatial.transform import Rotation
    return Rotation.from_matrix(r).as_quat()


def world(j):
    out, up = {}, {}
    for i, n in enumerate(j["nodes"]):
        for c in n.get("children", []): up[c] = i
    def of(i):
        if i not in out: out[i] = (of(up[i]) if i in up else np.eye(4)) @ mat(j["nodes"][i])
        return out[i]
    for i in range(len(j["nodes"])): of(i)
    return out, up


def turn(a, b):
    """The smallest rotation that carries direction a onto b."""
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b); v = np.cross(a, b); c = a @ b
    if c < -0.9999: return -np.eye(3)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


def load_mesh(path):
    j, b = read(path); w, _ = world(j)
    P, N, U, F, mats, off = [], [], [], [], [], 0
    for i, n in enumerate(j["nodes"]):
        if "mesh" not in n: continue
        for pr in j["meshes"][n["mesh"]]["primitives"]:
            p = acc(j, b, pr["attributes"]["POSITION"]).astype(float); m = w[i] if "skin" not in n else np.eye(4)
            P.append(p @ m[:3, :3].T + m[:3, 3])
            N.append((acc(j, b, pr["attributes"]["NORMAL"]).astype(float) if "NORMAL" in pr["attributes"] else np.zeros_like(p)) @ m[:3, :3].T)
            U.append(acc(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in pr["attributes"] else np.zeros((len(p), 2)))
            f = acc(j, b, pr["indices"]).reshape(-1, 3).astype(int) + off; F.append(f); mats.append((pr.get("material"), len(f))); off += len(p)
    return j, b, np.vstack(P), np.vstack(N), np.vstack(U), np.vstack(F), mats


def solid(P, F):
    """The body as cubes: points strewn over its skin, then filled."""
    lo = P.min(0); h = (P.max(0) - lo).max() / GRID
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
    k = np.maximum((area / (h * h) * 6).astype(int), 1)
    t = np.repeat(np.arange(len(F)), k); r = np.random.default_rng(1).random((len(t), 2)); r[r.sum(1) > 1] = 1 - r[r.sum(1) > 1]
    pts = np.vstack([P, a[t] + (b - a)[t] * r[:, :1] + (c - a)[t] * r[:, 1:]])
    g = np.zeros(np.ceil((P.max(0) - lo) / h).astype(int) + 5, bool)
    q = ((pts - lo) / h).astype(int) + 2; g[q[:, 0], q[:, 1], q[:, 2]] = True
    return ndi.binary_fill_holes(g), lo - 2 * h, h


def weights(P, F, bones, hold, never=None):
    """bones: [(first, last point)]. hold: {bone: [(a, b, radius)]} parts that go with one bone and nothing else (a blade in the hand)."""
    g, lo, h = solid(P, F)
    idx = -np.ones(g.shape, int); cells = np.argwhere(g); idx[g] = np.arange(len(cells))
    rows, cols, d = [], [], []
    for s in [(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if (x, y, z) > (0, 0, 0)]:
        n = cells + s; ok = idx[n[:, 0], n[:, 1], n[:, 2]] >= 0
        rows.append(np.flatnonzero(ok)); cols.append(idx[n[ok, 0], n[ok, 1], n[ok, 2]]); d.append(np.full(ok.sum(), np.linalg.norm(s)))
    net = sparse.csr_matrix((np.concatenate(d), (np.concatenate(rows), np.concatenate(cols))), shape=(len(cells),) * 2)
    tree = cKDTree((cells + 0.5) * h + lo)
    near = tree.query(P)[1]
    D = np.empty((len(P), len(bones)))
    for i, (a, b) in enumerate(bones):
        line = a + (b - a) * np.linspace(0.04, 0.96, 24)[:, None]
        src = np.unique(tree.query(line)[1])
        dist = dijkstra(net, directed=False, indices=src, min_only=True)[near] * h
        seg = b - a; t = np.clip((P - a) @ seg / max(seg @ seg, 1e-9), 0, 1)
        D[:, i] = np.maximum(np.where(np.isfinite(dist), dist, 9.0), np.linalg.norm(P - a - t[:, None] * seg, axis=1))
    if never is not None: D[np.ix_(never[0], never[1])] = 9.0      # a wide belly does not go with the arms beside it
    W = 1.0 / (D / D.min(1, keepdims=True).clip(1e-4)) ** 5 * (D < D.min(1, keepdims=True) * 2.2 + h)
    W /= W.sum(1, keepdims=True)
    # soften over the skin: points at one place (seams) count as one
    _, same = np.unique(np.round(P / (h * 0.05)).astype(int), axis=0, return_inverse=True); same = same.ravel(); m = same.max() + 1
    e = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); e = same[np.vstack([e, e[:, ::-1]])]
    A = sparse.csr_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(m, m)); A.data[:] = 1; A = sparse.diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A
    S = np.zeros((m, len(bones))); np.add.at(S, same, W); S /= np.bincount(same, minlength=m)[:, None]
    for _ in range(6): S = 0.5 * S + 0.5 * (A @ S)
    W = S[same]
    for i, segs in hold.items():
        for a, b, r in segs:
            t = np.clip((P - a) @ (b - a) / max((b - a) @ (b - a), 1e-9), 0, 1)
            on = np.linalg.norm(P - a - t[:, None] * (b - a), axis=1) < r
            W[on] = 0; W[on, i] = 1
    W = np.nan_to_num(W); keep = np.argsort(-W, 1)[:, :4]; V = np.take_along_axis(W, keep, 1); V[V < 0.02] = 0; V[V.sum(1) <= 0, 0] = 1; short = 4 - keep.shape[1]
    keep, V = np.pad(keep, ((0, 0), (0, short))), np.pad(V, ((0, 0), (0, short)))      # the file wants four a point, be there four bones or not
    return keep, V / V.sum(1, keepdims=True), D


def depth(P, x, y, z, span):
    """A marked point in 3D: at depth z of the body there (0 back, 1 front), its middle when none is given."""
    r = span * 0.03
    for _ in range(6):
        on = (abs(P[:, 0] - x) < r) & (abs(P[:, 1] - y) < r)
        if on.sum() > 6: break
        r *= 1.6
    lo, hi = np.percentile(P[on, 2], [4, 96])
    return np.array([x, y, lo + (hi - lo) * (0.5 if z is None else z)])


SIDES = ("L", "R")
PARTS = [("upper_arm", "elbow"), ("forearm", "wrist"), ("hand", "fingers"), ("thigh", "knee"), ("shin", "ankle"), ("foot", "toe")]


def fit(name, marks, P):
    """The library's joints placed in this body. Returns {bone: (where, which way)} and the bones that carry skin."""
    lo, hi = P.min(0), P.max(0); H = hi[1] - lo[1]
    at = {k: np.array([lo[0] + v[0] * (hi[0] - lo[0]), hi[1] - v[1] * H, lo[2] + v[2] * (hi[2] - lo[2])]) if len(v) > 3 else depth(P, lo[0] + v[0] * (hi[0] - lo[0]), hi[1] - v[1] * H, v[2] if len(v) > 2 else None, H) for k, v in marks.items() if k not in ("hold", "cape", "glow", "wing", "hips_turn", "mirror", "cut", "push", "crumbs", "apart", "legs")}
    J = {"DEF-hips": at["hips"], "DEF-neck": at["neck"], "DEF-head": at["head"], "top": at["top"]}
    for i, f in ((1, 0.18), (2, 0.42), (3, 0.70)): J[f"DEF-spine.00{i}"] = at["hips"] * (1 - f) + at["neck"] * f
    for s in SIDES:
        J[f"DEF-shoulder.{s}"] = at["neck"] * 0.78 + at["shoulder" + s] * 0.22 - np.array([0, H * 0.02, 0])
        for b, k in (("upper_arm", "shoulder"), ("forearm", "elbow"), ("hand", "wrist"), ("thigh", "hip"), ("shin", "knee"), ("foot", "ankle"), ("toe", "toe")): J[f"DEF-{b}.{s}"] = at[k + s]
        J["fingers" + s] = at["fingers" + s]
    return J, at


def only(F, mats, keep):
    """the faces kept, and how many of them each material has"""
    new, o = [], 0
    for m, n in mats: new.append((m, int(keep[o:o + n].sum()))); o += n
    return F[keep], new


def crumbs(P, F, mats):
    """without the scraps that hang on nothing (fewer than 1 face in 200)"""
    _, same = np.unique(np.round(P / (np.ptp(P[:, 1]) * 1e-5)).astype(int), axis=0, return_inverse=True); f = same.ravel()[F]; e = np.vstack([f[:, :2], f[:, 1:]])
    part = sparse.csgraph.connected_components(sparse.csr_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(f.max() + 1,) * 2), directed=False)[1][f[:, 0]]
    return only(F, mats, np.bincount(part)[part] >= len(F) / 200)


def rig(name, marks):
    lib, lb = read(os.path.join(OUT, "clips.glb")); lw, up = world(lib)
    joints = lib["skins"][0]["joints"]; nm = {i: lib["nodes"][i]["name"] for i in joints}; by = {v: k for k, v in nm.items()}
    j, b, P, N, U, F, mats = load_mesh(os.path.join(SRC, name + ".glb"))
    if marks.get("cut"):         # [x0, y0, x1, y1] of the front view: the ground he was painted on, a root between his feet
        x_ = (P[:, 0] - P[:, 0].min()) / np.ptp(P[:, 0]); y_ = (P[:, 1].max() - P[:, 1]) / np.ptp(P[:, 1])
        for a, b_, c, d in (marks["cut"] if isinstance(marks["cut"][0], list) else [marks["cut"]]): keepf = ~((x_ > a) & (x_ < c) & (y_ > b_) & (y_ < d))[F].any(1); F, mats = only(F, mats, keepf)
    if marks.get("crumbs"): F, mats = crumbs(P, F, mats)
    if marks.get("push"):        # [x0, y0, x1, y1, how deep it begins (0 back - 1 front), how far]: what hangs in the air before him goes back into the body
        x0, y0, x1, y1, z_, by_ = marks["push"]; q_ = (P - P.min(0)) / np.ptp(P, axis=0); P[(q_[:, 0] > x0) & (q_[:, 0] < x1) & (1 - q_[:, 1] > y0) & (1 - q_[:, 1] < y1) & (q_[:, 2] > z_), 2] -= by_ * np.ptp(P[:, 2])
    if marks.get("mirror"):      # he holds his weapon in the wrong hand for the library: seen in a mirror it is the right one
        P[:, 0] *= -1; N[:, 0] *= -1; F = F[:, ::-1]; sw = lambda n: n[:-1] + {"L": "R", "R": "L"}[n[-1]] if n[-1] in "LR" else n
        turned = lambda v: [1 - v[0]] + list(v[1:])
        marks = {sw(n): (v if n in ("mirror", "cut") else [[sw(h[0]), *[turned(q) if isinstance(q, list) else q for q in h[1:]]] for h in v] if n == "hold" else [[turned(q) for q in c] for c in v] if n == "cape" else turned(v)) for n, v in marks.items()}
    J, at = fit(name, marks, P)
    # stand it as tall in the leg as the library's man, feet on the ground
    leg = lambda q: np.mean([np.linalg.norm(q("thigh", s) - q("shin", s)) + np.linalg.norm(q("shin", s) - q("foot", s)) for s in SIDES])
    k = leg(lambda b_, s: lw[by[f"DEF-{b_}.{s}"]][:3, 3]) / leg(lambda b_, s: J[f"DEF-{b_}.{s}"])
    drop = np.array([J["DEF-hips"][0], P[np.unique(F), 1].min(), J["DEF-hips"][2]])
    P0, lo0, hi0 = P, P.min(0), P.max(0)
    P = (P - drop) * k; J = {a: (v - drop) * k for a, v in J.items()}; at = {a: (v - drop) * k for a, v in at.items()}
    child = {"DEF-hips": "DEF-spine.001", "DEF-spine.001": "DEF-spine.002", "DEF-spine.002": "DEF-spine.003", "DEF-spine.003": "DEF-neck", "DEF-neck": "DEF-head"}
    for s in SIDES:
        child |= {f"DEF-shoulder.{s}": f"DEF-upper_arm.{s}", f"DEF-upper_arm.{s}": f"DEF-forearm.{s}", f"DEF-forearm.{s}": f"DEF-hand.{s}", f"DEF-thigh.{s}": f"DEF-shin.{s}", f"DEF-shin.{s}": f"DEF-foot.{s}", f"DEF-foot.{s}": f"DEF-toe.{s}"}
    bind = {}
    for i in joints:                          # parents come first in the library's list
        n = nm[i]; r0 = lw[i][:3, :3]; r0 = r0 / np.linalg.norm(r0, axis=0)
        par = up[i]
        if n == "root": m = np.eye(4); m[:3, :3] = r0
        else:
            m = np.eye(4); pm, p0 = bind[par], lw[par]
            carry = pm[:3, :3] @ (p0[:3, :3] / np.linalg.norm(p0[:3, :3], axis=0)).T
            if n in child: ref, new = lw[by[child[n]]][:3, 3] - lw[i][:3, 3], J[child[n]] - J[n]
            elif n == "DEF-head": ref, new = np.array([0, 1.0, 0]), J["top"] - J[n]
            elif n.startswith("DEF-hand"): ref, new = lw[by["DEF-f_middle.02." + n[-1]]][:3, 3] - lw[i][:3, 3], J["fingers" + n[-1]] - J[n]
            else: ref = new = None
            m[:3, :3] = (turn(carry @ ref, new) @ carry if ref is not None else carry) @ r0
            m[:3, 3] = J[n] if n in J else pm[:3, 3] + carry @ (lw[i][:3, 3] - p0[:3, 3])
            if n == "DEF-hips" and "hips_turn" not in marks: m[:3, :3] = r0
        bind[i] = m
    # what hangs from him (a cape): chains of bones the library knows nothing of; the game swings them (Puppets.sway)
    lib = json.loads(json.dumps(lib)); joints = list(joints); hang = []
    for c, line in enumerate(marks.get("cape", [])):
        pts = [(depth(P0, lo0[0] + v[0] * (hi0[0] - lo0[0]), hi0[1] - v[1] * (hi0[1] - lo0[1]), v[2] if len(v) > 2 else 0.0, hi0[1] - lo0[1]) - drop) * k for v in line]
        par = by["DEF-hips"] if pts[0][1] < J["DEF-hips"][1] * 0.6 + J["DEF-neck"][1] * 0.4 else by["DEF-spine.003"]     # a coat's skirt hangs from the belt, a cloak from the shoulders
        for q in range(len(pts) - 1):
            i = len(lib["nodes"]); n = f"cape{c}_{q}"; m = np.eye(4); m[:3, 3] = pts[q]; local = np.linalg.inv(bind[par]) @ m
            lib["nodes"].append({"name": n, "rotation": quat(local[:3, :3]).tolist(), "translation": local[:3, 3].tolist()}); lib["nodes"][par].setdefault("children", []).append(i)
            joints.append(i); nm[i] = n; by[n] = i; up[i] = par; bind[i] = m; par = i; hang.append((n, pts[q], pts[q + 1]))
    whole = lambda v: (np.array([lo0[0] + v[0] * (hi0[0] - lo0[0]), hi0[1] - v[1] * (hi0[1] - lo0[1]), lo0[2] + v[2] * (hi0[2] - lo0[2])]) - drop) * k
    for c, (a_, e_) in enumerate(marks.get("wing", [])):      # a wing is one stiff bone from his back to its tip; the game beats them (Puppets.flap)
        i = len(lib["nodes"]); par = by["DEF-spine.003"]; n = f"wing{c}"; m = np.eye(4); m[:3, 3] = whole(a_); local = np.linalg.inv(bind[par]) @ m
        lib["nodes"].append({"name": n, "rotation": quat(local[:3, :3]).tolist(), "translation": local[:3, 3].tolist()}); lib["nodes"][par].setdefault("children", []).append(i)
        joints.append(i); nm[i] = n; by[n] = i; up[i] = par; bind[i] = m; hang.append((n, whole(a_), whole(e_)))
    for c, (on, v) in enumerate(marks.get("glow", [])):      # a bone that carries nothing: where the game hangs a light
        i = len(lib["nodes"]); par = by["DEF-" + on]; m = np.eye(4); m[:3, 3] = (np.array([lo0[0] + v[0] * (hi0[0] - lo0[0]), hi0[1] - v[1] * (hi0[1] - lo0[1]), lo0[2] + v[2] * (hi0[2] - lo0[2])]) - drop) * k
        local = np.linalg.inv(bind[par]) @ m; lib["nodes"].append({"name": f"glow{c}", "rotation": quat(local[:3, :3]).tolist(), "translation": local[:3, 3].tolist()}); lib["nodes"][par].setdefault("children", []).append(i)
        joints.append(i); nm[i] = f"glow{c}"; by[f"glow{c}"] = i; up[i] = par; bind[i] = m
    # who carries skin, and along which line
    skin, seg = [h_[0] for h_ in hang], [(h_[1], h_[2]) for h_ in hang]
    ends = dict(child) | {"DEF-head": "top"} | {f"DEF-hand.{s}": "fingers" + s for s in SIDES}
    for n, e in ends.items():
        if n in J: skin.append(n); seg.append((J[n], J[e]))
    for s in SIDES:
        t = J[f"DEF-toe.{s}"]; skin.append(f"DEF-toe.{s}"); seg.append((t, t + (t - J[f"DEF-foot.{s}"]) * 0.35))
    hold = {}
    for bone, a, e, r in marks.get("hold", []):
        if isinstance(a, str): pa, pb = at[a], at[e]
        else:       # a line drawn on the front view: how deep it runs is read off the points it covers
            size = hi0 - lo0; two = [np.array([lo0[0] + v[0] * size[0], hi0[1] - v[1] * size[1]]) for v in (a, e)]; d2 = two[1] - two[0]
            t_ = (P0[:, :2] - two[0]) @ d2 / (d2 @ d2); off = np.linalg.norm(P0[:, :2] - two[0] - t_[:, None] * d2, axis=1); on = (t_ > 0.0) & (t_ < 1.0) & (off < r * size[1] * 0.7)
            z1 = np.polyfit(t_[on], P0[on, 2], 1) if on.sum() > 8 else np.array([0.0, float(np.median(P0[:, 2]))])
            for _ in range(4):      # what lies off the line (a leg behind the blade) is let go
                res = abs(np.polyval(z1, t_[on]) - P0[on, 2]); good = res < max(np.percentile(res, 70), 0.012 * size[1]); z1 = np.polyfit(t_[on][good], P0[on, 2][good], 1)
            pa, pb = [(np.array([*q_, np.polyval(z1, t0)]) - drop) * k for q_, t0 in zip(two, (0, 1))]
        hold.setdefault(skin.index("DEF-" + bone), []).append((pa, pb, r * np.ptp(P[:, 1])))
    never = None
    if marks.get("belly"):       # [x0, y0, x1, y1] of the front view
        x0, y0, x1, y1 = marks["belly"]; q_ = (P0 - lo0) / (hi0 - lo0); never = (np.flatnonzero((q_[:, 0] > x0) & (q_[:, 0] < x1) & (1 - q_[:, 1] > y0) & (1 - q_[:, 1] < y1)), [i for i, n in enumerate(skin) if any(a in n for a in ("shoulder", "arm", "hand", "thumb", "f_"))])
    who, w, far_ = weights(P, F, seg, hold, never)
    if marks.get("apart"):       # [x0, y0, x1, y1] of the front view: cloth beside an arm, never moved by it, and no thread between the two
        limb = np.array(["arm" in n or "hand" in n or "f_" in n or "thumb" in n for n in skin]); q_ = (P0 - lo0) / (hi0 - lo0); free = np.zeros(len(P), bool)
        for x0, y0, x1, y1 in marks["apart"]: free |= (q_[:, 0] > x0) & (q_[:, 0] < x1) & (1 - q_[:, 1] > y0) & (1 - q_[:, 1] < y1)
        w = np.where(free[:, None] & limb[who], 0, w); none = w.sum(1) < 1e-6; side = np.where(P[:, 0] < 0, skin.index("DEF-thigh.R"), skin.index("DEF-thigh.L")); who[none, 0] = side[none]; w[none, 0] = 1; w = w / w.sum(1, keepdims=True)
        armed = np.take_along_axis(limb[who], w.argmax(1)[:, None], 1)[:, 0]; keepf = ~(free[F].any(1) & armed[F].any(1)); F, mats = only(F, mats, keepf)
    if hang:     # what lies as far back as the cape is the cape's alone: it never clings to a boot
        q = np.vstack([[a, b_] for _, a, b_ in hang]); o = np.argsort(q[:, 1]); tall = np.ptp(P[:, 1])
        back = np.interp(P[:, 1], q[o, 1], q[o, 2]); cloth = np.flatnonzero((P[:, 2] < back + 0.045 * tall) & (P[:, 1] < q[:, 1].max() + 0.03 * tall) | (red_at(j, b, U) & (P[:, 2] < J["DEF-hips"][2]) & (P[:, 1] < J["DEF-neck"][1])))
        if marks.get("legs"):    # a leg that stands back is still a leg: what is nearer to it, felt through the body, than to the cloth is never the cloth's
            low = [i for i, n in enumerate(skin) if n[4:-2] in ("thigh", "shin", "foot", "toe")]; own = far_[:, :len(hang)].min(1); leg_ = far_[:, low].min(1) < own; cloth = np.union1d(cloth[~leg_[cloth]], np.flatnonzero((own < far_[:, len(hang):].min(1)) & (P[:, 1] < J["DEF-hips"][1])))
            w = np.where(leg_[:, None] & (who < len(hang)), 0, w); none = w.sum(1) < 1e-6; who[none, 0] = np.array(low)[far_[none][:, low].argmin(1)]; w[none, 0] = 1; w = w / w.sum(1, keepdims=True)
        A_, B_ = np.array([h_[1] for h_ in hang]), np.array([h_[2] for h_ in hang]); D_ = []
        for a_, b_ in zip(A_, B_):
            t_ = np.clip((P[cloth] - a_) @ (b_ - a_) / ((b_ - a_) @ (b_ - a_)), 0, 1); D_.append(np.linalg.norm(P[cloth] - a_ - t_[:, None] * (b_ - a_), axis=1))
        D_ = np.array(D_).T; W_ = 1 / (D_ + 0.02 * tall) ** 3; k4 = np.argsort(-W_, 1)[:, :4]; v4 = np.take_along_axis(W_, k4, 1); short = 4 - k4.shape[1]; k4 = np.pad(k4, ((0, 0), (0, short))); v4 = np.pad(v4, ((0, 0), (0, short))); who[cloth] = k4; w[cloth] = v4 / v4.sum(1, keepdims=True)
        is_c = np.zeros(len(P), bool); is_c[cloth] = True; mix = is_c[F].any(1) & ~is_c[F].all(1) & (P[F][..., 1].mean(1) < q[:, 1].max() - 0.06 * tall)   # threads from the cape to a leg
        keepf = ~mix; new, o_ = [], 0
        for m_, n_ in mats: new.append((m_, int(keepf[o_:o_ + n_].sum()))); o_ += n_
        F, mats = F[keepf], new
    tall = np.ptp(P[:, 1])
    for i_, segs in hold.items():      # a blade is the fist's alone: no thread runs from it to a leg or a cloak
        on = np.zeros(len(P), bool)
        for a_, b_, r_ in segs:
            t_ = np.clip((P - a_) @ (b_ - a_) / max((b_ - a_) @ (b_ - a_), 1e-9), 0, 1); on |= np.linalg.norm(P - a_ - t_[:, None] * (b_ - a_), axis=1) < r_
        who[on] = i_; w[on] = 0; w[on, 0] = 1
        hand = "hand" in skin[i_]; far = np.linalg.norm(P[F].mean(1) - (J["fingers" + skin[i_][-1]] if hand else J[skin[i_]]), axis=1) > (0.09 if hand else 0.05 if "foot" in skin[i_] else 0.2) * tall      # wings and what is slung on his back may touch the coat near the spine
        keepf = ~(on[F].any(1) & ~on[F].all(1) & far); new, o_ = [], 0
        for m_, n_ in mats: new.append((m_, int(keepf[o_:o_ + n_].sum()))); o_ += n_
        F, mats = F[keepf], new
    if marks.get("crumbs"): F, mats = crumbs(P, F, mats)
    slot = np.array([joints.index(by[n]) for n in skin])
    write(name, j, b, P, N, U, F, mats, lib, joints, nm, up, bind, slot[who], w)


def weapon(name, marks):
    """marks: {"grip": [x, y], "tip": [x, y], "long": metres from end to end}: turned so that it points along +z from the fist, its flat
    side to x, "front" (a direction in the model as it came) to the fingers, and set down as a plain mesh."""
    j, b, P, N, U, F, mats = load_mesh(os.path.join(SRC, name + ".glb"))
    if "below" in marks:         # the rag it was painted standing on
        F, mats = only(F, mats, ((P[:, 1].max() - P[:, 1]) / np.ptp(P[:, 1]) < marks["below"])[F].all(1)); used, inv = np.unique(F, return_inverse=True); P, N, U, F = P[used], N[used], U[used], inv.reshape(F.shape)
    lo, hi = P.min(0), P.max(0); H = hi[1] - lo[1]
    at = lambda v: depth(P, lo[0] + v[0] * (hi[0] - lo[0]), hi[1] - v[1] * H, v[2] if len(v) > 2 else None, H)
    g = at(marks["grip"]); t = at(marks["tip"]) if "tip" in marks else g + np.array([marks["dir"][0] * (hi[0] - lo[0]), marks["dir"][1] * H, 0.0]); z = (t - g) / np.linalg.norm(t - g); C = P - P.mean(0); C = C - np.outer(C @ z, z); y = np.linalg.eigh(C.T @ C)[1][:, 2]      # its breadth (edges, a hammer's faces, a bow's belly) lies along the fingers
    y *= np.sign(y @ np.array(marks.get("front", [0.3, 1, 0.2]))) or 1
    m = np.stack([np.cross(y, z), y, z]); Q = (P - g) @ m.T; k = marks["long"] / np.ptp(Q[:, 2]); Q[:, :2] *= marks.get("wide", 1.0)
    lib = {"nodes": [{"name": "root", "translation": [0, 0, 0]}]}
    write(name, j, b, Q * k, N @ m.T, U, F, mats, lib, [], {}, {}, {}, None, None)


def worn(name, marks):
    """a helm, a crown, a pauldron: centred, one high, looking along +z (turn: degrees its painting looked aside)"""
    j, b, P, N, U, F, mats = load_mesh(os.path.join(SRC, name + ".glb"))
    if "below" in marks:         # a crown painted from above came out as two: the ring is the upper one
        keepf = ((P[:, 1].max() - P[:, 1]) / np.ptp(P[:, 1]) < marks["below"])[F].all(1); F, mats = only(F, mats, keepf); used, inv = np.unique(F, return_inverse=True); P, N, U, F = P[used], N[used], U[used], inv.reshape(F.shape)
    lo, hi = P.min(0), P.max(0); pad = re.match(r"wr_(s_|pad_|g_\w+_shoulders$)", name); a = np.radians(marks.get("turn", (-25 if name in PELTS else -60) if pad else 0))      # a pauldron looks outward
    m = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    P = (P - (lo + hi) / 2) / max(hi[1] - lo[1], (hi[0] - lo[0]) * 0.95)
    if pad:      # a flat plate would sink into the armour under it: every one domes over the shoulder, measured without its horns
        T = P[F]; area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1); C = np.repeat(T.mean(1), np.ceil(area / area.max() * 50).astype(int), 0)
        q = np.percentile(C, (4, 96), 0); k = np.maximum(np.array([0.7, 0.84, 0.6]) / (q[1] - q[0]), 1); P, N = (P - q.mean(0)) * k, N / k; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    P, N = P @ m.T, N @ m.T
    write(name, j, b, P, N, U, F, mats, {"nodes": [{"name": "root", "translation": [0, 0, 0]}]}, [], {}, {}, {}, None, None)


def red_at(j, b, U):
    """which points of the skin are painted red"""
    mt = j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]; v = j["bufferViews"][j["images"][j["textures"][mt]["source"]]["bufferView"]]
    a = np.asarray(Image.open(io.BytesIO(bytes(b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]))).convert("RGB")).astype(int); h, w = a.shape[:2]
    c = a[np.clip((U[:, 1] % 1 * h).astype(int), 0, h - 1), np.clip((U[:, 0] % 1 * w).astype(int), 0, w - 1)]
    return c[:, 0] - np.maximum(c[:, 1], c[:, 2]) > 45


def _cloth(j, b, base, pic, k):
    """the shine and relief of what is painted red: plain matt cloth, whatever the builder made of it"""
    v = j["bufferViews"][j["images"][base]["bufferView"]]; a = np.asarray(Image.open(io.BytesIO(bytes(b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]))).convert("RGB").resize(pic.size)).astype(int)
    red = ndi.uniform_filter((a[..., 0] - np.maximum(a[..., 1], a[..., 2]) > 45).astype(float), 13) > 0.42
    nt = (j["materials"][0].get("normalTexture") or {}).get("index"); is_n = nt is not None and j["textures"][nt]["source"] == k
    q = np.asarray(pic).copy(); q[red] = (128, 128, 255) if is_n else (255, 225, 0)
    return Image.fromarray(q)


def _hero(pic):
    """steel a little blue, gold that is gold, and what is black cloth an old crimson (the painting was lifted for the model maker: deeper again)"""
    a = np.asarray(pic).astype(float) / 255; l = a.mean(-1, keepdims=True); warm = np.clip((a[..., :1] - a[..., 2:]) * 5 - 0.35, 0, 1); warm = ndi.uniform_filter(warm, (3, 3, 0))
    steel = np.clip(l, 0, 1) ** 1.45 * np.array([0.8, 0.86, 0.96]); gold = np.clip(l * 1.12, 0, 1) ** 1.3 * np.array([1.12, 0.84, 0.4]); out = steel * (1 - warm) + gold * warm
    cloth = ndi.uniform_filter(np.clip((0.2 - l) / 0.09, 0, 1), (9, 9, 0)) * (1 - warm); out = out * (1 - cloth) + (0.35 + 4.5 * l) * np.array([0.36, 0.024, 0.036]) * cloth
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))


def _gilt(pic):
    """polished gold and white silk: painted in full light, they would burn out in the game's"""
    a = np.asarray(pic).astype(float) / 255; g = a.mean(-1, keepdims=True); a = np.clip(g + (a - g) * 1.08, 0, 1) ** 1.55
    v = a.max(-1, keepdims=True); a = a * np.where(v > 0.36, (0.36 + (v - 0.36) * 0.3) / np.maximum(v, 0.36), 1.0)
    warm = np.clip((a[..., :1] - a[..., 2:] * 1.3) * 8, 0, 1); a = a * (1 - warm) + a * np.array([0.94, 1.2, 1.1]) * warm      # gold, not copper, under these lamps
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8"))


PELTS = ("wr_g_jade_head", "wr_g_jade_shoulders")      # of hide and hair: nothing of them shines, and a head on a shoulder looks ahead
GLOOM = ("wr_g_berserk_legs", "wr_m_heracles")      # painted all but black


def _wax(pic):
    """tallow from crown to hem: burnt amber in the folds, pale yellow where it is thick, no colour of skin or hair left"""
    y = np.asarray(pic.convert("L")).astype(float) / 255; y = np.clip((y - 0.2) / 0.72, 0, 1)[..., None] ** 1.35
    return Image.fromarray(((np.array([0.24, 0.13, 0.03]) * (1 - y) + np.array([0.86, 0.78, 0.42]) * y) * 255).astype(np.uint8))


def _true(pic):
    """helms and pauldrons: modelled from a brightened picture (`** .68`), so back to the colours of the icon, and those a little richer: they are twenty px high"""
    a = (np.asarray(pic).astype(float) / 255) ** 1.75; l = a.mean(-1, keepdims=True); a = np.clip(l + (a - l) * 1.2, 0, 1) * np.where(l > 0.5, (0.5 + (l - 0.5) * 0.3) / np.maximum(l, 0.5), 1)     # white plate keeps its lines under the lamp
    return Image.fromarray((a * 235).astype(np.uint8))


def _lift(pic, low=0.84):
    """dark steel on dark floors: the middle of what is seen is brought up to a third"""
    a = np.asarray(pic).astype(float) / 255; v = a.max(-1, keepdims=True); a = a * np.where(v > 0.5, (0.5 + (v - 0.5) * 0.3) / np.maximum(v, 0.5), 1.0)     # white fur and bone keep their folds under the lamp
    l = a.mean(-1); lit = l[l > 0.03]; m = np.percentile(lit, 60) if len(lit) else 0.3
    return Image.fromarray((np.clip(a ** np.clip(np.log(0.22) / np.log(max(m, 0.02)), low, 1.12) * np.array([0.97, 0.98, 1.04]), 0, 1) * 255).astype(np.uint8))


def _black(pic):
    """black cloth, modelled from a pale copy of the painting (black on black comes out torn): greys go dark again, bone, gold and red stay"""
    a = np.asarray(pic).astype(float) / 255; v = a.max(-1, keepdims=True); sat = v - a.min(-1, keepdims=True)
    keep = np.clip(np.maximum((v - 0.64) / 0.12, (sat - 0.065) / 0.05), 0, 1); dark = np.array([0.95, 0.94, 1.12]) * (0.035 + 0.2 * np.clip((v - 0.34) / 0.3, 0, 1) ** 1.3)
    return Image.fromarray((np.clip(dark * (1 - keep) + a ** 1.15 * keep * 0.92, 0, 1) * 255).astype(np.uint8))


def _steel(pic, bright=0.6):
    """a weapon in his hand is a few px wide: its greys stretched from soot to bright cold steel, its gold, gems and fire made to burn"""
    a = np.asarray(pic).astype(float) / 255; l = a.mean(-1, keepdims=True); v = a.max(-1, keepdims=True); sat = (v - a.min(-1, keepdims=True)) / np.maximum(v, 0.05)
    lo, hi = np.percentile(l[l > 0.03], (8, 94)) if (l > 0.03).any() else (0, 1); g = np.clip((l - lo) / max(hi - lo, 0.05), 0, 1) ** 1.15; k = np.clip((sat - 0.34) / 0.16, 0, 1)
    return Image.fromarray((np.clip((0.06 + bright * g) * np.array([0.88, 0.95, 1.08]) * (1 - k) + (a / np.maximum(v, 0.05)) * np.clip(v * 1.5 + 0.12, 0, 1) * k, 0, 1) * 255).astype(np.uint8))


def _stone(pic):
    """green hide turned to ashen stone"""
    a = np.asarray(pic).astype(float) / 255; g = np.clip((a[..., 1] - np.maximum(a[..., 0], a[..., 2])) * 25, 0, 1)[..., None]
    return _lift(Image.fromarray(((a * (1 - g) + a.mean(-1, keepdims=True) * np.array([1.12, 1.02, 0.92]) * g).clip(0, 1) * 255).astype(np.uint8)))


_deep = lambda p: Image.fromarray((np.clip(((lambda a, l: l + (a - l) * 0.8)(*(lambda a: (a, a.mean(-1, keepdims=True)))(np.asarray(p).astype(float) / 255))).clip(0, 1) ** 1.75, 0, 1) * 255).astype(np.uint8))      # the painting was lifted for the model maker
def _amethyst(pic):
    """rough violet stone with light only where it breaks, not lilac plastic"""
    l = np.asarray(pic.convert("L")).astype(float) / 255; d = l - ndi.gaussian_filter(l, 9); l = np.clip((l - l.mean()) * 1.5 + 0.34 + d * 2.2, 0, 1)[..., None]
    return Image.fromarray((np.clip(l * np.array([0.42, 0.2, 0.6]) + l ** 5 * np.array([0.5, 0.45, 0.5]), 0, 1) * 255).astype(np.uint8))


RICH = {"hunter": (1.12, 1.9, 0.6), "druid": (1.2, 1.35, 0.42), "monk": (1.3, 1.25, 0.46), "mage": (1.6, 1.65, 0.5)}      # how deep, how strong in colour, how bright at most
def _rich(pic, name):
    """a class's body: silk, gold and leather as deep and strong in colour as they were painted (the painting was lifted for the model maker), nothing of it burning out"""
    deep, strong, most = RICH[name]; a = np.asarray(pic).astype(float) / 255; l = a.mean(-1, keepdims=True); out = np.clip(l + (a - l) * strong, 0, 1); v = np.maximum(out.max(-1, keepdims=True), 0.02); out = out / v * v ** deep
    v = out.max(-1, keepdims=True); out = out * np.minimum(1, (most + 0.3 * np.clip(v - most, 0, 1)) / np.maximum(v, most)); return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))


def _painted(pic, name):
    """a class's body or the druid's beast: light and strength of colour as in the painting it was made from (tools/_gen/classes/cut_<name>.png), which the model maker saw brightened"""
    a = np.asarray(pic).astype(float) / 255; c = np.asarray(Image.open(os.path.join(ROOT, "tools", "_gen", "classes", f"cut_{name}.png")).convert("RGBA")).astype(float) / 255; c = c[c[..., 3] > 0.9][:, :3]
    l = a.mean(-1); seen = l > 0.02; q = np.linspace(0, 100, 65); to = np.interp(l, np.percentile(l[seen], q), np.percentile(c.mean(-1), q)); k = (np.abs(c - c.mean(-1, keepdims=True)).sum(-1).mean() / np.abs(a - l[..., None])[seen].sum(-1).mean())
    if name in ("bear", "wolf"): to = 0.45 * to + 0.55 * np.median(to[seen]) + 0.03      # one hide, not black and white
    if name == "druid": to = 0.7 * to + 0.18 * np.median(to[seen]); k *= 0.62      # the model maker made his grey pelt a golden one
    out = to[..., None] + (a - l[..., None]) * min(k * 1.15, 1.2) * (0.35 + 0.65 * np.clip(to / np.maximum(l, 0.05), 0, 1))[..., None]
    out = np.clip(out, 0, 1); v = out.max(-1, keepdims=True); out = out * np.minimum(1, (0.42 + 0.25 * np.clip(v - 0.42, 0, 1)) / np.maximum(v, 0.42))      # pale fur and skin keep their folds under the lamps
    return Image.fromarray((out * (0.8 if name in FUR else 0.95) * 255).astype(np.uint8))


FUR = {"bear": 1.0, "wolf": 1.0, "stag": 0.6, "druid": 0.8, "monk": 0.5}      # how matt: nothing of fur, moss or linen shines
def _matt(pic, k):
    a = np.asarray(pic).astype(float); a[..., 1] += (232 - a[..., 1]) * k; a[..., 2] *= 1 - k
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def _pelt(pic):
    """brown as a bear is, not as fire: warm lamps do the rest"""
    a = np.asarray(pic).astype(float); g = a.mean(-1, keepdims=True)
    return Image.fromarray(((g + (a - g) * 0.45) * 0.62).clip(0, 255).astype(np.uint8))


CLASSES = ("hero", "hunter", "druid", "monk", "mage")
GRADE = {n: (lambda p, n=n: _painted(p, n)) for n in ("bear", "wolf", "stag")} | {n: (lambda p, n=n: _rich(p, n)) for n in ("hunter", "druid", "monk", "mage")} | {"wr_g_jade_shoulders": _pelt, "w_staff": lambda p: _steel(p, 0.4), "w_axe": lambda p: _steel(p, 0.45)} | {"geode_golem": _amethyst, "hero": _hero, "ferryman": _deep, "keeper": _deep, "guardian": _stone, "grand_organist": _black, "w_sword": _steel, "w_dagger": _steel, "w_claw": lambda p: _steel(p, 0.3), "w_spear": lambda p: _steel(p, 0.45),
         "w_hammer": lambda p: _steel(p, 0.2), "w_trident": lambda p: _steel(p, 0.4), "w_crossbow": lambda p: _steel(p, 0.35), "w_book": lambda p: _steel(p, 0.15), "w_bow": lambda p: _steel(p, 0.5), "w_gun": lambda p: _steel(p, 0.45)}


def write(name, j, b, P, N, U, F, mats, lib, joints, nm, up, bind, who, w, anims=()):
    buf, views, accs = bytearray(), [], []
    def put(a, t, target=None, mm=False):
        a = np.ascontiguousarray(a)
        while len(buf) % 4: buf.append(0)
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": a.nbytes} | ({"target": target} if target else {})); buf.extend(a.tobytes())
        accs.append({"bufferView": len(views) - 1, "componentType": {"f4": 5126, "u2": 5123, "u4": 5125, "u1": 5121}[a.dtype.str[1:]], "count": len(a), "type": t} | ({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if mm else {}))
        return len(accs) - 1
    nodes = [{"name": "Rig", "children": []}, {"name": "Body", "mesh": 0} | ({} if who is None else {"skin": 0})]
    num = {i: k + 2 for k, i in enumerate(joints)}
    for i in joints:
        pm = bind.get(up.get(i)); local = (np.linalg.inv(pm) if pm is not None else np.eye(4)) @ bind[i]
        rest = mat(lib["nodes"][i]); rr = rest[:3, :3] / np.linalg.norm(rest[:3, :3], axis=0)     # the library's own rest: its clips fit
        nodes.append({"name": nm[i], "translation": local[:3, 3].tolist(), "rotation": quat(rr).tolist(), "children": [num[c] for c in lib["nodes"][i].get("children", []) if c in num]})
    nodes[0]["children"] = [1] + ([num[joints[0]]] if joints else [])
    for n in nodes:
        if not n.get("children", True): del n["children"]
    plain = who is None
    attr = {"POSITION": put(P.astype("f4"), "VEC3", 34962, True), "NORMAL": put((N / np.linalg.norm(N, axis=1, keepdims=True).clip(1e-6)).astype("f4"), "VEC3", 34962),
            "TEXCOORD_0": put(U.astype("f4"), "VEC2", 34962)} | ({} if plain else {"JOINTS_0": put(who.astype("u1"), "VEC4", 34962), "WEIGHTS_0": put(w.astype("f4"), "VEC4", 34962)})
    if name in CLASSES:      # how much of each point is his head: a closed helm takes its place
        attr["TEXCOORD_1"] = put(np.c_[(w * (who == joints.index(next(i for i in joints if nm[i] == "DEF-head")))).sum(1), np.zeros(len(P))].astype("f4"), "VEC2", 34962)
    prims, o = [], 0
    for m, n in mats:
        prims.append({"attributes": attr, "indices": put(F[o:o + n].ravel().astype("u4"), "SCALAR", 34963)} | ({"material": m} if m is not None else {})); o += n
    ibm = None if plain else put(np.stack([np.linalg.inv(bind[i]).T.ravel() for i in joints]).astype("f4"), "MAT4")
    images = []; mt = (j.get("materials") or [{}])[0].get("pbrMetallicRoughness", {}).get("baseColorTexture", {}).get("index"); base = j["textures"][mt]["source"] if mt is not None else -1
    rt = (j.get("materials") or [{}])[0].get("pbrMetallicRoughness", {}).get("metallicRoughnessTexture", {}).get("index"); orm = j["textures"][rt]["source"] if rt is not None else -1
    for im in j.get("images", []):
        v = j["bufferViews"][im["bufferView"]]; raw = np.frombuffer(b, np.uint8, v["byteLength"], v.get("byteOffset", 0))
        pic = Image.open(io.BytesIO(raw.tobytes())).convert("RGB"); pic = (_wax(pic) if name == "wax_matriarch" else _gilt(pic) if name in ("stand_star", "stand_dawn") else _lift(pic, 0.45) if name in GLOOM else GRADE.get(name, _true if re.match(r"wr_(h_|s_|pad_|g_\w+_(head|shoulders)$)", name) else _lift)(pic)) if len(images) == base else pic; pic = _cloth(j, b, base, pic, len(images)) if name in GRADE and len(images) != base else pic; pic = _matt(pic, FUR[name]) if name in FUR and len(images) == orm else pic; pic = pic.resize((256, 256), Image.LANCZOS) if name[:3] == "wr_" else pic; o_ = io.BytesIO(); pic.save(o_, "JPEG", quality=90); raw = o_.getvalue()   # a quarter of the size
        while len(buf) % 4: buf.append(0)
        views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(raw)}); buf.extend(raw); images.append({"bufferView": len(views) - 1, "mimeType": "image/jpeg"})
    out = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nodes, "meshes": [{"primitives": prims}], "accessors": accs, "bufferViews": views}
    if not plain: out["skins"] = [{"joints": [num[i] for i in joints], "inverseBindMatrices": ibm, "skeleton": num[joints[0]]}]
    for key in ("materials", "textures", "samplers"):
        if j.get(key): out[key] = j[key]
    if name[:3] == "wr_":        # twenty px high: engraving would only glitter
        for m_ in out.get("materials", []): m_.pop("normalTexture", None); m_["pbrMetallicRoughness"].pop("metallicRoughnessTexture", None); m_["pbrMetallicRoughness"] |= {"metallicFactor": 0.0, "roughnessFactor": 0.95} if name in PELTS else {"metallicFactor": 0.75, "roughnessFactor": 0.45}
    for m_ in out.get("materials", []): m_["doubleSided"] = False      # a cloth of two layers: each shows its own side
    if images: out["images"] = images
    if anims: out["animations"] = []
    for clip, t, turns, where in anims:
        ti = put(t.astype("f4")[:, None], "SCALAR", None, True); s_, c_ = [], []
        for i in joints:
            q = np.array(turns[nm[i]])
            for m in range(1, len(q)):
                if q[m] @ q[m - 1] < 0: q[m] *= -1
            s_.append({"input": ti, "output": put(q.astype("f4"), "VEC4"), "interpolation": "LINEAR"}); c_.append({"sampler": len(s_) - 1, "target": {"node": num[i], "path": "rotation"}})
        s_.append({"input": ti, "output": put(where.astype("f4"), "VEC3"), "interpolation": "LINEAR"}); c_.append({"sampler": len(s_) - 1, "target": {"node": num[joints[0]], "path": "translation"}})
        out["animations"].append({"name": clip, "samplers": s_, "channels": c_})
    while len(buf) % 4: buf.append(0)
    out["buffers"] = [{"byteLength": len(buf)}]
    s = json.dumps(out).encode(); s += b" " * (-len(s) % 4)
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name + ".glb"), "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(buf)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(buf), 0x004E4942) + buf)
    print("ok", name, len(P), "points", len(F), "faces", (28 + len(s) + len(buf)) // 1024, "KB")


# --- those who are not shaped like a man: chains of bones, moved by waves ------------------------------------------
# marks: {"kind": "beast", "root": [x, y, z], "chains": {"name": [[x, y, z], ...]}} ; a chain hangs on the root, or on a bone of another
# chain when its name says so: "ear@neck2". What a chain does goes by how its name begins:
#   spine neck head tail: sway one after another; leg<n>: steps, <n> its place in the round (0-1 as leg25 = 0.25); wing: beats; body: breathes
FPS = 30


def free_clips(kind, bones, flies):
    """{clip: [(seconds)], turns about x (nod), y (swing), z (roll) of each bone, how the root moves} as functions of time"""
    def moves(clip, u):      # u 0-1 through the clip
        t2 = 2 * np.pi * u; out = {}; up = 0.0; fwd = 0.0; pitch = 0.0
        run = clip == "Walk"
        # a blow: drawn back until 0.45, let go at 0.55, then home
        back = np.interp(u, [0, 0.4, 0.55, 0.7, 1], [0, 1, 0, 0, 0]) if clip in ("Blow", "Call") else 0.0
        hit = np.interp(u, [0, 0.42, 0.55, 0.72, 1], [0, 0, 1, 0.8, 0]) if clip in ("Blow", "Call") else 0.0
        call = clip == "Call"
        dead = np.interp(u, [0, 0.45, 1], [0, 0.8, 1]) if clip == "Death" else 0.0
        hurt = np.sin(np.pi * u) if clip == "Hit" else 0.0
        for n, (chain, i, m) in bones.items():
            f = (i + 1) / m; x = y = z = 0.0
            if chain.startswith("leg"):
                ph = t2 + 2 * np.pi * float("0." + (chain[3:].split("_")[0] or "0"))
                if run: x = (26 * np.sin(ph) if i == 0 else 22 * max(np.cos(ph), -0.2) * (1 if i % 2 else -1)); z = (10 if kind == "bug" else 0) * max(np.cos(ph), 0) * (1 if i == 0 else 0)
                x += (-24 * back + 30 * hit) * (1 if i == 0 else 0) * (1 if "f" in chain.split("_")[-1] else -0.4) + 40 * dead * (1 if i == 0 else -1.2)
                if kind == "bug": y = 22 * np.sin(ph) * (1 if i == 0 else 0) if run else 2 * np.sin(t2 + f); x = (x if not run else 0)
            elif chain.startswith("arm"):       # hung at the side; drawn back, then thrown up before her
                x = 4 * np.sin(t2 - f) + (18 * back - 80 * hit) * (0.8 if i == 0 else 0.35) + 20 * dead
            elif chain.startswith("wing"):
                s = 1 if chain.endswith("L") else -1; beat = (34 if flies else 6) * np.sin(t2 * (2 if flies and not run else 1) - i * 0.7)
                z = s * (beat + 40 * back - 45 * hit - 50 * dead)
            elif chain.startswith("tail"):
                y = (16 if run else 9) * np.sin(t2 - f * 3.0) * f; x = 5 * np.sin(t2 * 1 + f) + 14 * back * f - 10 * hit * f - 12 * dead
            elif chain.startswith("neck") or chain.startswith("head"):
                own = 1.3 * (sum(map(ord, chain)) % 5)          # two heads do not nod together
                x = 4 * np.sin(t2 + own - f) + (6 * np.sin(2 * t2 + own) if run else 0) - (26 if not call else 34) * back / m * 1.6 + (34 if not call else -14) * hit / m * 1.6 + 18 * dead - 16 * hurt / m
                y = 5 * np.sin(t2 + own * 2 - f * 2) * (1 - back)
            elif chain.startswith("spine"):
                x = (7 * np.sin(t2 - f * 2) if run else 2 * np.sin(t2 - f)) - 9 * back + 10 * hit; y = 5 * np.sin(t2 - f * 2) if run else 0.0
            elif chain.startswith("body"):
                t2 = 2 * np.pi * u + (0 if chain == "body" else 1.7 * ord(chain[-1]))       # a choir does not sway as one
                x = (9 if run else 4) * np.sin(t2 - f * 1.6) - 16 * back + 24 * hit + 14 * dead - 12 * hurt; z = (8 if run else 2.5) * np.cos(t2 - f * 1.6)
            elif chain.startswith("robe"):
                x = 6 * np.sin(t2 - f * 2.5) + (10 if run else 0) * f; y = 4 * np.sin(t2 * 1 + f * 2)
            out[n] = (x, y, z)
        if run: up = abs(np.sin(t2)) * 0.03 if kind == "beast" else 0.0
        if flies: up += 0.05 * np.sin(t2 * (1 if not run else 1)) + 0.02
        fwd = -0.10 * back + 0.16 * hit; up += -0.05 * back + 0.04 * hit
        roll = 82 * dead if kind in ("beast", "bug") else 0.0
        up -= dead * (0.30 if kind == "beast" else 0.12)
        return out, up, fwd, -8 * back + 10 * hit - 10 * hurt + (0 if roll else 25 * dead), roll
    return {"Idle_Loop": (2.4, lambda u: moves("Idle", u)), "Walk_Loop": (0.8, lambda u: moves("Walk", u)), "Blow": (1.0, lambda u: moves("Blow", u)), "Call": (1.2, lambda u: moves("Call", u)),
            "Hit_Chest": (0.35, lambda u: moves("Hit", u)), "Death01": (1.6, lambda u: moves("Death", u))}


def rig_free(name, marks):
    from scipy.spatial.transform import Rotation as R
    j, b, P, N, U, F, mats = load_mesh(os.path.join(SRC, name + ".glb"))
    lo, hi = P.min(0), P.max(0); H = hi[1] - lo[1]
    at = lambda v: np.array([lo[0] + v[0] * (hi[0] - lo[0]), hi[1] - v[1] * H, lo[2] + v[2] * (hi[2] - lo[2])])      # z here is in the whole box: 0 its back, 1 its front
    k = 1.8 / max(H, (hi[0] - lo[0]) * 0.75); drop = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    if "stand" in marks: drop[[0, 2]] = at([marks["stand"][0], 1, marks["stand"][1]])[[0, 2]]      # a long tail does not count: his feet are where he is
    # a side view is turned to look at us, so that "ahead" is ahead for all of them
    face = R.from_euler("Y", marks.get("turn", 0), degrees=True).as_matrix()
    go = lambda p: ((np.asarray(p) - drop) * k) @ face.T
    pts = {"root": go(at(marks["root"]))}
    names, par, pos, seg, bones = ["root"], [-1], [pts["root"]], [None], {}
    for ch, line in marks["chains"].items():
        ch, _, on = ch.partition("@"); q = [go(at(v)) for v in line]
        p = names.index(on) if on else 0
        for i in range(len(q) - 1):
            names.append(f"{ch}{i}"); par.append(p if i == 0 else len(names) - 2); pos.append(q[i]); seg.append((q[i], q[i + 1])); bones[f"{ch}{i}"] = (ch, i, len(q) - 1)
    P2 = go(P); N2 = N @ face.T
    who, w, _ = weights(P2, F, seg[1:], {})
    who = who + 1
    if "stiff" in marks:         # wood does not bend: all between these two sides moves with one bone
        x_ = (P[:, 0] - lo[0]) / (hi[0] - lo[0]); on = (x_ > marks["stiff"][0]) & (x_ < marks["stiff"][1]); who[on] = names.index(marks["stiff"][2]); w[on] = [1, 0, 0, 0]
    bind = {i: np.block([[np.eye(3), np.array(p)[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]) for i, p in enumerate(pos)}
    lib = {"nodes": [{"name": n, "children": [c for c in range(len(names)) if par[c] == i], "translation": (pos[i] - (pos[par[i]] if par[i] >= 0 else 0)).tolist()} for i, n in enumerate(names)]}
    anims = []
    if marks.get("moves"):      # an animal with feet to set down, or wings that carry it
        import beast_moves
        ends = {ch.partition("@")[0]: go(at(line[-1])) for ch, line in marks["chains"].items()}
        anims = beast_moves.clips(marks, names, par, pos, bones, ends, P2, who, w)
        if not marks.get("flies"): print(name, "gait", beast_moves.gaits(marks, names, par, pos, bones, ends, P2[:, 1].max() - P2[:, 1].min()))      # HelpersData.MOVES
    for clip, (sec, f) in ({} if anims else free_clips(marks["kind"], bones, marks.get("flies", False))).items():
        t = np.linspace(0, sec, round(sec * FPS) + 1); turns = {n: [] for n in names}; where = []
        for x in t:
            o, up, fwd, pitch, roll = f(x / sec)
            nod = marks.get("nod", 1.0)      # a long neck or a heavy head strikes ahead, not at its own belly
            for n in bones:
                if n[:4] == "body": o[n] = tuple(q * nod for q in o[n])
                if n[:4] in ("neck", "head") and o[n][0] > 0: o[n] = (o[n][0] * nod, *o[n][1:])
                if n[:4] == "tail": o[n] = tuple(q * marks.get("wag", 1.0) for q in o[n])
                if n[:4] == "wing" and clip != "Death01": o[n] = (*o[n][:2], o[n][2] * marks.get("beat", 1.0))
            for n in bones: turns[n].append(R.from_euler("YXZ", [o[n][1], o[n][0], o[n][2]], degrees=True).as_quat())
            turns["root"].append(R.from_euler("XZ", [pitch, roll], degrees=True).as_quat()); where.append(pos[0] + np.array([0, up, fwd]) * 1.8)
        anims.append((clip, t, turns, np.array(where)))
    write(name, j, b, P2, N2, U, F, mats, lib, list(range(len(names))), dict(enumerate(names)), {i: p for i, p in enumerate(par) if p >= 0}, bind, who, w, anims)


if __name__ == "__main__":
    M = json.load(open(os.path.join(ROOT, "tools", "rig_marks.json")))
    for n in sys.argv[1:] or M:
        (worn if n[:3] == "wr_" else rig_free if "chains" in M[n] else weapon if "grip" in M[n] else rig)(n, M.get(n, {}))
