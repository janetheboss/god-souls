"""How animals move: every clip of a body that is not shaped like a man, for rig3d.rig_free. Feet are led along a path and the legs follow (two-bone
IK), so nothing slides or sinks; the body moves above them. Three kinds: four-footed (walk, trot, gallop, bite, paw, howl, sit), flying (hover,
flight with a glide, wing blow, dive) and many-legged (two groups of feet in turn, rears up to strike).
Clips keep the moments the game reads: a Blow lands at 0.55 s of 1.0, a Call at 0.66 s of 1.2 (CreatureArt.BITE, CALL; HelpersData.MOVES).
"""
import numpy as np
from scipy.spatial.transform import Rotation as R

FPS = 30
UP = np.array([0.0, 1.0, 0.0])


def ease(x):
    x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)


def keys(u, *pts):
    """soft from key to key: (moment, value), ..."""
    for (a, x), (b, y) in zip(pts, pts[1:]):
        if u <= b: return x + (y - x) * ease((u - a) / max(b - a, 1e-6))
    return pts[-1][1]


def snap(u, *pts):
    """the same, but it arrives with a blow: fast to the last"""
    for (a, x), (b, y) in zip(pts, pts[1:]):
        if u <= b: return x + (y - x) * np.clip((u - a) / max(b - a, 1e-6), 0, 1) ** 2
    return pts[-1][1]


def wave(u, k=1.0, p=0.0): return np.sin(2 * np.pi * (k * u + p))


def E(x=0.0, y=0.0, z=0.0): return R.from_euler("YXZ", [y, x, z], degrees=True)


def two_bones(p0, a, b, target, hint):
    """turns that lead a then b (as they stand now) from p0 to the target, the joint bending the way it does"""
    la, lb = np.linalg.norm(a), np.linalg.norm(b); d = target - p0; far = np.clip(np.linalg.norm(d), abs(la - lb) * 1.02 + 1e-4, (la + lb) * 0.997)
    d = d / max(np.linalg.norm(d), 1e-6) * far
    n = np.cross(a, b); n = n if np.linalg.norm(n) > 1e-3 * la * lb else np.cross(a, hint); n = n / max(np.linalg.norm(n), 1e-9)
    now = np.arccos(np.clip(a @ b / (la * lb), -1, 1)); want = np.arccos(np.clip((far * far - la * la - lb * lb) / (2 * la * lb), -1, 1))
    rb = R.from_rotvec(n * (want - now)); e = a + rb.apply(b)
    v = np.cross(e, d); c = e @ d; s = np.linalg.norm(v)
    q = R.from_rotvec(v / s * np.arctan2(s, c)) if s > 1e-9 else R.identity()
    return q, q * rb


class Body:
    """names, par, pos: the bones, where they begin; bones: name -> (chain, its place, how many); ends: chain -> its last point"""
    def __init__(s, marks, names, par, pos, bones, ends):
        s.m, s.names, s.par, s.pos, s.bones = marks, names, par, np.array(pos), bones
        s.i = {n: i for i, n in enumerate(names)}; s.legs = {}; s.ends = ends
        chains = {}
        for n, (c, k, m) in bones.items(): chains.setdefault(c, []).append(n)
        s.chains = chains; low = min(ends[c][1] for c in chains if c.startswith("leg")) if any(c.startswith("leg") for c in chains) else 0.0
        for c, line in chains.items():
            if not c.startswith("leg"): continue
            q = [s.pos[s.i[n]] for n in line] + [ends[c]]; tag = c.split("_")[-1]
            s.legs[c] = {"line": line, "q": q, "front": tag.endswith("f"), "left": tag.startswith("L"), "phase": float("0." + (c[3:].split("_")[0] or "0")), "floor": ends[c][1] < low + 0.32 * (q[0][1] - low + 0.2)}
        floor = [l for l in s.legs.values() if l["floor"]]
        s.leg = float(np.mean([l["q"][0][1] - l["q"][-1][1] for l in floor])) if floor else 0.6
        for l in s.legs.values():
            off = l["q"][0][2] + 0.10 * s.leg * (1 if l["front"] else -0.4) - l["q"][-1][2]; l["home"] = 0.8 * off if marks["kind"] == "beast" and abs(off) > 0.22 * s.leg else 0.0
        s.wide = float(np.mean([abs(l["q"][-1][0]) for l in floor])) if floor else 0.2

    def solve(s, pose):
        """pose: up, fwd, side; pitch, yaw, roll; turn {bone: (x, y, z)}; feet {chain: (dx, dy, dz, paw)}; limp {chain: 0-1}; own {chain: [turns]}"""
        root = s.pos[0] + np.array([pose.get("side", 0.0), pose.get("up", 0.0), pose.get("fwd", 0.0)])
        G = {0: E(pose.get("pitch", 0.0), pose.get("yaw", 0.0), pose.get("roll", 0.0))}; X = {0: root}; out = {"root": G[0]}
        for i in range(1, len(s.names)):
            n = s.names[i]; p = s.par[i]; X[i] = X[p] + G[p].apply(s.pos[i] - s.pos[p])
            if n in out: G[i] = G[p] * out[n]; continue
            c = s.bones[n][0]
            if c in s.legs and s.bones[n][1] == 0 and c in pose.get("feet", {}):
                l = s.legs[c]; q = l["q"]; dx, dy, dz, paw = pose["feet"][c]; toe = q[-1] + np.array([dx, dy, dz + l["home"]]); g = G[p]
                a, b = g.apply(q[1] - q[0]), g.apply(q[2] - q[1]); hint = g.apply(np.array([0, 0, -1.0 if l["front"] else 1.0]))
                foot = E(paw)
                wrist = toe - foot.apply(q[3] - q[2]) if len(q) > 3 else toe
                ra, rb = two_bones(X[i], a, b, wrist, hint); ra, rb = ra * g, rb * g
                limp = pose.get("limp", {}).get(c, 0.0)
                loc = [g.inv() * ra, ra.inv() * rb] + ([rb.inv() * foot] if len(q) > 3 else [])
                own = pose.get("own", {}).get(c)
                if limp > 0: loc = [R.from_rotvec((x.inv() * y).as_rotvec() * limp).__rmul__(x) if False else x * R.from_rotvec((x.inv() * y).as_rotvec() * limp) for x, y in zip(loc, [E(*o) for o in (own or [(0, 0, 0)] * 3)])]
                for name, r in zip(l["line"], loc): out[name] = r
                G[i] = G[p] * out[n]
            else:
                out[n] = E(*pose.get("turn", {}).get(n, (0, 0, 0))); lie = pose.get("lie", 0.0)
                if lie > 0 and c.startswith("tail"):
                    line = s.chains[c]; k = s.bones[n][1]; v = (s.pos[s.i[line[k + 1]]] if k + 1 < len(line) else s.ends[c]) - s.pos[i]; w = np.array([0.0, -0.35, -1.0]); x = np.cross(v, w); a = np.arctan2(np.linalg.norm(x), v @ w)
                    flat = G[p].inv() * G[0] * R.from_rotvec(x / max(np.linalg.norm(x), 1e-9) * a); out[n] = out[n] * R.from_rotvec((out[n].inv() * flat).as_rotvec() * lie)
                G[i] = G[p] * out[n]
        return {n: r.as_quat() for n, r in out.items()}, root, G, X

    def line(s, start):
        """the bones of the chains whose name begins so, each as (name, place, how many, chain)"""
        return [(n, k, m, c) for n, (c, k, m) in s.bones.items() if c.startswith(start)]


def step(p, duty, stride, lift, drop=58.0, reach=-14.0):
    """where a foot is at p (0-1) of its round: (dy, dz, paw): on the floor it goes back under him, in the air it swings ahead"""
    p %= 1.0
    if p < duty:
        s = p / duty; return 0.0, stride * (0.5 - s), 26.0 * ease((s - 0.72) / 0.28)
    s = (p - duty) / (1 - duty)
    return lift * np.sin(np.pi * s) ** 0.85, stride * (-0.5 + ease(s) * 1.0), keys(s, (0, 26.0), (0.3, drop), (0.75, reach), (1, 0.0))


# --- four feet -----------------------------------------------------------------------------------------------------
def four(b, clip, u):
    L = b.leg; T = {}; pose = {"turn": T, "feet": {}}; m = b.m; wag = m.get("wag", 1.0)
    flat = {c: (0.0, 0.0, 0.0, 0.0) for c in b.legs}
    spine, neck, head, tail = b.line("spine"), b.line("neck"), b.line("head"), b.line("tail")
    def back(x=0.0, y=0.0, z=0.0):
        for n, k, q, _ in spine: T[n] = (x / q, y / q, z / q)
    def look(up=0.0, side=0.0, tilt=0.0):      # up: degrees his nose rises in all, the neck taking more of it
        for n, k, q, _ in neck: T[n] = (-up * 0.6 / q, side * 0.5 / q, 0)
        for n, k, q, _ in head: T[n] = (-up * (0.4 if neck else 1.0) / q, side * (0.5 if neck else 1.0) / q, tilt)
    def swish(side=0.0, up=0.0, k_=1.0, p=0.0, beat=1.0):
        for n, k, q, _ in tail: T[n] = ((-up / q) * wag, wag * side * wave(u, beat, p - 0.16 * k) * (0.5 + 0.7 * (k + 1) / q), 0)
    def wings(z=0.0, x=0.0):      # the few that have small ones
        for n, k, q, c in b.line("wing"): T[n] = (x, 0, (1 if c.endswith("L") else -1) * z * m.get("beat", 1.0) * (1.0 if k == 0 else 0.5))
    gait = {"Walk": (0.62, 0.62, 0.13, {"Lb": 0.0, "Lf": 0.25, "Rb": 0.5, "Rf": 0.75}), "Trot": (0.46, 1.0, 0.2, {"Lb": 0.0, "Rf": 0.03, "Rb": 0.5, "Lf": 0.53}), "Run": (0.3, 1.3, 0.3, {"Lb": 0.0, "Rb": 0.11, "Lf": 0.46, "Rf": 0.57})}
    if clip in gait:
        duty, stride, lift, at = gait[clip]
        for c, l in b.legs.items():
            dy, dz, paw = step(u - at[("L" if l["left"] else "R") + ("f" if l["front"] else "b")], duty, stride * L, lift * L)
            pose["feet"][c] = (0.0, dy, dz, paw)
        if clip == "Walk":
            pose |= {"up": 0.012 * L * wave(u, 2, 0.1) - 0.02 * L, "side": 0.022 * L * wave(u, 1, 0.05), "roll": 1.6 * wave(u, 1, 0.05), "yaw": 2.2 * wave(u, 1, 0.3)}
            back(1.2 * wave(u, 2), -5.0 * wave(u, 1, 0.3), -2.0 * wave(u, 1)); look(-4 + 3.5 * wave(u, 2, 0.35), 3.0 * wave(u, 1, 0.3)); swish(9, 4)
        elif clip == "Trot":
            pose |= {"up": 0.045 * L * wave(u, 2, 0.05) + 0.02 * L, "roll": 1.4 * wave(u), "yaw": 1.8 * wave(u, 1, 0.25), "pitch": 1.5 * wave(u, 2, 0.3)}
            back(2.0 * wave(u, 2, 0.2), -4.0 * wave(u, 1, 0.25)); look(2 + 3.0 * wave(u, 2, 0.4), 1.5 * wave(u, 1, 0.2)); swish(10, 12)
        else:      # gathered at 0.92, stretched out at 0.4
            g = 0.5 + 0.5 * np.cos(2 * np.pi * (u - 0.92))
            pose |= {"up": L * (0.05 + 0.10 * wave(u, 1, 0.22) ** 2 * (1 if wave(u, 1, 0.22) > 0 else 0.45)), "pitch": 7.5 * wave(u, 1, 0.08), "fwd": 0.03 * L * wave(u, 1, 0.3)}
            back(-10 + 30 * g, 0, 0); look(9 - 13 * g + 4 * wave(u, 1, 0.3)); swish(5, 24 - 18 * g, beat=1.0); wings(10 * wave(u))
    elif clip == "Idle":
        s = 0.018 * L * wave(u, 1, 0.1); br = wave(u, 2)
        turn_ = keys(u, (0, 0), (0.12, 0), (0.24, 24), (0.42, 24), (0.54, -18), (0.74, -18), (0.86, 0), (1, 0))
        pose |= {"side": s, "up": -0.012 * L + 0.008 * L * br, "roll": 0.8 * wave(u, 1, 0.1), "feet": dict(flat)}
        back(1.6 * br, 0.12 * turn_); look(3 * br + 2 * wave(u, 1, 0.4), turn_, 0.18 * turn_); swish(15, -2 + 3 * br, beat=2.0); wings(4 * br)
    elif clip == "Sit":      # on his haunches, looking about him
        br = wave(u, 2); turn_ = keys(u, (0, 0), (0.1, 0), (0.25, 30), (0.5, 26), (0.65, -24), (0.85, -20), (1, 0))
        pose |= {"up": -0.44 * L, "fwd": 0.10 * L, "pitch": -27.0 + 0.6 * br}
        for c, l in b.legs.items(): pose["feet"][c] = (0.0, 0.0, -0.10 * L, 0.0) if l["front"] else ((0.07 if l["left"] else -0.07) * L, 0.0, 0.34 * L, 0.0)
        back(4 + 1.2 * br); look(-14 + 2 * br, turn_, 0.2 * turn_); swish(20, -12, beat=1.0)
    elif clip == "Blow":      # he gathers, throws himself in, bites and tears
        c0 = keys(u, (0, 0), (0.36, 1), (0.43, 1), (0.55, 0), (1, 0)); hit = snap(u, (0, 0), (0.41, 0), (0.55, 1)) if u < 0.55 else keys(u, (0.55, 1), (0.74, 0.8), (1, 0)); tear = np.exp(-((u - 0.655) / 0.075) ** 2) * wave(u, 9)
        pose |= {"up": L * (-0.24 * c0 + 0.05 * hit), "fwd": L * (-0.22 * c0 + 0.42 * hit), "pitch": 7 * c0 - 3 * hit}
        for c, l in b.legs.items():
            leave = snap(u, (0, 0), (0.41, 0), (0.5, 1)) if u < 0.5 else keys(u, (0.5, 1), (0.6, 0), (1, 0))
            pose["feet"][c] = (0.0, 0.22 * L * leave, (0.40 * hit) * L, 30 * leave) if l["front"] else (0.0, 0.0, (0.10 * hit * (1 - keys(u, (0, 0), (0.6, 0), (0.8, 1)))) * L, 18 * hit * (1 if u < 0.7 else 0.4))
        back(12 * c0 - 7 * hit); look(26 * c0 - 13 * hit, 20 * tear, 12 * tear); swish(6, 20 * c0 + 8 * hit); wings(22 * c0 - 16 * hit)
    elif clip in ("Rake", "RakeL"):      # up on his hind legs, and one paw across
        left = clip == "RakeL"; s = -1 if left else 1; rise = keys(u, (0, 0), (0.38, 1), (0.5, 0.85), (0.64, 0.1), (1, 0)); arm = keys(u, (0, 0), (0.4, 1), (0.46, 1), (1, 1)); cut = snap(u, (0, 0), (0.42, 0), (0.55, 1)) if u < 0.55 else 1.0; home = keys(u, (0, 0), (0.68, 0), (1, 1))
        pose |= {"up": L * (0.05 * rise - 0.05 * cut * (1 - home)), "fwd": L * (0.05 * rise + 0.24 * cut * (1 - home)), "pitch": -16 * rise + 4 * cut * (1 - home), "yaw": s * (-12 * rise * (1 - cut) + 14 * cut * (1 - home)), "roll": s * 4 * rise}
        for c, l in b.legs.items():
            if not l["front"]: pose["feet"][c] = (0.0, 0.0, 0.0, 8 * rise)
            elif l["left"] == left:
                x = s * (-0.42 * arm * (1 - cut) + 0.40 * cut) * (1 - home); y = (0.85 * arm * (1 - cut) + 0.16 * cut * (1 - cut) * 4) * (1 - home); z = (0.42 * arm * (1 - cut) + 0.58 * cut) * (1 - home)
                pose["feet"][c] = (x * L, y * L, z * L, (-50 * arm * (1 - cut) + 14 * cut) * (1 - home))
            else: pose["feet"][c] = (0.0, 0.16 * L * rise, 0.12 * L * rise + 0.1 * L * cut * (1 - home), 34 * rise)
        back(-6 * rise + 6 * cut * (1 - home), s * 6 * cut * (1 - home)); look(14 * rise - 8 * cut * (1 - home), s * (-14 * rise + 10 * cut * (1 - home))); swish(14, 16 * rise)
    elif clip == "Leap":      # in the air, stretched: the last of his charge
        a = ease(u / 0.35)
        pose |= {"up": 0.16 * L * a, "fwd": 0.1 * L * a, "pitch": -9 * a + 12 * ease((u - 0.5) / 0.5)}
        for c, l in b.legs.items(): pose["feet"][c] = (0.0, 0.42 * L * a, 0.55 * L * a, 34 * a) if l["front"] else (0.0, 0.22 * L * a, -0.62 * L * a, 66 * a)
        back(-10 * a); look(12 * a - 10 * ease((u - 0.5) / 0.5)); swish(4, 26 * a); wings(18 * a)
    elif clip == "Call":      # head back, and a long howl
        h = keys(u, (0, 0), (0.42, 1), (0.8, 1), (1, 0)); q = h * wave(u, 11) * (1 if 0.4 < u < 0.82 else 0)
        pose |= {"up": -0.10 * L * h, "fwd": -0.08 * L * h, "pitch": -7 * h, "feet": dict(flat)}
        back(-4 * h); look(58 * h + 1.2 * q); swish(5, -14 * h); wings(24 * h)
    elif clip == "Hit":
        h = np.sin(np.pi * u ** 0.6)
        pose |= {"up": -0.07 * L * h, "fwd": -0.12 * L * h, "roll": 5 * h, "yaw": 7 * h, "feet": dict(flat)}
        back(7 * h, 5 * h); look(-18 * h, 16 * h, 8 * h); swish(4, -20 * h)
    elif clip == "Come":      # out of the dark in one bound: the forefeet first, then the rest of him
        a = 1 - ease(u / 0.4); f = keys(u, (0, 1), (0.34, 0), (1, 0)); h = keys(u, (0, 1), (0.52, 0), (1, 0)); give = keys(u, (0, 0), (0.4, 0), (0.62, 1), (1, 0))
        pose |= {"up": L * (0.22 * a - 0.24 * give), "fwd": L * (-0.06 * a + 0.05 * give), "pitch": 13 * keys(u, (0, -0.7), (0.3, 1), (0.6, 0.3), (1, 0))}
        for c, l in b.legs.items(): pose["feet"][c] = (0.0, 0.30 * L * f, 0.40 * L * f, 16 * f) if l["front"] else (0.0, 0.26 * L * h, (-0.5 * h + 0.16 * np.sin(np.pi * np.clip((u - 0.3) / 0.45, 0, 1))) * L, 50 * h)
        back(-8 * a + 14 * give); look(10 * a - 14 * give + 10 * keys(u, (0, 0), (0.7, 0), (0.9, 1), (1, 0.2))); swish(8, 22 * a); wings(26 * a)
    elif clip == "Death":      # his forelegs go, he falls on his side, his head last
        k = keys(u, (0, 0), (0.28, 1), (1, 1)); fall = snap(u, (0, 0), (0.18, 0), (0.55, 1)) if u < 0.55 else 1.0; jolt = np.exp(-((u - 0.6) / 0.05) ** 2)
        pose |= {"up": -0.34 * L * k * (1 - fall) - fall * 0.72 * L + 0.03 * L * jolt, "fwd": -0.05 * L * k, "pitch": 12 * k * (1 - fall), "roll": 84 * fall - 4 * jolt, "yaw": 10 * fall, "settle": True, "lie": fall}
        for i, (c, l) in enumerate(b.legs.items()):
            pose["feet"][c] = (0.0, 0.0, (-0.22 if l["front"] else 0.1) * L * k, 30 * k if l["front"] else 0.0); far = 1 if l["left"] else -1
            pose.setdefault("limp", {})[c] = ease((fall - 0.3) / 0.6); z = -34 if l["left"] else 6; pose.setdefault("own", {})[c] = [(-26 + 8 * far, 0, z), (30, 0, 0), (24, 0, 0)] if l["front"] else [(24 + 8 * far, 0, z), (-34, 0, 0), (28, 0, 0)]
        back(8 * k, 0, 6 * fall); look(-22 * k + 8 * fall, -14 * fall + 6 * jolt, 10 * keys(u, (0, 0), (0.5, 0), (0.72, 1), (1, 1))); swish(0, -16 * fall)
    return pose


# --- wings ---------------------------------------------------------------------------------------------------------
def winged(b, clip, u):
    T = {}; pose = {"turn": T}; A = b.m.get("beat", 1.0)
    def wing(inner, outer, fwd=0.0, twist=0.0):      # inner, outer: degrees above level; fwd: swept ahead
        for n, k, q, c in b.line("wing"):
            s = 1 if c.endswith("L") else -1; T[n] = (twist, -s * fwd * (1.0 if k == 0 else 0.5), s * (inner if k == 0 else outer) * A)
    def beat(ph, amp, base=0.0, bend=0.75):          # down fast and wide, up slower with the tips folded
        p = ph % 1.0; d = 0.42; x = np.cos(np.pi * p / d) if p < d else -np.cos(np.pi * (p - d) / (1 - d)); up_ = np.sin(np.pi * (p - d) / (1 - d)) if p > d else 0.0
        lag = np.cos(2 * np.pi * (p - 0.16))
        wing(base + amp * x, amp * bend * (0.55 * lag) - 30 * up_ * amp / 40.0, 7 * np.sin(2 * np.pi * p)); return x
    def rest(spine=0.0, head=0.0, side=0.0, tail=0.0, fan=0.0):
        for n, k, q, _ in b.line("spine"): T[n] = (spine / q, side * 0.2 / q, 0)
        for n, k, q, _ in b.line("neck") + b.line("head"): T[n] = (-head / q, side / q, 0)
        for n, k, q, _ in b.line("tail"): T[n] = (tail / q + fan * wave(u, 1, -0.1 * k), 0, 0)
    if clip == "Idle":      # two beats, hanging in the air
        x = beat(2 * u, 40, 4); pose |= {"up": -0.055 * x, "pitch": -14 + 2.5 * wave(u, 2, 0.2), "side": 0.02 * wave(u), "roll": 3 * wave(u)}
        rest(3 * wave(u, 2), -12 + 4 * wave(u, 2, 0.3), 14 * wave(u, 1), 10 + 5 * wave(u, 2, 0.1))
    elif clip in ("Walk", "Trot", "Run"):      # three beats and a glide
        k = u / 0.68
        if k < 1.0: x = beat(3 * k, 44 * (1 - 0.15 * k), 3); pose |= {"up": -0.05 * x, "pitch": 14 + 2 * wave(k, 3)}
        else: g = np.sin(np.pi * (k - 1.0) / (1 / 0.68 - 1)); wing(3 + 41 * 0.85 * (1 - g) + 12 * g, -9 * g + 12 * (1 - g), 6 * g); pose |= {"up": -0.05 + 0.02 * g, "pitch": 14 - 6 * g, "roll": 7 * g}
        rest(-4, -10 + 3 * wave(u, 3), 0, -6, 4)
    elif clip in ("Blow", "Call", "Rake", "RakeL", "Leap"):      # wings thrown up and back, then both clapped forward
        at = 0.55; w = keys(u, (0, 0), (at * 0.74, 1), (at * 0.82, 1), (at, 0), (1, 0)); hit = snap(u, (0, 0), (at * 0.8, 0), (at, 1)) if u < at else keys(u, (at, 1), (at + 0.16, 0.7), (1, 0)); live = 1 - max(w, hit)
        x = beat(2 * u, 40 * live, 4 * live); base = {n: T[n] for n in T}
        wing(62 * w - 38 * hit, 26 * w - 12 * hit, -34 * w + 58 * hit)
        for n in base: T[n] = tuple(np.array(T[n]) + np.array(base[n]) * live)
        pose |= {"up": 0.10 * w - 0.05 * hit, "fwd": -0.10 * w + 0.20 * hit, "pitch": -14 * live - 34 * w + 20 * hit}
        rest(-8 * w + 10 * hit, 16 * w - 6 * hit, 0, 26 * w - 12 * hit)
    elif clip == "Hit":
        h = np.sin(np.pi * u ** 0.6); wing(4 + 40 * h, 20 * h, -20 * h); pose |= {"up": -0.06 * h, "fwd": -0.10 * h, "roll": 22 * h, "pitch": -14 - 16 * h}; rest(6 * h, 10 * h, 20 * h, 14 * h)
    elif clip == "Come":      # down in a dive, then the brakes
        d = 1 - ease(u / 0.5); br = np.exp(-((u - 0.6) / 0.16) ** 2); x = beat(2 * u, 40 * (1 - d) * (1 - br), 4); base = dict(T)
        wing(26 * d + 48 * br, -46 * d + 18 * br, -40 * d - 6 * br)
        for n in base: T[n] = tuple(np.array(T[n]) + np.array(base[n]) * (1 - d) * (1 - br))
        pose |= {"pitch": 46 * d - 40 * br - 14 * (1 - d) * (1 - br), "up": 0.04 * br}; rest(-6 * d - 8 * br, 24 * d + 10 * br, 0, -14 * d + 34 * br)
    elif clip == "Death":      # the wings fold, over he goes, and lies on them
        k = ease(u / 0.3); f = ease((u - 0.1) / 0.5); wing(4 + 34 * k * (1 - f) - 22 * f, 18 * k - 40 * f, -14 * k)
        q = [b.pos[b.i[n]] for n, *_ in b.line("spine")]; stands = np.degrees(np.arctan2(q[-1][1] - q[0][1], q[-1][2] - q[0][2]))
        pose |= {"pitch": -14 * (1 - k) + 50 * k * (1 - f) + (stands + 8) * f, "roll": 150 * f, "settle": True}; rest(8 * k, -26 * f, 24 * f, 16 * k)
    return pose


# --- many legs -----------------------------------------------------------------------------------------------------
def many(b, clip, u):
    L = b.leg; W = b.wide; T = {}; pose = {"turn": T, "feet": {}}
    def trunk(x=0.0, y=0.0, z=0.0, face=0.0):
        for n, k, q, _ in b.line("body"): T[n] = (x / q, y / q, z / q)
        for n, k, q, _ in b.line("head"): T[n] = (-face / q, 0, 0)
    order = {c: i for i, c in enumerate(b.legs)}
    air = [c for c, l in b.legs.items() if not l["floor"]]; floor = [c for c in b.legs if c not in air]; ahead = max((b.legs[c]["q"][-1][2] for c in floor), default=0)
    first = [c for c in floor if b.legs[c]["q"][-1][2] > ahead - 0.35 * W]
    def feel(much=1.0, k_=1.0):      # those it carries off the floor grope about
        for c in air: p = 0.13 * order[c]; pose["feet"][c] = (0.05 * W * much * wave(u, k_, p), 0.09 * W * much * wave(u, k_, p + 0.2), 0.08 * W * much * wave(u, k_, p + 0.45), 0.0)
    still = lambda: pose["feet"].update({c: (0.0, 0.0, 0.0, 0.0) for c in floor})
    if clip in ("Walk", "Trot", "Run"):
        duty, stride, lift = {"Walk": (0.62, 0.42, 0.16), "Trot": (0.56, 0.58, 0.2), "Run": (0.5, 0.8, 0.26)}[clip]
        for c in floor:
            l = b.legs[c]; ph = l["phase"] + 0.09 * (l["q"][-1][2] < 0) + 0.03 * (order[c] % 3); dy, dz, _ = step(u - ph, duty, stride * W, lift * W); pose["feet"][c] = (0.10 * W * np.sign(l["q"][-1][0]) * dy / max(lift * W, 1e-6), dy, dz, 0.0)
        feel(0.8, 2); q = {"Walk": 1.0, "Trot": 1.4, "Run": 2.0}[clip]
        pose |= {"up": 0.012 * q * W * wave(u, 2), "roll": 1.5 * q * wave(u), "yaw": 1.6 * q * wave(u, 1, 0.2), "pitch": 1.2 * q * wave(u, 2, 0.1)}; trunk(3 * q * wave(u, 2, 0.15), 3 * wave(u), 0, 4 * wave(u, 2))
    elif clip in ("Idle", "Sit"):
        still(); feel(); tap = first[int(u * 3) % len(first)] if first else None; s = u * 3 % 1.0
        if tap and s < 0.45: k = np.sin(np.pi * s / 0.45); pose["feet"][tap] = (0.0, 0.17 * W * k, 0.08 * W * k, 0.0)
        pose |= {"up": 0.012 * W * wave(u, 2) - 0.01 * W, "side": 0.02 * W * wave(u), "yaw": 2.0 * wave(u, 1, 0.3)}; trunk(3.5 * wave(u, 2, 0.1), 3 * wave(u), 0, 5 * wave(u, 1, 0.2))
    elif clip in ("Blow", "Rake", "RakeL", "Call", "Leap"):
        still(); feel(1.5, 2); r = keys(u, (0, 0), (0.38, 1), (0.44, 1), (0.55, 0.0), (1, 0)); hit = snap(u, (0, 0), (0.43, 0), (0.55, 1)) if u < 0.55 else keys(u, (0.55, 1), (0.72, 0.8), (1, 0))
        for c in first:
            s = np.sign(b.legs[c]["q"][-1][0]); one = 1.0 if clip in ("Blow", "Call", "Leap") or (s < 0) == (clip == "Rake") else 0.45
            pose["feet"][c] = (0.10 * W * s * r - 0.16 * W * s * hit, (0.95 * r + 0.0 * hit) * W * one, (0.16 * r + 0.34 * hit) * W * one, 0.0)
        pose |= {"pitch": -21 * r + 9 * hit, "up": W * (0.10 * r - 0.07 * hit), "fwd": W * (-0.14 * r + 0.30 * hit)}; trunk(-10 * r + 14 * hit, 0, 0, 16 * r - 12 * hit)
    elif clip == "Hit":
        still(); h = np.sin(np.pi * u ** 0.6); pose |= {"up": -0.12 * W * h, "fwd": -0.12 * W * h, "roll": 7 * h}; feel(1.5); trunk(10 * h, 6 * h, 0, -10 * h)
    elif clip == "Come":      # let down on its thread, and all feet at once
        a = 1 - ease(u / 0.42); give = keys(u, (0, 0), (0.36, 0), (0.55, 1), (1, 0)); feel(1.0, 2)
        for c in floor: x, y, z = b.legs[c]["q"][-1]; pose["feet"][c] = (-0.42 * x * a, 0.34 * W * a, -0.42 * z * a, 0.0)
        pose |= {"up": W * (0.30 * a - 0.20 * give), "pitch": -16 * a}; trunk(12 * give - 8 * a, 0, 0, 8 * a)
    elif clip == "Death":      # over on its back, and the legs close like a hand
        f = snap(u, (0, 0), (0.12, 0), (0.5, 1)) if u < 0.5 else 1.0; cl = ease((u - 0.3) / 0.45); tw = np.exp(-((u - 0.75) / 0.1) ** 2) * wave(u, 12) * 5
        pose |= {"roll": 176 * f, "up": 0.25 * W * np.sin(np.pi * f), "settle": True}
        for c, l in b.legs.items():
            s = np.sign(l["q"][-1][0]); pose["feet"][c] = (0.0, 0.0, 0.0, 0.0); pose.setdefault("limp", {})[c] = ease(u / 0.25); pose.setdefault("own", {})[c] = [(0, 0, s * (-34 * cl + tw)), (0, 0, s * -58 * cl), (0, 0, 0)]
        trunk(10 * cl)
    return pose


SECONDS = {"Idle_Loop": 4.0, "Walk_Loop": 0.95, "Trot_Loop": 0.58, "Run_Loop": 0.46, "Sit_Loop": 5.0, "Blow": 1.0, "Rake": 1.0, "RakeL": 1.0, "Leap": 0.5, "Call": 1.2, "Hit_Chest": 0.35, "Come": 0.75, "Death01": 1.6}
WINGED = {"Idle_Loop": 0.95, "Walk_Loop": 1.05, "Run_Loop": 0.9}
MANY = {"Idle_Loop": 3.0, "Walk_Loop": 0.62, "Trot_Loop": 0.44, "Run_Loop": 0.34}


# --- the horse -----------------------------------------------------------------------------------------------------
# Not a cat: its back hardly bends, the legs swing from the shoulder blade and the hip, and the neck nods with them. The gallop has four beats, hind, hind, fore, fore, and then all
# four are gathered under it in the air. what: the clip -> (share of its round a hoof stands, the stroke it makes there ahead and behind, how high it is lifted in front and behind, when each comes down)
HORSE = {"Walk": (0.62, 0.34, 0.38, 0.15, 0.12, {"Lb": 0.0, "Lf": 0.25, "Rb": 0.5, "Rf": 0.75}), "Trot": (0.38, 0.44, 0.48, 0.26, 0.21, {"Lb": 0.0, "Rf": 0.01, "Rb": 0.5, "Lf": 0.51}),
         "Run": (0.19, 0.54, 0.62, 0.42, 0.36, {"Rb": 0.0, "Lb": 0.13, "Rf": 0.35, "Lf": 0.49})}
HORSE_S = {"Idle_Loop": 4.0, "Walk_Loop": 1.2, "Trot_Loop": 0.8, "Run_Loop": 0.8}
HORSE_FPS = 60


def flow(u, a, b, *pts):
    """through all these keys in one go, never stopping at one; a, b: how fast it comes and leaves"""
    from scipy.interpolate import CubicSpline
    return float(CubicSpline(*zip(*pts), bc_type=((1, a), (1, b)))(u))


def hoof(p, duty, ahead, behind, lift, front, fast):
    """where a hoof is at p of its round: (dy, dz, how far its heel is up). It leaves the floor as fast as it went over it, and comes back so"""
    p %= 1.0; off = 46.0 if fast else 32.0; back = -(ahead + behind) / duty * (1 - duty)
    if p < duty:
        s = p / duty; return 0.0, ahead - (ahead + behind) * s, off * ease((s - 0.45) / 0.55)
    s = (p - duty) / (1 - duty); k = 0.55 if fast else 0.8
    z = flow(s, back * k, back * k, (0, -behind), (0.12, -behind * 1.12), (0.5, (ahead - behind) * 0.5), (0.88, ahead * 1.12), (1, ahead))
    y = lift * np.sin(np.pi * s ** (0.86 if front else 0.8)) ** 1.5
    return y, z, flow(s, 0, 0, (0, off), (0.32, (100.0 if front else 82.0) if fast else (70.0 if front else 54.0)), (0.7, 34.0 if fast else 22.0), (1, 0.0))


def horse(b, clip, u):
    if clip not in HORSE and clip != "Idle": return four(b, clip, u)
    L = b.leg; T = {}; pose = {"turn": T, "feet": {}}; c_ = lambda at, k=1.0: float(np.cos(2 * np.pi * k * (u - at)))
    def each(what, x, y=0.0, lag=0.0, k=1.0, wag=0.0):      # x: the same for all; y: how much it swings about that, each a little later than the one before
        for i, (n, j, q, _) in enumerate(b.line(what)): T[n] = (x + y * float(np.cos(2 * np.pi * (k * u - lag * j))) * (0.6 + 0.4 * j), wag * float(np.sin(2 * np.pi * (k * u - 0.13 * j))), 0.0)
    def upper(c, dz, much):      # the blade and the thigh go with the hoof: half of its way is theirs
        tag = c.split("_")[-1]; name = ("shoulder_" if tag.endswith("f") else "thigh_") + tag[0] + "0"
        if name in b.i: T[name] = (-much * dz / (0.5 * L), 0.0, 0.0)
    if clip == "Idle":
        br = c_(0.1, 2); turn_ = keys(u, (0, 0), (0.15, 0), (0.28, 16), (0.45, 16), (0.58, -10), (0.76, -10), (0.9, 0), (1, 0))
        pose |= {"up": 0.004 * L * br - 0.01 * L, "side": 0.012 * L * c_(0.2)}
        for c, l in b.legs.items(): pose["feet"][c] = (0.0, 0.05 * L, 0.03 * L, 44.0) if c.endswith("Lb") else (0.0, 0.0, 0.0, 0.0)      # one hind hoof rests on its tip
        for n, j, q, _ in b.line("neck"): T[n] = (4.0 + 1.2 * br, turn_ / q, 0.0)
        for n, j, q, _ in b.line("head"): T[n] = (-3.0 + 2.0 * c_(0.35, 2), 0.4 * turn_, 0.0)
        each("mane", 2.0, 1.5, 0.1); each("tail", -2.0, 1.5, 0.1, wag=6.0); return pose
    duty, ahead, behind, liftf, liftb, at = HORSE[clip]; fast = clip == "Run"
    for c, l in b.legs.items():
        tag = c.split("_")[-1]; front = l["front"]
        back = 0.0 if front else 0.08 if fast else 0.05; dy, dz, heel = hoof(u - at[tag], duty, (ahead - back) * L, (behind + back) * L, (liftf if front else liftb) * L, front, fast); pose["feet"][c] = (0.0, dy, dz, heel); upper(c, dz, (21.0 if front else 30.0) if fast else (13.0 if front else 17.0))
    if clip == "Walk":
        pose |= {"up": -0.03 * L + 0.010 * L * c_(0.1, 2), "roll": 1.0 * c_(0.3), "side": 0.012 * L * c_(0.3)}
        for n, j, q, _ in b.line("neck"): T[n] = (7.0 + 1.8 * c_(0.42, 2), 1.5 * c_(0.1), 0.0)
        for n, j, q, _ in b.line("head"): T[n] = (-7.0 - 1.6 * c_(0.36, 2), 0.0, 0.0)
        each("mane", 4.0, 3.0, 0.12, 2); each("tail", -4.0, 2.5, 0.12, 2, wag=7.0)
    elif clip == "Trot":
        pose |= {"up": -0.045 * L + 0.026 * L * c_(0.46, 2), "roll": 0.8 * c_(0.2)}
        for n, j, q, _ in b.line("neck"): T[n] = (7.0 + 1.0 * c_(0.2, 2), 0.0, 0.0)
        for n, j, q, _ in b.line("head"): T[n] = (-6.0 - 1.1 * c_(0.14, 2), 0.0, 0.0)
        each("mane", 14.0, 6.0, 0.16, 2); each("tail", 0.0, 5.0, 0.14, 2, wag=4.0); pose["lie"] = 0.4
    else:      # it comes down on its hind legs, rolls over on to the fore ones and is thrown off them
        pose |= {"up": -0.075 * L + 0.06 * L * c_(0.88), "pitch": 4.0 * c_(0.6), "fwd": 0.02 * L * c_(0.2), "roll": 1.2 * c_(0.45)}
        for n, j, q, _ in b.line("spine"): T[n] = ((-3.0 if j == 0 else 2.0) * c_(0.95), 0.0, 0.0)      # the loins alone give
        for n, j, q, _ in b.line("neck"): T[n] = (14.0 + 4.5 * c_(0.66 + 0.04 * j), 0.0, 0.0)
        for n, j, q, _ in b.line("head"): T[n] = (-20.0 - 5.5 * c_(0.6), 0.0, 0.0)
        each("mane", 33.0, 15.0, 0.2); each("tail", 0.0, 11.0, 0.17, wag=3.0); pose["lie"] = 0.86
    return pose


def clips(marks, names, par, pos, bones, ends, P, who, w):
    """[(clip, times, {bone: turns}, where the root is)]. A body that falls is let down until it lies (settle)."""
    b = Body(marks, names, par, pos, bones, ends); move = winged if marks.get("flies") else many if marks["kind"] == "bug" else horse if marks.get("horse") else four
    sec = SECONDS | (WINGED if marks.get("flies") else MANY if marks["kind"] == "bug" else {}); out = []
    if marks.get("horse"): sec = {k: v for k, v in sec.items() if k not in ("Rake", "RakeL", "Sit_Loop")} | HORSE_S
    if marks.get("flies"): sec = {k: v for k, v in sec.items() if k not in ("Trot_Loop", "Sit_Loop", "Rake", "RakeL", "Leap")}
    if marks["kind"] == "bug": sec = {k: v for k, v in sec.items() if k not in ("Sit_Loop", "Leap")}
    some = np.random.default_rng(2).choice(len(P), min(len(P), 4000), replace=False); Ph, wh, wt = P[some], who[some], w[some]
    for clip, s in sec.items():
        name = clip.replace("_Loop", "").replace("Hit_Chest", "Hit").replace("Death01", "Death"); t = np.linspace(0, s, max(round(s * (HORSE_FPS if marks.get("horse") else FPS)), 8) + 1); turns = {n: [] for n in names}; where = []
        for x in t:
            pose = move(b, name, float(x / s)); q, root, G, X = b.solve(pose)
            if pose.get("settle"):      # the lowest of its skin lies on the floor
                low = np.zeros(len(some))
                for i in range(len(names)): on = np.where(wh == i, wt, 0).sum(1); k = on > 0; low[k] += on[k] * (G[i].apply(Ph[k] - b.pos[i]) + X[i])[:, 1]
                floor = low.min(); u = x / s; root = root - UP * floor * (1.0 if floor < 0 or u > 0.55 else ease((u - 0.2) / 0.35))
            for n in names: turns[n].append(q[n])
            where.append(root)
        out.append((clip, t, turns, np.array(where)))
    return out


def gaits(marks, names, par, pos, bones, ends, H):
    """how fast the floor must pass under it so that no foot slides, in its own heights a second: walk, trot, run"""
    b = Body(marks, names, par, pos, bones, ends)
    if marks.get("horse"): return [round((HORSE[c][1] + HORSE[c][2]) * b.leg / (HORSE[c][0] * HORSE_S[c + "_Loop"]) / H, 2) for c in ("Walk", "Trot", "Run")]
    if marks["kind"] == "bug": return [round(st * b.wide / (d * MANY[c]) / H, 2) for c, d, st in (("Walk_Loop", 0.62, 0.42), ("Trot_Loop", 0.56, 0.58), ("Run_Loop", 0.5, 0.8))]
    return [round(st * b.leg / (d * SECONDS[c]) / H, 2) for c, d, st in (("Walk_Loop", 0.62, 0.62), ("Trot_Loop", 0.46, 1.0), ("Run_Loop", 0.3, 1.3))]
