"""Solid things out of fields of distance: shapes joined and cut, a skin drawn over them (surface nets), written as .glb with a material for each part, and a
picture without a graphics card. One unit is 100 px of floor. Used by tools/orbs.py, tools/paragon_stone.py and tools/pointer.py."""
import json, struct
import numpy as np
from scipy.ndimage import map_coordinates

unit = lambda v: np.asarray(v, float) / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
_grain = np.random.default_rng(5).random((32, 32, 32)).astype(np.float32)
def noise(q): return map_coordinates(_grain, np.moveaxis(q, -1, 0) % 32, order=1, mode="grid-wrap")
def join(a, b, k=0.0): return np.minimum(a, b) if k <= 0 else np.minimum(a, b) - np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)
def cut(a, b, k=0.0): return -join(-a, b, k)


class Room:
    """The box a thing is made in: lo to hi, one step h."""
    def __init__(s, lo, hi, h):
        s.lo, s.h = np.array(lo, float), h; s.dim = np.ceil((np.array(hi, float) - s.lo) / h).astype(int) + 1
        s.P = np.stack(np.meshgrid(*[s.lo[q] + h * np.arange(s.dim[q]) for q in range(3)], indexing="ij"), -1).astype(np.float32)
        s.X, s.Y, s.Z = s.P[..., 0], s.P[..., 1], s.P[..., 2]
    def none(s): return np.full(s.dim, 9.0, np.float32)
    def ball(s, c, r):          # r: a number, or three (an egg: near enough to a distance)
        q = s.P - np.array(c, np.float32); r = np.array(r, np.float32) * np.ones(3, np.float32)
        return (np.linalg.norm(q / r, axis=-1) - 1) * r.min()
    def box(s, c, half, round_=0.0):
        q = np.abs(s.P - np.array(c, np.float32)) - np.array(half, np.float32) + round_
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - round_
    def ring(s, c, axis, r, w, flat=1.0):      # flat < 1: a band, thinner along its axis' own plane
        q = s.P - np.array(c, np.float32); a = unit(np.array(axis, float)); up = q @ a.astype(np.float32); out = np.linalg.norm(q - up[..., None] * a, axis=-1) - r
        return (np.hypot(up, out / flat) - w) * min(flat, 1.0)
    def tube(s, pts, rad, k=0.0):
        pts = np.array(pts, float); rad = np.ones(len(pts)) * rad; D = s.none()
        for a, b, ra, rb in zip(pts[:-1], pts[1:], rad[:-1], rad[1:]):
            m = max(ra, rb) + max(k, s.h) * 4; u = np.clip(((np.minimum(a, b) - m - s.lo) / s.h).astype(int), 0, s.dim); w = np.clip(((np.maximum(a, b) + m - s.lo) / s.h).astype(int) + 2, 0, s.dim)
            if (w <= u).any(): continue
            box = tuple(slice(u[q], w[q]) for q in range(3)); g = s.P[box]; ab = b - a
            t = np.clip(((g - a) @ ab) / max(ab @ ab, 1e-9), 0, 1); d = np.linalg.norm(g - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
            D[box] = join(D[box], d.astype(np.float32), k)
        return D


def nets(D):
    """Surface nets: one point in every cell the skin passes through."""
    c = [D[tuple(slice(o >> q & 1, D.shape[q] - 1 + (o >> q & 1)) for q in range(3))] for o in range(8)]
    ins = np.stack([x < 0 for x in c]); cell = ins.any(0) & ~ins.all(0); ix = np.argwhere(cell); vals = np.stack([x[cell] for x in c], 1)
    acc = np.zeros((len(ix), 3)); cnt = np.zeros(len(ix))
    for a in range(8):
        for q in range(3):
            b = a | 1 << q
            if a == b: continue
            cross = (vals[:, a] < 0) != (vals[:, b] < 0); t = vals[:, a] / np.where(cross, vals[:, a] - vals[:, b], 1)
            p = np.array([a >> k & 1 for k in range(3)], float)[None].repeat(len(ix), 0); p[:, q] += t; acc += p * cross[:, None]; cnt += cross
    vid = -np.ones(cell.shape, int); vid[cell] = np.arange(len(ix)); quads = []
    for q in range(3):
        r, s = [(1, 2), (2, 0), (0, 1)][q]
        A = D[tuple(slice(0, -1) if k == q else slice(1, -1) for k in range(3))]; B = D[tuple(slice(1, None) if k == q else slice(1, -1) for k in range(3))]
        e = np.argwhere((A < 0) != (B < 0)); inside = A[tuple(e.T)] < 0; e[:, r] += 1; e[:, s] += 1
        def at(dr, ds): o = e.copy(); o[:, r] -= dr; o[:, s] -= ds; return vid[tuple(o.T)]
        z = np.stack([at(1, 1), at(0, 1), at(0, 0), at(1, 0)], 1); z[~inside] = z[~inside][:, ::-1]; quads.append(z)
    z = np.vstack(quads); z = z[(z >= 0).all(1)]
    return ix + acc / np.maximum(cnt, 1)[:, None], np.vstack([z[:, [0, 1, 2]], z[:, [0, 2, 3]]])


def skin(room, D, all_=None, worn=0.18):
    """[points, normals, how light each is (dark in the corners, uneven by wear), faces]. all_: the field of the whole thing, for the corners."""
    D = D.copy()
    for q in range(3): D[tuple(slice(None) if k != q else [0, -1] for k in range(3))] = 1.0
    v, t = nets(D); at = lambda F, p: map_coordinates(F, p.T, order=1, mode="nearest")
    n = unit(np.stack([at(g, v) for g in np.gradient(D, room.h)], 1)); A = D if all_ is None else all_
    dark = np.ones(len(v))
    for far in (.03, .07, .14): dark *= np.clip(.45 + .55 * at(A, v + n * far / room.h) / far, .3, 1)
    p = v * room.h + room.lo
    return [p, n, np.clip(dark ** .8 * (1 - worn + 2 * worn * noise(p * 9)), 0, 1), t]


def write(path, parts):
    """parts: [name, skin, {"col", "metal", "rough", "glow", "much"}]"""
    blob = bytearray(); views = []; acc = []; prims = []; mats = []
    def put(a, kind, target):
        a = np.ascontiguousarray(a); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes()); blob.extend(b"\0" * (-len(blob) % 4))
        d = {"bufferView": len(views) - 1, "componentType": {"f4": 5126, "u4": 5125}[a.dtype.str[1:]], "count": len(a) if a.ndim > 1 else a.size, "type": kind}
        if kind == "VEC3": d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
        acc.append(d); return len(acc) - 1
    for name, (v, n, l, t), m in parts:
        mat = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": [*m["col"], 1], "metallicFactor": m.get("metal", 0), "roughnessFactor": m.get("rough", .5)}}
        if "glow" in m: mat["emissiveFactor"] = list(m["glow"]); mat["extensions"] = {"KHR_materials_emissive_strength": {"emissiveStrength": m.get("much", 1.0)}}
        mats.append(mat); col = np.hstack([np.repeat(np.array(l)[:, None], 3, 1), np.ones((len(v), 1))])
        prims.append({"attributes": {"POSITION": put(v.astype("f4"), "VEC3", 34962), "NORMAL": put(n.astype("f4"), "VEC3", 34962), "COLOR_0": put(col.astype("f4"), "VEC4", 34962)}, "indices": put(t.astype("u4").ravel(), "SCALAR", 34963), "material": len(mats) - 1})
    js = json.dumps({"asset": {"version": "2.0"}, "extensionsUsed": ["KHR_materials_emissive_strength"], "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "it", "mesh": 0}], "meshes": [{"name": "it", "primitives": prims}],
        "materials": mats, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode(); js += b" " * (-len(js) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


SUN = unit(np.array([-.5, .7, .55])); RIM = unit(np.array([.8, .25, -.35]))
def lit(n, base, m, l):
    """The light on a point with normal n, as a dark room with a window and a fire would give it (camera along z)."""
    metal, rough = m.get("metal", 0), m.get("rough", .5); base = np.array(base)[None] * l[:, None]; d = np.clip(n @ SUN, 0, 1)[:, None]; e = np.clip(n @ RIM, 0, 1)[:, None]
    r = 2 * n[:, 2:3] * n - np.array([[0, 0, 1.0]]); room = .10 + .75 * np.clip((r[:, 1:2] - .15) * 2.2, 0, 1) * np.clip(1.25 - np.abs(r[:, :1] + .35) * 1.3, 0, 1) + .22 * np.clip(-r[:, 1:2], 0, 1) + .35 * np.clip(r[:, :1] - .55, 0, 1)
    spark = np.clip(r @ SUN, 0, 1)[:, None] ** (2 / max(rough, .05) ** 2); fres = (1 - np.clip(n[:, 2:3], 0, 1)) ** 4
    f0 = .05 * (1 - metal) + base * metal; out = base * (1 - metal) * (.16 + .95 * d) + base * metal * (.10 + .30 * d) + (f0 + (1 - f0) * fres * .5) * room * (1.25 - rough) * l[:, None] + f0 * spark * 1.6 * (1.1 - rough) + np.array([[1, .5, .2]]) * e * .16 * (base * .7 + .1)
    return out + np.array(m.get("glow", (0, 0, 0)))[None] * m.get("much", 1.0) * (.55 + .45 * n[:, 2:3]) * l[:, None]


def picture(parts, size=300, px=250, pitch=.45, yaw=.35, mid=(0, 0, 0), back=(.09, .08, .08)):
    im = np.zeros((size, size, 3)) + np.array(back); zb = np.full((size, size), -1e9); cy, sy, cp, sp = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch); rng = np.random.default_rng(1)
    R = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    for name, (v, n, l, t), m in parts:
        v2, n2 = (v - np.array(mid)) @ R.T, n @ R.T; a, b, c = v2[t[:, 0]], v2[t[:, 1]], v2[t[:, 2]]; many = np.clip((np.linalg.norm(np.cross(b - a, c - a), axis=1) * .5 * px * px * 5).astype(int) + 1, 1, 400)
        f = np.repeat(np.arange(len(t)), many); r = rng.random((len(f), 2)); r = np.where(r.sum(1, keepdims=True) > 1, 1 - r, r); w = np.stack([1 - r.sum(1), r[:, 0], r[:, 1]], 1)
        p = (v2[t[f]] * w[..., None]).sum(1); nn = unit((n2[t[f]] * w[..., None]).sum(1)); ll = (l[t[f]] * w).sum(1); x = (p[:, 0] * px + size / 2).astype(int); y = (size / 2 - p[:, 1] * px).astype(int)
        ok = (x >= 0) & (x < size) & (y >= 0) & (y < size); x, y, z = x[ok], y[ok], p[ok, 2]; col = lit(nn[ok], m["col"], m, ll[ok]); o = np.argsort(z, kind="stable"); x, y, z, col = x[o], y[o], z[o], col[o]; win = z > zb[y, x]; im[y[win], x[win]] = col[win]; zb[y[win], x[win]] = z[win]
    return (np.clip(im, 0, 1) ** (1 / 1.7) * 255).astype("uint8")
