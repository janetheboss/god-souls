"""Grows the Burning Tree -> art/models/burning_tree.glb, two meshes: "wood" (colour: r how deep in a groove, g how far out from the root 0-1, b any number)
and "fire", its leaves (uv: across, along; colour: r any number, g how far out). One unit is 100 px of floor. python tools/burning_tree.py [picture.png]"""
import json, struct, sys
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

rng = np.random.default_rng(11)
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

# --- how it grows: a trunk that turns on itself, then boughs that reach for points in a few separate clouds, so that there is sky between them
trunk = np.array([[0, -.25, 0], [.02, .1, .0], [-.05, .4, .03], [-.12, .7, .02], [-.08, 1.0, -.05], [.04, 1.27, -.08], [.12, 1.52, -.03]])
CLOUDS = [((-1.02, 2.0, .12), (.52, .36, .5)), ((.98, 2.3, .22), (.5, .4, .5)), ((-.42, 2.95, -.3), (.55, .42, .5)), ((.42, 3.25, -.12), (.48, .42, .45)),
          ((.62, 2.55, .75), (.4, .26, .32)), ((.85, 1.75, -.6), (.4, .28, .35)), ((-.55, 2.35, -.9), (.45, .35, .35))]
STEP = .085
pos = [trunk[0]]; par = [-1]
for a, b in zip(trunk[:-1], trunk[1:]):
    n = max(int(np.linalg.norm(b - a) / STEP), 1)
    for i in range(n):
        pos.append(a + (b - a) * (i + 1) / n); par.append(len(pos) - 2)
pts = []
for c, r in CLOUDS:
    q = unit(rng.normal(size=(85, 3))) * rng.uniform(.1, 1, (85, 1)) ** .5
    pts.append(np.array(c) + q * np.array(r))
pts = np.vstack(pts)
drift = np.zeros(3)
for turn in range(120):
    P = np.array(pos)
    may = P[:, 1] > .85                              # no boughs down where he stands
    idx = np.flatnonzero(may)
    d, near = cKDTree(P[idx]).query(pts)
    near = idx[near]
    keep = d > .13
    pts, near, d = pts[keep], near[keep], d[keep]
    if len(pts) == 0: break
    new = False
    for n in np.unique(near):
        way = unit(unit(pts[near == n] - P[n]).sum(0) + rng.normal(size=3) * .42)
        if par[n] >= 0: way = unit(way + .45 * unit(P[n] - P[par[n]]) + np.array([0, .16, 0]))
        p = P[n] + way * STEP
        if np.linalg.norm(P - p, axis=1).min() > STEP * .45:
            pos.append(p); par.append(n); new = True
    if not new: break
boughs = len(pos)
# roots: out of the foot over the floor, up and down again, forking, in the end under it
for i in range(9):
    a = 2 * np.pi * i / 9 + rng.uniform(-.2, .2); reach = rng.uniform(.75, 1.25)
    at = 2 + (i % 3); p = np.array(pos[at], float); last = at
    for s in range(int(reach / STEP) + 2):
        u = s * STEP / reach; a += rng.normal() * .17
        p = p + np.array([np.cos(a), 0, np.sin(a)]) * STEP
        p[1] = .30 * max(1 - u * 1.9, 0) ** 2 + .035 * np.sin(s * 1.1 + i) - .13 * max(u - .55, 0)
        pos.append(p.copy()); par.append(last); last = len(pos) - 1
        if s == 5 and i % 2 == 0:
            b = a + rng.choice([-1, 1]) * .8; q = p.copy(); l2 = last
            for w in range(6):
                b += rng.normal() * .2; q = q + np.array([np.cos(b), 0, np.sin(b)]) * STEP; q[1] = max(q[1] - .022, -.05)
                pos.append(q.copy()); par.append(l2); l2 = len(pos) - 1
P = np.array(pos); par = np.array(par); N = len(P)
grain = rng.random((32, 32, 32)).astype(np.float32)
def noise(q): return map_coordinates(grain, np.moveaxis(q, -1, 0) % 32, order=1, mode="grid-wrap")
def smooth(q): return map_coordinates(grain, np.moveaxis(q, -1, 0) % 32, order=3, mode="grid-wrap") - .5
crook = np.clip((np.linalg.norm(P - trunk[3], axis=1) - .25) / .6, 0, 1)[:, None] * (np.arange(N) < boughs)[:, None]      # no bough of an old tree is straight
P = P + crook * np.stack([smooth(P * 2.3 + o) * .52 + smooth(P * 6.5 + o + 9) * .13 for o in (3.1, 11.7, 21.3)], 1)
kids = [[] for _ in range(N)]
for i in range(1, N): kids[par[i]].append(i)
rad = np.zeros(N); POW = 2.25
for i in range(N - 1, -1, -1):
    k = [c for c in kids[i] if (c < boughs) == (i < boughs)]
    tip = .0105 if i < boughs else .022
    rad[i] = (sum(rad[c] ** POW for c in k) if k else 0) and (sum(rad[c] ** POW for c in k)) ** (1 / POW) or tip
    if i >= boughs: rad[i] = min(rad[i] + .0055, .105)
base = np.arange(N) < len(trunk) * 8
far = np.zeros(N)
for i in range(1, N): far[i] = far[par[i]] + np.linalg.norm(P[i] - P[par[i]])
span = far[:boughs].max()
on_trunk = np.arange(N) < boughs
foot = np.clip(1 - P[:, 1] / .75, 0, 1) * on_trunk
rad = rad * np.where(on_trunk, 1.0, 1.0) + .10 * foot ** 1.6
print("nodes", N, "tips", sum(1 for i in range(boughs) if not kids[i]), "trunk", rad[3].round(3), "crown to", np.hypot(P[:, 0], P[:, 2])[:boughs].max().round(2), "high", P[:, 1].max().round(2))

# --- its body: whatever is thick is one skin over all of it (a field, smoothly joined, furrowed along the grain), the twigs are tubes
H = .023; THICK = .027; K = .022
lo = np.array([-1.7, -.12, -1.7]); hi = np.array([1.7, 3.9, 1.7]); dim = np.ceil((hi - lo) / H).astype(int)
S = np.zeros(dim, np.float32); V = np.zeros((*dim, 3), np.float32); L = np.zeros(dim, np.float32)
for i in range(1, N):
    j = par[i]
    if max(rad[i], rad[j]) < THICK: continue
    a, b, ra, rb = P[j], P[i], rad[j], rad[i]
    if (i >= boughs) != (j >= boughs): ra = rb = min(ra, rb * 1.3)
    m = max(ra, rb) + K * 5
    u = np.clip(((np.minimum(a, b) - m - lo) / H).astype(int), 0, dim); w = np.clip(((np.maximum(a, b) + m - lo) / H).astype(int) + 1, 0, dim)
    if (w <= u).any(): continue
    g = np.stack(np.meshgrid(*[lo[q] + H * np.arange(u[q], w[q]) for q in range(3)], indexing="ij"), -1)
    t = np.clip(((g - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    v = g - a - t[..., None] * (b - a)
    e = np.exp(-np.clip((np.linalg.norm(v, axis=-1) - (ra + (rb - ra) * t)) / K, -30, 30)).astype(np.float32)
    s = tuple(slice(u[q], w[q]) for q in range(3))
    S[s] += e; V[s] += e[..., None] * v; L[s] += e * (far[j] + t * (far[i] - far[j]))
W = np.maximum(S, 1e-20); D = -K * np.log(W); V /= W[..., None]; L /= W
near = np.abs(D) < .12
q = V[near] * 21 + (L[near] * 2.6)[:, None] * np.array([1, .8, -.9])
fur = np.clip(np.abs(noise(q) * 2 - 1) * 2.7, 0, 1) * .75 + np.clip(np.abs(noise(q * 1.9 + 7) * 2 - 1) * 2.7, 0, 1) * .25         # 0 in the furrows, 1 on the ribs
G = np.ones(dim, np.float32); G[near] = np.clip(fur * 1.15, 0, 1)
size = np.zeros(dim, np.float32); size[near] = np.clip((np.linalg.norm(V[near], axis=-1) - .02) / .16, 0, 1)
D[near] += (1 - G[near]) * (.007 + .052 * size[near]) - .014 * size[near]

def nets(D):      # surface nets: one point in every cell the skin passes through
    c = [D[tuple(slice(o >> q & 1, D.shape[q] - 1 + (o >> q & 1)) for q in range(3))] for o in range(8)]
    ins = np.stack([x < 0 for x in c]); cell = ins.any(0) & ~ins.all(0)
    ix = np.argwhere(cell); vals = np.stack([x[cell] for x in c], 1)
    acc = np.zeros((len(ix), 3)); cnt = np.zeros(len(ix))
    for a in range(8):
        for q in range(3):
            b = a | 1 << q
            if a == b: continue
            cut = (vals[:, a] < 0) != (vals[:, b] < 0)
            t = vals[:, a] / np.where(cut, vals[:, a] - vals[:, b], 1)
            p = np.array([a >> k & 1 for k in range(3)], float)[None].repeat(len(ix), 0); p[:, q] += t
            acc += p * cut[:, None]; cnt += cut
    vid = -np.ones(cell.shape, int); vid[cell] = np.arange(len(ix)); quads = []
    for q in range(3):
        r, s = [(1, 2), (2, 0), (0, 1)][q]
        A = D[tuple(slice(0, -1) if k == q else slice(1, -1) for k in range(3))]; B = D[tuple(slice(1, None) if k == q else slice(1, -1) for k in range(3))]
        e = np.argwhere((A < 0) != (B < 0)); inside = A[tuple(e.T)] < 0
        e[:, r] += 1; e[:, s] += 1
        def at(dr, ds): o = e.copy(); o[:, r] -= dr; o[:, s] -= ds; return vid[tuple(o.T)]
        z = np.stack([at(1, 1), at(0, 1), at(0, 0), at(1, 0)], 1); z[~inside] = z[~inside][:, ::-1]; quads.append(z)
    z = np.vstack(quads); z = z[(z >= 0).all(1)]
    return ix + acc / cnt[:, None], np.vstack([z[:, [0, 1, 2]], z[:, [0, 2, 3]]])
D[:, 0, :] = np.maximum(D[:, 0, :], .001); D[0] = D[-1] = 1; D[:, :, 0] = D[:, :, -1] = 1
vx, tri = nets(D)
smp = lambda F: map_coordinates(F, vx.T, order=1, mode="nearest")
gr = np.gradient(D, H); nrm = unit(np.stack([smp(x) for x in gr], 1))
wood = [(vx * H + lo, nrm, np.stack([1 - smp(G), np.clip(smp(L) / span, 0, 1), rng.random(len(vx))], 1), tri)]
print("skin", len(vx), "points", len(tri), "faces")

chains = []      # the twigs, each from where it leaves the thick wood to its end
for i in range(1, boughs):
    j = par[i]
    if rad[i] >= THICK * .95: continue
    if rad[j] >= THICK * .95 or i != max(kids[j], key=lambda c: rad[c]):
        c = [j, i]
        while kids[c[-1]]: c.append(max(kids[c[-1]], key=lambda x: rad[x]))
        chains.append(c)
SIDES = 6; count = 0
for c in chains:
    Q = P[c].copy(); R = np.minimum(rad[c], THICK).copy(); R[0] = min(R[0], R[1] * 1.25); R[-1] = .003
    T = unit(np.gradient(Q, axis=0)); up = unit(np.cross(T[0], [.3, .2, .93])); ring = []
    for k in range(len(c)):
        up = unit(up - (up @ T[k]) * T[k]); si = np.cross(T[k], up)
        a = 2 * np.pi * np.arange(SIDES) / SIDES
        ring.append(np.cos(a)[:, None] * up + np.sin(a)[:, None] * si)
    n = np.vstack(ring); v = np.repeat(Q, SIDES, 0) + n * np.repeat(R, SIDES)[:, None]
    f = []
    for k in range(len(c) - 1):
        for s in range(SIDES):
            a, b = k * SIDES + s, k * SIDES + (s + 1) % SIDES; f += [[a, b, a + SIDES], [b, b + SIDES, a + SIDES]]
    wood.append((v, n, np.stack([np.full(len(v), .25), np.repeat(np.clip(far[c] / span, 0, 1), SIDES), rng.random(len(v))], 1), np.array(f)))

# --- its leaves are flames: tongues that stand on the outer twigs and point up and away
leaf = []
for i in range(1, boughs):
    if rad[i] > .02 or far[i] < span * .42: continue
    end = not kids[i]
    for _ in range(5 if end else rng.integers(1, 3)):
        out = unit(P[i] - P[par[i]]); way = unit(out * .5 + np.array([0, .75, 0]) + rng.normal(size=3) * .5)
        long = rng.uniform(.11, .21) * (1.15 if end else .85); wide = long * rng.uniform(.17, .25)
        si = unit(np.cross(way, rng.normal(size=3))); bend = unit(np.cross(si, way)) * long * .16
        a = P[i] + rng.normal(size=3) * .02; nn = np.cross(si, way); ph = rng.random()
        v = np.array([a, a + way * long * .32 - si * wide + bend, a + way * long * .32 + si * wide + bend, a + way * long * .68 - si * wide * .55 + bend * 1.2, a + way * long * .68 + si * wide * .55 + bend * 1.2, a + way * long])
        leaf.append((v, np.repeat(nn[None], 6, 0), np.repeat([[ph, far[i] / span, 0]], 6, 0), np.array([[0, 2, 1], [1, 2, 4], [1, 4, 3], [3, 4, 5]]), np.array([[.5, 0], [0, .32], [1, .32], [.2, .68], [.8, .68], [.5, 1]])))
def join(parts):
    o = 0; out = [[], [], [], [], []]
    for p in parts:
        out[0].append(p[0]); out[1].append(p[1]); out[2].append(p[2]); out[3].append(p[3] + o); out[4].append(p[4] if len(p) > 4 else np.zeros((len(p[0]), 2))); o += len(p[0])
    return [np.vstack(x) for x in out]
M = {"wood": join(wood), "fire": join(leaf)}
for k, m in M.items(): print(k, len(m[0]), "points", len(m[3]), "faces")

blob = b""; views = []; acc = []; meshes = []
def put(a, kind, target):
    global blob
    a = np.ascontiguousarray(a); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob += a.tobytes(); blob += b"\0" * (-len(blob) % 4)
    d = {"bufferView": len(views) - 1, "componentType": {"f4": 5126, "u4": 5125}[a.dtype.str[1:]], "count": len(a) if a.ndim > 1 else a.size, "type": kind}
    if kind == "VEC3" and target == 34962: d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
    acc.append(d); return len(acc) - 1
for k, (v, n, c, t, uv) in M.items():
    meshes.append({"name": k, "primitives": [{"attributes": {"POSITION": put(v.astype("f4"), "VEC3", 34962), "NORMAL": put(unit(n).astype("f4"), "VEC3", 34962), "TEXCOORD_0": put(uv.astype("f4"), "VEC2", 34962),
        "COLOR_0": put(np.hstack([c, np.ones((len(c), 1))]).astype("f4"), "VEC4", 34962)}, "indices": put(t.astype("u4").ravel(), "SCALAR", 34963)}]})
js = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0, 1]}], "nodes": [{"name": m["name"], "mesh": i} for i, m in enumerate(meshes)], "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
js += b" " * (-len(js) % 4)
OUT = next((a for a in sys.argv[1:] if a.endswith(".glb")), "art/models/burning_tree.glb")
open(OUT, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + blob)

# --- a picture of it without a graphics card, as the game's camera sees it: alive, spent, and from the side
pic = next((a for a in sys.argv[1:] if a.endswith(".png")), "")
if pic:
    from PIL import Image
    def shot(pitch, yaw, lit, px=230, size=(760, 900), foot=690):
        im = np.full((size[1], size[0], 3), .10); zb = np.full((size[1], size[0]), 1e9)
        cy, sy = np.cos(yaw), np.sin(yaw); sp, cp = np.sin(pitch), np.cos(pitch); sun = unit(np.array([-.45, .78, .43]))
        for k, (v, n, c, t, uv) in M.items():
            if k == "fire" and not lit: continue
            rot = lambda q: np.stack([q[:, 0] * cy + q[:, 2] * sy, q[:, 1], -q[:, 0] * sy + q[:, 2] * cy], 1)
            v, n = rot(v), rot(unit(n)); a, b, d = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
            many = np.clip((np.linalg.norm(np.cross(b - a, d - a), axis=1) * .5 * px * px * 2.5).astype(int) + 2, 2, 400)
            f = np.repeat(np.arange(len(t)), many); r = rng.random((len(f), 2)); r = np.where(r.sum(1, keepdims=True) > 1, 1 - r, r); w = np.stack([1 - r.sum(1), r[:, 0], r[:, 1]], 1)
            mix = lambda F: (F[t[f]] * w[..., None]).sum(1)
            p, nn, cc, uu = mix(v), unit(mix(n)), mix(c), mix(uv)
            x = (p[:, 0] * px + size[0] / 2).astype(int); y = (foot + p[:, 2] * sp * px - p[:, 1] * cp * px).astype(int); z = -(p[:, 2] * cp + p[:, 1] * sp)
            if k == "wood":
                l = np.clip(nn @ sun, 0, 1)[:, None]; col = np.array([.23, .19, .17]) * (.28 + 1.1 * l) * (1 - .6 * cc[:, :1])
                if lit: col = col + np.array([1.5, .42, .06]) * np.clip((cc[:, :1] - .55) * 2.2, 0, 1) * (1 - .55 * cc[:, 1:2]) + np.array([.30, .13, .03]) * np.clip(nn[:, 1:2], 0, 1) * .5
            else: col = np.array([1.25, .95, .45]) * (1 - uu[:, 1:2]) + np.array([1.0, .27, .04]) * uu[:, 1:2]
            ok = (x >= 0) & (x < size[0]) & (y >= 0) & (y < size[1]); x, y, z, col = x[ok], y[ok], z[ok], col[ok]
            o = np.argsort(-z); x, y, z, col = x[o], y[o], z[o], col[o]; win = z < zb[y, x]; im[y[win], x[win]] = col[win]; zb[y[win], x[win]] = z[win]
        return im
    P52 = np.deg2rad(52)
    row = np.hstack([shot(P52, 0, True), shot(P52, 0, False), shot(np.deg2rad(8), 0, True, 205, foot=850), shot(P52, .9, False, 520, foot=700)])
    Image.fromarray((np.clip(row, 0, 1) ** (1 / 1.5) * 255).astype("uint8")).resize((1520, 450), 1).save(pic)
