"""Puppet-rigs the hero's own painted idle frame (art/hero/f00.png) into new animation frames: the sprite is cut into legs (thigh+shin+foot),
arms, head and cape, then each piece is rotated about its joint (nearest-neighbour, so the pixels stay crisp).
Outputs art/hero/rig/walk_00..07, run_00..07, dash_00..03 (canvas 195x207, source centred, so the in-game alignment is unchanged).
Run: python tools/rig_hero.py [--debug]"""
import os, sys, math
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "art", "hero", "f00.png")
OUT = os.path.join(ROOT, "art", "hero", "rig")
CW, CH, OFX = 195, 207, 30           # output canvas; source pasted at x offset OFX

# joints in source pixel coordinates
HIP = (92, 112); HIP_L = (80, 112); KNEE_L = (67, 141); ANK_L = (47, 188)
HIP_R = (104, 112); KNEE_R = (111, 145); ANK_R = (107, 188)
SH_L = (76, 54); EL_L = (68, 80); HAND_L = (65, 103)
SH_R = (112, 52); EL_R = (118, 74); HAND_R = (122, 96)
NECK = (97, 33)


def seg_dist(px, py, a, b):
    ax, ay = a; bx, by = b
    dx, dy = bx - ax, by - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
    return np.hypot(px - (ax + t * dx), py - (ay + t * dy))


def load_parts():
    im = np.array(Image.open(SRC).convert("RGBA"))
    H, W = im.shape[:2]
    al = im[..., 3] > 100
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    r, g, b = im[..., 0].astype(int), im[..., 1].astype(int), im[..., 2].astype(int)
    red = (r > g + 35) & (r > b + 35)
    taken = np.zeros_like(al)
    parts = {}

    def take(name, m):
        m = m & al & ~taken
        parts[name] = m; taken[:] |= m
    # feet / shins / thighs: non-red pixels only, so the cape strips stay in the cape layer
    take("shin_R", (seg_dist(xx, yy, KNEE_R, ANK_R) < 11) & (yy > KNEE_R[1]) & ~red | ((xx > 97) & (yy > 185) & ~red))
    take("shin_L", (seg_dist(xx, yy, KNEE_L, ANK_L) < 11.5) & (yy > KNEE_L[1] - 3) & ~red | ((xx > 33) & (xx < 64) & (yy > 187) & ~red))
    take("thigh_R", (seg_dist(xx, yy, (HIP_R[0], HIP_R[1] + 6), KNEE_R) < 15.5) & (yy > HIP_R[1] + 4) & ~red)
    take("thigh_L", (seg_dist(xx, yy, (HIP_L[0], HIP_L[1] + 6), KNEE_L) < 15.5) & (yy > HIP_L[1] + 4) & ~red)
    take("head", (yy < 33) & (xx > 80) & ~red)
    take("arm_L", (seg_dist(xx, yy, SH_L, EL_L) < 11) & ~red & (yy > 56) | (seg_dist(xx, yy, EL_L, HAND_L) < 9.5) & ~red)
    take("arm_R", (seg_dist(xx, yy, SH_R, EL_R) < 10) & ~red & (xx > 107) & (yy > 56) | (seg_dist(xx, yy, EL_R, HAND_R) < 8.5) & ~red & (xx > 107))
    lab, n = ndi.label(red & (yy > 56) & (xx < 100))                       # the cape proper: large connected red regions only
    big = [i for i in range(1, n + 1) if (lab == i).sum() > 120]
    take("cape", np.isin(lab, big))
    left = al & ~taken & (yy > 120) & ~red                                   # residue of the legs: give it to the nearest leg piece
    for sx_, name_in, kn, hp, ak in ((xx < 89, "L", KNEE_L, HIP_L, ANK_L), (xx >= 89, "R", KNEE_R, HIP_R, ANK_R)):
        near = np.minimum(seg_dist(xx, yy, hp, kn), seg_dist(xx, yy, kn, ak)) < 15.5          # only hugging the leg bones, not the hanging cape
        up = left & sx_ & near & (yy < kn[1]); lo = left & sx_ & near & (yy >= kn[1])
        parts["thigh_" + name_in] |= up; parts["shin_" + name_in] |= lo; taken[:] |= up | lo
    take("torso", al)
    # thighs also reach up under the pelvis (those pixels stay in the torso too), so rotating a thigh never opens a hole at the hip
    for leg, hip, knee in (("R", HIP_R, KNEE_R), ("L", HIP_L, KNEE_L)):
        ext = (seg_dist(xx, yy, (hip[0], hip[1] - 10), knee) < 15.5) & (yy > hip[1] - 12) & ~red & al
        parts["thigh_" + leg] = parts["thigh_" + leg] | (parts["shin_" + leg] & (yy < knee[1] + 9)) | (ext & ~parts["shin_R"] & ~parts["shin_L"] & ~parts["arm_L"] & ~parts["arm_R"] & ~parts["head"])
    return im, parts


# ---------- affine helpers (3x3 forward matrices in source space) ----------
def T(x, y): return np.array([[1, 0, x], [0, 1, y], [0, 0, 1.0]])
def Rot(a, p): c, s = math.cos(a), math.sin(a); return T(*p) @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.0]]) @ T(-p[0], -p[1])
def Shear(k, y0): return T(0, y0) @ np.array([[1, k, 0], [0, 1, 0], [0, 0, 1.0]]) @ T(0, -y0)


def blit(canvas, im, mask, M, dx=0.0, dy=0.0):
    """Draw pixels of `im` inside `mask`, moved by forward matrix M (then shifted by dx,dy), onto the canvas (nearest-neighbour)."""
    piece = im.copy(); piece[~mask] = 0
    full = T(OFX + dx, dy) @ M
    inv = np.linalg.inv(full)
    img = Image.fromarray(piece).transform((CW, CH), Image.AFFINE, (inv[0, 0], inv[0, 1], inv[0, 2], inv[1, 0], inv[1, 1], inv[1, 2]), Image.NEAREST)
    a = np.array(img)
    m = a[..., 3] > 100
    canvas[m] = a[m]


def pose(im, parts, p):
    """p: dict of angles (degrees) - lean, thigh_L/R, flex_L/R, arm_L/R, head, cape shear, bob (px), shift_x."""
    d = math.radians
    cv = np.zeros((CH, CW, 4), np.uint8)
    U = Rot(d(p.get("lean", 0)), HIP)                       # whole upper body leans about the hips
    bob = p.get("bob", 0.0); sx = p.get("sx", 0.0)
    for leg, hip, knee in (("L", HIP_L, KNEE_L), ("R", HIP_R, KNEE_R)):   # far (rear) leg first
        th = Rot(d(-p.get("thigh_" + leg, 0)), hip)
        sh = th @ Rot(d(p.get("flex_" + leg, 0)), knee)
        blit(cv, im, parts["shin_" + leg], sh, sx, bob); blit(cv, im, parts["thigh_" + leg], th, sx, bob)
    blit(cv, im, parts["cape"], U @ Shear(p.get("cape", -3) / 100.0, 56), sx, bob)
    blit(cv, im, parts["torso"], U, sx, bob)
    blit(cv, im, parts["arm_L"], U @ Rot(d(-p.get("arm_L", 0)), SH_L), sx, bob)
    blit(cv, im, parts["arm_R"], U @ Rot(d(-p.get("arm_R", 0)), SH_R), sx, bob)
    blit(cv, im, parts["head"], U @ Rot(d(p.get("head", 0)), NECK), sx, bob)
    lab, n = ndi.label(cv[..., 3] > 0, structure=np.ones((3, 3)))               # drop stray specks left where cut pieces fray
    if n:
        keep = np.isin(lab, [i + 1 for i, c in enumerate(ndi.sum(np.ones_like(lab), lab, range(1, n + 1))) if c >= 40])
        cv[~keep] = 0
    return Image.fromarray(cv)


def hand(p):
    """Where the weapon hand ends up in the output canvas, same maths as pose()."""
    d = math.radians
    M = T(OFX + p.get("sx", 0.0), p.get("bob", 0.0)) @ Rot(d(p.get("lean", 0)), HIP) @ Rot(d(-p.get("arm_R", 0)), SH_R)
    v = M @ np.array([HAND_R[0], HAND_R[1], 1.0])
    return [round(float(v[0]), 1), round(float(v[1]), 1)]


def walk_params(i, n=8, amp=21, flex=34, run=False):
    ph = 2 * math.pi * i / n
    a = amp * (1.45 if run else 1.0); f = flex * (1.3 if run else 1.0)
    pr = {
        "thigh_R": a * math.sin(ph), "thigh_L": -a * math.sin(ph),
        "flex_R": f * max(0.0, math.cos(ph)) ** 1.1, "flex_L": f * max(0.0, -math.cos(ph)) ** 1.1,
        "arm_R": -(18 if run else 12) * math.sin(ph) * -1, "arm_L": (18 if run else 12) * math.sin(ph) * -1,
        "bob": (2.4 if run else 1.8) * abs(math.sin(ph)) - 1.0, "lean": 9 if run else 3,
        "head": -1.5 * math.sin(ph * 2), "cape": (-6 if run else -3) - 2.5 * math.cos(2 * ph),
    }
    return pr


IDLE = [{"bob": b, "arm_R": a, "arm_L": -a, "head": h, "cape": c, "lean": l} for b, a, h, c, l in
        ((0.0, 0, 0, -3, 0), (-0.8, 1.5, -0.6, -4, 0.4), (-1.2, 2.5, -1.0, -5, 0.6), (-0.6, 1.2, -0.4, -4, 0.3))]   # slow breathing

# weapon-arm attack poses: coil -> strike -> follow-through -> recover (arm_R positive = forward/up)
ATK = [
    {"lean": -9, "thigh_R": -10, "thigh_L": 14, "flex_R": 22, "flex_L": 6, "arm_R": -55, "arm_L": 20, "bob": 3, "cape": 2, "head": -3, "sx": -3},       # coil: weight back, weapon arm drawn behind
    {"lean": 20, "thigh_R": 26, "thigh_L": -30, "flex_R": 30, "flex_L": 10, "arm_R": 88, "arm_L": -30, "bob": 2, "cape": -14, "head": 6, "sx": 5},      # strike: lunge, arm fully forward
    {"lean": 28, "thigh_R": 32, "thigh_L": -36, "flex_R": 38, "flex_L": 14, "arm_R": 125, "arm_L": -40, "bob": 5, "cape": -18, "head": 9, "sx": 7},     # follow-through: low and long
    {"lean": 8, "thigh_R": 12, "thigh_L": -14, "flex_R": 14, "flex_L": 4, "arm_R": 30, "arm_L": -10, "bob": 1, "cape": -7, "head": 2, "sx": 2},         # recover
]

DASH = [
    {"lean": 14, "thigh_R": 18, "thigh_L": 10, "flex_R": 40, "flex_L": 55, "arm_R": 25, "arm_L": 22, "bob": 7, "cape": -6, "head": 3},           # crouch / wind-up
    {"lean": 36, "thigh_R": 40, "thigh_L": -42, "flex_R": 8, "flex_L": 28, "arm_R": 40, "arm_L": 45, "bob": 0, "cape": -16, "head": -8, "sx": 6},   # lunge
    {"lean": 38, "thigh_R": 36, "thigh_L": -46, "flex_R": 10, "flex_L": 34, "arm_R": 44, "arm_L": 48, "bob": -1, "cape": -18, "head": -9, "sx": 8},  # hang
    {"lean": 22, "thigh_R": 30, "thigh_L": -20, "flex_R": 30, "flex_L": 50, "arm_R": 28, "arm_L": 30, "bob": 4, "cape": -9, "head": -3, "sx": 4},   # landing slide
]


def build(debug=False):
    im, parts = load_parts()
    os.makedirs(OUT, exist_ok=True)
    if debug:
        cols = {"shin_R": (255, 80, 80), "shin_L": (80, 255, 80), "thigh_R": (255, 160, 80), "thigh_L": (160, 255, 80), "head": (80, 160, 255),
                "arm_L": (255, 255, 80), "arm_R": (255, 80, 255), "cape": (200, 40, 40), "torso": (90, 90, 110)}
        dbg = np.zeros(im.shape, np.uint8)
        for k, m in parts.items(): dbg[m] = (*cols[k], 255)
        Image.fromarray(dbg).resize((im.shape[1] * 4, im.shape[0] * 4), Image.NEAREST).save(os.path.join(OUT, "_parts.png"))
    for i in range(8):
        pose(im, parts, walk_params(i)).save(os.path.join(OUT, f"walk_{i:02d}.png"))
        pose(im, parts, walk_params(i, run=True)).save(os.path.join(OUT, f"run_{i:02d}.png"))
    for i, p in enumerate(DASH): pose(im, parts, p).save(os.path.join(OUT, f"dash_{i:02d}.png"))
    pose(im, parts, {}).save(os.path.join(OUT, "rest.png"))
    for i, pr in enumerate(IDLE): pose(im, parts, pr).save(os.path.join(OUT, f"idle_{i:02d}.png"))
    import json
    hands = {f"idle_{i:02d}": hand(pr) for i, pr in enumerate(IDLE)}
    for i in range(8): hands[f"walk_{i:02d}"] = hand(walk_params(i)); hands[f"run_{i:02d}"] = hand(walk_params(i, run=True))
    global CW, OFX
    CW, OFX = 270, 67                    # attack frames: wider canvas (still centred on the body) so the extended arm isn't clipped
    for i, pr in enumerate(ATK):
        pose(im, parts, pr).save(os.path.join(OUT, f"atk_{i:02d}.png")); hands[f"atk_{i:02d}"] = hand(pr)
    json.dump(hands, open(os.path.join(OUT, "hands.json"), "w"))
    print("rig frames written to", OUT)


if __name__ == "__main__":
    build("--debug" in sys.argv)
