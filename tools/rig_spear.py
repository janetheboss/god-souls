"""Full-body spear, bow and gun animation for the current hero, puppet-rigged from his own side-view walk frame (art/hero/sheet/walk_03.png).

The frame is cut into head, near arm (upper + forearm), legs (thigh + shin), cape and torso; the torso is under-painted where
the arm and thighs lay over it, so moving them never opens holes. Both hands are solved onto the spear shaft (two-bone IK;
the far arm is a darkened copy of the near one, drawn behind the body). Each move is a few keyposes eased into 12 frames,
and every move starts and ends on the same ready pose, so the combo reads as one motion.

Writes art/hero/spear_rig/<move>_00..11.png (canvas = walk frame padded PAD_X each side and PAD_T on top, feet on the same
bottom row, so it draws exactly like the walk sheet at SHEET_H) and hold.json: per frame the front hand (canvas px) and the
spear angle (degrees, + = tip down); player.gd draws the spear from it.
Run: python tools/rig_spear.py [--debug]
"""
import json
import math
import os
import sys
import time

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "hero", "sheet", "walk_03.png")
OUT = os.path.join(ROOT, "art", "hero", "spear_rig")
PAD_X, PAD_T = 130, 40     # wide: an amplified lunge carries him ~45 px forward
N = 24                     # frames per move

# joints in walk_03 pixels
HEAD_C = (178, 50); NECK = (172, 76)
ARM_SRC = os.path.join(ROOT, "art", "hero", "sheet", "walk_08.png")   # its arm swings clear of the body: the arm pieces come from it
SH = (156, 100); EL = (175, 121); HAND = (194, 131)          # near arm joints, in walk_08 pixels
SH_BODY = (176, 99)                                           # where the near shoulder sits on walk_03
SH_REAR = (163, 101)                                          # far shoulder, on walk_03
HIP = (152, 186)
HIP_B = (142, 188); KNEE_B = (102, 213); ANK_B = (74, 243)    # back leg
HIP_F = (163, 190); KNEE_F = (176, 222); ANK_F = (175, 252)   # front leg
GRIP_GAP = 44.0            # rear hand sits this far back along the shaft from the front hand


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
    r, g, b = (im[..., i].astype(int) for i in range(3))
    red = (r > g + 40) & (r > b + 40)
    parts, taken = {}, np.zeros_like(al)

    def take(name, m):
        m = m & al & ~taken
        parts[name] = m
        taken[:] |= m

    take("armgone", (xx > 178) & (yy > 92) & (yy < 172) & ~red)     # walk_03's own hanging arm: dropped, the posed arm replaces it
    take("head", (np.hypot(xx - HEAD_C[0], yy - HEAD_C[1]) < 25) & (yy < NECK[1]) & ~red)
    take("shin_F", ((seg_dist(xx, yy, KNEE_F, ANK_F) < 12) & (yy > KNEE_F[1]) | (xx > 160) & (yy > 244)) & ~red)
    take("shin_B", ((seg_dist(xx, yy, KNEE_B, ANK_B) < 12) & (yy > KNEE_B[1] - 2) | (xx < 100) & (yy > 230)) & ~red)
    take("thigh_F", (seg_dist(xx, yy, HIP_F, KNEE_F) < 14) & (yy > HIP_F[1] - 4) & ~red)
    take("thigh_B", (seg_dist(xx, yy, HIP_B, KNEE_B) < 14) & (yy > HIP_B[1] - 4) & ~red)
    lab, n = ndi.label(red & (xx < 150) & (yy > 84))
    take("cape", np.isin(lab, [i for i in range(1, n + 1) if (lab == i).sum() > 150]))
    take("torso", al)
    # under-paint: torso pixels hidden by the arm / upper thighs get the colour of the nearest torso pixel
    body = ndi.binary_closing(parts["torso"] | parts["cape"], structure=np.ones((15, 15)))
    hole = (parts["armgone"] | parts["thigh_F"] | parts["thigh_B"]) & body & (yy < HIP[1] + 12)
    src = parts["torso"] & ~hole
    _, (iy, ix) = ndi.distance_transform_edt(~src, return_indices=True)
    under = im.copy()
    under[hole] = im[iy[hole], ix[hole]]
    under[hole, :3] = (under[hole, :3] * 0.8).astype(np.uint8)        # a touch darker: it is in shadow behind the limb
    parts["torso"] = parts["torso"] | hole
    # the arm, from walk_08
    arm = np.array(Image.open(ARM_SRC).convert("RGBA"))
    aal = arm[..., 3] > 100
    ah, aw = arm.shape[:2]
    ay, ax = np.mgrid[0:ah, 0:aw].astype(float)
    parts["fore"] = aal & ((seg_dist(ax, ay, EL, HAND) < 9.5) | (np.hypot(ax - HAND[0], ay - HAND[1]) < 8)) & (ax > EL[0] - 6)
    parts["upper"] = aal & (seg_dist(ax, ay, SH, EL) < 10.5) & ~parts["fore"]
    return im, under, parts, arm


# ---------- 2D affine helpers (3x3, source space) ----------
def T(x, y): return np.array([[1, 0, x], [0, 1, y], [0, 0, 1.0]])
def R(a): c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.0]])
def Rot(a, p): return T(*p) @ R(a) @ T(-p[0], -p[1])
def Shear(k, y0): return T(0, y0) @ np.array([[1, k, 0], [0, 1, 0], [0, 0, 1.0]]) @ T(0, -y0)
def apply(M, p): v = M @ np.array([p[0], p[1], 1.0]); return np.array([v[0], v[1]])
def ang(v): return math.atan2(v[1], v[0])


def blit(cv, im, mask, M, tint=1.0):
    piece = im.copy()
    piece[~mask] = 0
    if tint != 1.0:
        piece[..., :3] = (piece[..., :3] * tint).astype(np.uint8)
    full = T(PAD_X, PAD_T) @ M
    inv = np.linalg.inv(full)
    h, w = cv.shape[:2]
    img = Image.fromarray(piece).transform((w, h), Image.AFFINE, tuple(inv[:2].ravel()), Image.NEAREST)
    a = np.array(img)
    m = a[..., 3] > 100
    cv[m] = a[m]


def ik(s, target, a, b):
    """Two-bone IK: elbow position for shoulder s reaching target, elbow bent downward."""
    d = target - s
    L = min(max(np.hypot(*d), abs(a - b) + 1e-3), a + b - 1e-3)
    base = ang(d)
    al = math.acos((a * a + L * L - b * b) / (2 * a * L))
    cands = [s + a * np.array([math.cos(base + k * al), math.sin(base + k * al)]) for k in (1, -1)]
    return max(cands, key=lambda e: e[1])


def arm_mats(S, P):
    S = np.asarray(S, float)
    """Forward matrices for upper arm and forearm, the shoulder moved to S and the hand reaching P."""
    a = np.hypot(EL[0] - SH[0], EL[1] - SH[1])
    b = np.hypot(HAND[0] - EL[0], HAND[1] - EL[1])
    E = ik(S, P, a, b)
    Hn = E + (P - E) / max(np.hypot(*(P - E)), 1e-6) * b
    mu = T(*S) @ R(ang(E - S) - ang(np.subtract(EL, SH))) @ T(-SH[0], -SH[1])
    mf = T(*E) @ R(ang(Hn - E) - ang(np.subtract(HAND, EL))) @ T(-EL[0], -EL[1])
    return mu, mf, Hn


def pose(im, under, parts, arm, p):
    """p: lean, sx, bob, thigh_B/F, flex_B/F, head, cape (shear %), hand (x, y source px), ang (deg, + = tip down)."""
    d = math.radians
    cv = np.zeros((im.shape[0] + PAD_T, im.shape[1] + 2 * PAD_X, 4), np.uint8)
    move = T(p["sx"], p["bob"])
    U = move @ Rot(d(p["lean"]), HIP)
    hand = np.array(p["hand"], float)
    sdir = np.array([math.cos(d(p["ang"])), math.sin(d(p["ang"]))])
    if "rear" in p:                                   # bow: the draw hand has its own target (the string)
        rear = np.array(p["rear"], float)
    else:                                             # spear / gun: on the weapon, gap back along it and drop below it
        rear = hand - sdir * p.get("gap", GRIP_GAP) + np.array([-sdir[1], sdir[0]]) * p.get("drop", 0.0)
    # far arm behind everything (darker copy of the near arm, on the far shoulder)
    mu, mf, rn = arm_mats(apply(U, SH_REAR), rear)
    blit(cv, arm, parts["upper"], mu, 0.55)
    blit(cv, arm, parts["fore"], mf, 0.55)
    for leg, hip, knee in (("B", HIP_B, KNEE_B), ("F", HIP_F, KNEE_F)):
        th = move @ Rot(d(-p.get("thigh_" + leg, 0)), hip)
        sh = th @ Rot(d(p.get("flex_" + leg, 0)), knee)
        blit(cv, im, parts["shin_" + leg], sh)
        blit(cv, im, parts["thigh_" + leg], th)
    blit(cv, im, parts["cape"], U @ Shear(p["cape"] / 100.0, 90))
    blit(cv, under, parts["torso"] & ~parts["armgone"], U)
    blit(cv, im, parts["head"], U @ Rot(d(p["head"]), NECK))
    mu, mf, hn = arm_mats(apply(U, SH_BODY), hand)
    blit(cv, arm, parts["upper"], mu)
    blit(cv, arm, parts["fore"], mf)
    lab, n = ndi.label(cv[..., 3] > 0, structure=np.ones((3, 3)))
    if n:
        sizes = ndi.sum(np.ones_like(lab), lab, range(1, n + 1))
        cv[~np.isin(lab, [i + 1 for i, c in enumerate(sizes) if c >= 30])] = 0
    return Image.fromarray(cv), [round(float(hn[0] + PAD_X), 1), round(float(hn[1] + PAD_T), 1)], [round(float(rn[0] + PAD_X), 1), round(float(rn[1] + PAD_T), 1)]


READY = {"lean": 0, "sx": 0, "bob": 0, "thigh_B": 0, "flex_B": 0, "thigh_F": 0, "flex_F": 0, "head": 0, "cape": 0, "hand": (206, 150), "ang": -6}


def k(**kw):
    p = dict(READY)
    p.update(kw)
    return p


# move: [(time 0..1, pose)], first and last are READY. The hit lands at windup / anim_dur = 0.08 / 0.38 = 0.21.
MOVES = {
    "thrust1": [(0.0, READY),                                                        # drawn back, held, then shot out
                (0.08, k(lean=-8, sx=-8, bob=2, thigh_F=-6, flex_B=10, hand=(174, 142), ang=-4, cape=6, head=-2)),
                (0.17, k(lean=-9, sx=-9, bob=2, thigh_F=-7, flex_B=11, hand=(170, 142), ang=-4, cape=7, head=-3)),
                (0.21, k(lean=14, sx=12, bob=3, thigh_F=11, flex_F=7, thigh_B=-7, hand=(254, 130), ang=-1, cape=-12, head=4)),
                (0.28, k(lean=16, sx=14, bob=4, thigh_F=12, flex_F=8, thigh_B=-8, hand=(258, 132), ang=0, cape=-16, head=5)),
                (0.55, k(lean=15, sx=14, bob=4, thigh_F=12, flex_F=8, thigh_B=-8, hand=(257, 132), ang=0, cape=-17, head=5)),
                (0.80, k(lean=5, sx=4, bob=1, thigh_F=4, hand=(222, 142), ang=-3, cape=-6, head=1)),
                (1.0, READY)],
    "thrust2": [(0.0, READY),                                                        # low thrust from a crouch
                (0.08, k(lean=-6, sx=-6, bob=5, flex_B=13, flex_F=7, hand=(176, 160), ang=2, cape=6, head=-1)),
                (0.17, k(lean=-7, sx=-7, bob=6, flex_B=14, flex_F=8, hand=(172, 162), ang=2, cape=7, head=-2)),
                (0.21, k(lean=15, sx=13, bob=6, thigh_F=12, flex_F=12, thigh_B=-8, hand=(255, 152), ang=3, cape=-12, head=5)),
                (0.28, k(lean=17, sx=14, bob=7, thigh_F=14, flex_F=14, thigh_B=-10, hand=(259, 154), ang=3, cape=-16, head=6)),
                (0.55, k(lean=16, sx=14, bob=7, thigh_F=14, flex_F=14, thigh_B=-10, hand=(258, 154), ang=3, cape=-17, head=6)),
                (0.80, k(lean=6, sx=4, bob=3, thigh_F=4, flex_F=5, hand=(222, 152), ang=0, cape=-6, head=2)),
                (1.0, READY)],
    "sweep":   [(0.0, READY),                                                        # finisher: the spear raised back and swung down wide
                (0.08, k(lean=-10, sx=-5, bob=1, thigh_F=-4, hand=(186, 86), ang=-70, cape=7, head=-4)),
                (0.17, k(lean=-11, sx=-6, bob=0, thigh_F=-5, hand=(184, 82), ang=-76, cape=8, head=-4)),
                (0.21, k(lean=8, sx=6, bob=5, thigh_F=6, flex_F=10, hand=(232, 136), ang=6, cape=-10, head=3)),
                (0.28, k(lean=16, sx=11, bob=8, thigh_F=11, flex_F=18, flex_B=12, hand=(236, 158), ang=30, cape=-16, head=6)),
                (0.60, k(lean=16, sx=11, bob=8, thigh_F=11, flex_F=18, flex_B=12, hand=(234, 160), ang=32, cape=-17, head=6)),
                (0.85, k(lean=5, sx=4, bob=2, hand=(214, 152), ang=6, cape=-6, head=2)),
                (1.0, READY)],
    "dash":    [(0.0, k(lean=10, sx=4, bob=3, flex_F=8, hand=(196, 146), ang=-3, cape=-8)),
                (0.21, k(lean=22, sx=18, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, hand=(262, 138), ang=0, cape=-20, head=6)),
                (0.45, k(lean=22, sx=19, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, hand=(265, 139), ang=0, cape=-22, head=6)),
                (1.0, READY)],
    "hold":    [(0.0, k(lean=-9, sx=-8, bob=4, thigh_F=-6, flex_B=14, hand=(172, 140), ang=-3, cape=7, head=-3)),
                (1.0, k(lean=-9, sx=-8, bob=4, thigh_F=-6, flex_B=14, hand=(172, 140), ang=-3, cape=7, head=-3))],
    "special": [(0.0, k(lean=-9, sx=-8, bob=4, thigh_F=-6, flex_B=14, hand=(172, 140), ang=-3, cape=7, head=-3)),
                (0.10, k(lean=24, sx=20, bob=6, thigh_F=18, flex_F=10, thigh_B=-14, hand=(266, 136), ang=-1, cape=-22, head=6)),
                (0.45, k(lean=24, sx=21, bob=6, thigh_F=18, flex_F=10, thigh_B=-14, hand=(268, 137), ang=-1, cape=-24, head=6)),
                (1.0, READY)],
}

# Bow: front hand holds the bow out at shoulder height (ang = aim, 0 = level), "rear" is the draw hand on the string.
BOW_READY = k(hand=(238, 98), ang=0, rear=(204, 99), lean=0, cape=0)
def kb(**kw):
    p = dict(BOW_READY)
    p.update(kw)
    return p
BOW_FULL = kb(rear=(182, 86), lean=-4, sx=-2, head=-2, thigh_F=-3, flex_B=5, cape=3)
BOW_MOVES = {
    "draw": [(0.0, BOW_READY), (1.0, BOW_FULL)],                                         # by charge: draw_00 (nocked) .. draw_05 (full)
    "shoot": [(0.0, kb(rear=(166, 90), hand=(233, 96), lean=-2, sx=-1, cape=4)),        # release: the draw hand flies back past the cheek
              (0.3, kb(rear=(170, 94), lean=-1, cape=2)),
              (0.62, kb(rear=(204, 104), cape=0)),                                       # reach to nock the next arrow
              (1.0, kb(rear=(194, 95), lean=-2, cape=1))],                               # half drawn again
    "special": [(0.0, kb(rear=(160, 86), hand=(226, 92), ang=-6, lean=-9, sx=-9, head=-4, flex_B=10, thigh_F=-5, cape=9)),
                (0.35, kb(rear=(166, 92), hand=(232, 96), ang=-2, lean=-4, sx=-4, cape=4)),
                (0.7, kb(rear=(204, 104))),
                (1.0, kb(rear=(194, 95), lean=-2, cape=1))],
}

# Gun: held level in both hands at shoulder height, rear hand on the grip (gap back, dropped below the barrel line).
GUN_READY = k(hand=(236, 104), ang=0, gap=28, drop=7, lean=2, cape=-2)
def kg(**kw):
    p = dict(GUN_READY)
    p.update(kw)
    return p
GUN_MOVES = {
    "shot": [(0.0, kg(hand=(226, 98), ang=-11, lean=-4, sx=-3, head=-2, cape=2)),       # kick: muzzle climbs, weight rocks back
             (0.35, kg(hand=(233, 102), ang=-3, lean=0, sx=-1)),
             (1.0, GUN_READY)],
    "special": [(0.0, kg(hand=(212, 88), ang=-26, lean=-13, sx=-13, head=-6, flex_B=12, thigh_F=-7, cape=10)),
                (0.3, kg(hand=(220, 95), ang=-13, lean=-7, sx=-8, head=-3, flex_B=6, cape=5)),
                (0.7, kg(hand=(233, 103), ang=-3, lean=0, sx=-2)),
                (1.0, GUN_READY)],
}

# Melee: hand / ang = the front hand and its weapon (0 = pointing forward, + = tip down, a full turn goes on past 360);
# rear = the off hand (resting for the sword, on the haft for the hammer, holding the second blade for daggers and claws,
# whose angle is rang). Each move's contact key sits at windup / anim_dur (weapons_data.gd; anim_dur = cooldown clamped
# to 0.12..0.4, specials 0.35): sword 0.06/0.32, hammer 0.25/0.4, daggers 0.03/0.17, claws 0.04/0.2.
def km(base, **kw):
    p = dict(base)
    p.update(kw)
    return p


SW = km(READY, hand=(198, 144), ang=-40, rear=(158, 150), rang=0)
SWORD_MOVES = {
    "cut1": [(0.0, SW),                                                               # slash: coiled over the shoulder, snapped through
             (0.07, km(SW, hand=(184, 100), ang=-150, rear=(156, 138), lean=-8, sx=-6, flex_B=8, thigh_F=-4, cape=6, head=-3)),
             (0.15, km(SW, hand=(182, 96), ang=-156, rear=(154, 136), lean=-9, sx=-7, flex_B=9, thigh_F=-5, cape=7, head=-3)),
             (0.19, km(SW, hand=(232, 124), ang=10, lean=13, sx=11, thigh_F=10, flex_F=7, thigh_B=-6, cape=-12, head=3)),
             (0.25, km(SW, hand=(222, 156), ang=96, lean=15, sx=12, bob=3, thigh_F=11, flex_F=9, thigh_B=-6, cape=-15, head=4)),
             (0.55, km(SW, hand=(220, 158), ang=100, lean=14, sx=12, bob=3, thigh_F=11, flex_F=9, thigh_B=-6, cape=-16, head=4)),
             (0.80, km(SW, hand=(206, 150), ang=10, lean=5, sx=4, cape=-6, head=1)),
             (1.0, SW)],
    "cut2": [(0.0, SW),                                                               # backhand: low and forward, ripped up over the head
             (0.07, km(SW, hand=(200, 166), ang=112, lean=4, sx=0, bob=6, flex_F=12, flex_B=10, cape=3, head=-1)),
             (0.15, km(SW, hand=(198, 168), ang=118, lean=4, sx=-1, bob=7, flex_F=13, flex_B=11, cape=4, head=-1)),
             (0.19, km(SW, hand=(236, 112), ang=-30, lean=12, sx=11, bob=-2, thigh_F=9, cape=-11, head=2)),
             (0.25, km(SW, hand=(208, 72), ang=-132, lean=7, sx=12, bob=-4, thigh_F=7, cape=-13, head=-3)),
             (0.55, km(SW, hand=(206, 70), ang=-138, lean=6, sx=12, bob=-4, thigh_F=7, cape=-13, head=-3)),
             (0.80, km(SW, hand=(202, 120), ang=-70, lean=3, sx=4, cape=-4)),
             (1.0, SW)],
    "cut3": [(0.0, SW),                                                               # finisher: up on the toes, both hands high, a leap in and down through the floor
             (0.08, km(SW, hand=(174, 72), ang=-168, rear=(168, 80), lean=-12, sx=-8, bob=-6, flex_B=10, cape=9, head=-5)),
             (0.15, km(SW, hand=(170, 68), ang=-176, rear=(166, 76), lean=-13, sx=-9, bob=-7, flex_B=11, cape=10, head=-5)),
             (0.19, km(SW, hand=(236, 138), ang=30, rear=(218, 144), lean=18, sx=18, bob=6, thigh_F=15, flex_F=11, thigh_B=-9, cape=-17, head=6)),
             (0.25, km(SW, hand=(222, 168), ang=92, rear=(206, 162), lean=21, sx=19, bob=11, thigh_F=16, flex_F=16, flex_B=12, thigh_B=-9, cape=-21, head=7)),
             (0.62, km(SW, hand=(221, 169), ang=94, rear=(205, 163), lean=20, sx=19, bob=11, thigh_F=16, flex_F=16, flex_B=12, thigh_B=-9, cape=-22, head=7)),
             (0.85, km(SW, hand=(206, 150), ang=0, lean=6, sx=6, bob=2, cape=-7, head=2)),
             (1.0, SW)],
    "dash": [(0.0, km(SW, hand=(184, 118), ang=-100, lean=12, sx=4, bob=3, cape=-8)),     # running cut
             (0.10, km(SW, hand=(176, 96), ang=-140, lean=14, sx=6, bob=2, cape=-10, head=2)),
             (0.19, km(SW, hand=(242, 128), ang=0, lean=22, sx=18, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, cape=-20, head=6)),
             (0.32, km(SW, hand=(238, 144), ang=36, lean=22, sx=19, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, cape=-22, head=6)),
             (0.50, km(SW, hand=(232, 154), ang=56, lean=21, sx=19, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, cape=-22, head=6)),
             (1.0, SW)],
    "special": [(0.0, km(SW, hand=(146, 118), ang=180, lean=-8, sx=-4, flex_B=8, cape=8)),   # spin: the blade goes once round, over the top
                (0.08, km(SW, hand=(158, 92), ang=225, lean=-6, sx=-2, bob=-1, cape=6, head=-2)),
                (0.15, km(SW, hand=(180, 62), ang=270, lean=-2, bob=-2, cape=2, head=-3)),
                (0.23, km(SW, hand=(206, 74), ang=315, lean=5, sx=4, bob=-1, cape=-6)),
                (0.30, km(SW, hand=(222, 104), ang=360, lean=12, sx=8, thigh_F=8, cape=-12, head=3)),
                (0.38, km(SW, hand=(214, 130), ang=405, lean=10, sx=8, bob=4, thigh_F=6, flex_F=6, cape=-10, head=2)),
                (0.45, km(SW, hand=(196, 146), ang=450, lean=6, sx=6, bob=6, flex_F=10, flex_B=10, cape=-6)),
                (0.53, km(SW, hand=(170, 140), ang=495, lean=0, sx=4, bob=5, flex_B=6, cape=4)),
                (0.60, km(SW, hand=(150, 124), ang=540, lean=-4, sx=2, bob=3, cape=10)),
                (0.80, km(SW, hand=(180, 140), ang=600, lean=-2, cape=4)),
                (1.0, km(SW, ang=680))],
}

HM = km(READY, hand=(200, 146), ang=-70, gap=30, drop=0)
HAMMER_MOVES = {
    "slam": [(0.0, HM),                                                               # a dip, a long lift, a hang at the top, then down hard
             (0.08, km(HM, hand=(194, 152), ang=-60, bob=4, flex_F=6, flex_B=6)),
             (0.30, km(HM, hand=(172, 72), ang=-150, lean=-12, sx=-8, bob=-2, flex_B=8, cape=8, head=-4)),
             (0.50, km(HM, hand=(170, 64), ang=-165, lean=-14, sx=-9, bob=-3, flex_B=9, cape=9, head=-5)),
             (0.56, km(HM, hand=(206, 82), ang=-90, lean=2, sx=2, bob=0, cape=0, head=-1)),
             (0.62, km(HM, hand=(238, 164), ang=27, lean=22, sx=14, bob=12, thigh_F=14, flex_F=20, flex_B=16, cape=-16, head=6)),
             (0.68, km(HM, hand=(237, 160), ang=24, lean=21, sx=14, bob=10, thigh_F=14, flex_F=18, flex_B=14, cape=-18, head=6)),
             (0.82, km(HM, hand=(236, 166), ang=28, lean=21, sx=14, bob=11, thigh_F=14, flex_F=18, flex_B=14, cape=-19, head=6)),
             (1.0, HM)],
    "swing": [(0.0, HM),                                                              # wound back low behind him, then round and through
              (0.12, km(HM, hand=(180, 138), ang=-120, lean=-6, sx=-4, bob=3, flex_B=8, cape=5, head=-2)),
              (0.32, km(HM, hand=(164, 124), ang=-200, lean=-13, sx=-10, bob=4, flex_B=12, thigh_F=-6, cape=10, head=-4)),
              (0.48, km(HM, hand=(168, 128), ang=-208, lean=-14, sx=-11, bob=4, flex_B=13, thigh_F=-7, cape=11, head=-5)),
              (0.56, km(HM, hand=(206, 150), ang=-280, lean=6, sx=4, bob=6, flex_F=8, cape=0)),
              (0.62, km(HM, hand=(240, 152), ang=-345, lean=20, sx=16, bob=8, thigh_F=14, flex_F=14, thigh_B=-8, cape=-16, head=5)),
              (0.70, km(HM, hand=(236, 158), ang=-335, lean=21, sx=16, bob=9, thigh_F=14, flex_F=15, thigh_B=-8, cape=-19, head=6)),
              (0.84, km(HM, hand=(228, 160), ang=-332, lean=18, sx=14, bob=8, thigh_F=12, flex_F=13, cape=-17, head=5)),
              (1.0, km(HM, ang=-430))],
    "quake": [(0.0, HM),                                                              # finisher: a jump, the maul right over his back, the floor split
              (0.10, km(HM, hand=(192, 150), ang=-80, bob=8, flex_F=14, flex_B=14, lean=4, cape=-2)),
              (0.30, km(HM, hand=(168, 58), ang=-170, lean=-14, sx=-8, bob=-12, flex_B=12, flex_F=8, cape=10, head=-5)),
              (0.50, km(HM, hand=(164, 56), ang=-195, lean=-16, sx=-9, bob=-14, flex_B=14, flex_F=10, cape=12, head=-6)),
              (0.56, km(HM, hand=(202, 74), ang=-100, lean=4, sx=2, bob=-6, cape=0)),
              (0.62, km(HM, hand=(238, 166), ang=28, lean=24, sx=15, bob=14, thigh_F=16, flex_F=22, flex_B=18, cape=-18, head=7)),
              (0.70, km(HM, hand=(237, 162), ang=25, lean=23, sx=15, bob=12, thigh_F=16, flex_F=20, flex_B=16, cape=-21, head=7)),
              (0.86, km(HM, hand=(236, 168), ang=29, lean=22, sx=15, bob=13, thigh_F=16, flex_F=21, flex_B=17, cape=-22, head=7)),
              (1.0, HM)],
    "dash": [(0.0, km(HM, hand=(182, 90), ang=-125, lean=8, sx=2, cape=-6)),
             (0.18, km(HM, hand=(176, 76), ang=-150, lean=10, sx=6, bob=-2, cape=-10, head=2)),
             (0.30, km(HM, hand=(240, 164), ang=26, lean=22, sx=18, bob=8, thigh_F=16, flex_F=14, thigh_B=-10, cape=-20, head=6)),
             (0.38, km(HM, hand=(239, 160), ang=23, lean=22, sx=18, bob=7, thigh_F=16, flex_F=14, thigh_B=-10, cape=-21, head=6)),
             (0.58, km(HM, hand=(238, 166), ang=27, lean=22, sx=18, bob=8, thigh_F=16, flex_F=14, thigh_B=-10, cape=-22, head=6)),
             (1.0, HM)],
    "special": [(0.0, km(HM, hand=(172, 60), ang=-160, lean=-10, sx=-6, bob=-12, flex_B=12, flex_F=8, cape=10, head=-5)),   # leap and slam
                (0.20, km(HM, hand=(166, 54), ang=-185, lean=-13, sx=-7, bob=-16, flex_B=14, flex_F=10, cape=12, head=-6)),
                (0.28, km(HM, hand=(204, 76), ang=-95, lean=4, sx=4, bob=-8, cape=0)),
                (0.35, km(HM, hand=(238, 166), ang=28, lean=24, sx=14, bob=12, thigh_F=16, flex_F=20, flex_B=16, cape=-18, head=6)),
                (0.42, km(HM, hand=(237, 162), ang=25, lean=23, sx=14, bob=10, thigh_F=16, flex_F=18, flex_B=14, cape=-20, head=6)),
                (0.72, km(HM, hand=(236, 168), ang=29, lean=22, sx=14, bob=12, thigh_F=16, flex_F=20, flex_B=16, cape=-21, head=6)),
                (1.0, HM)],
}

DG = km(READY, hand=(204, 140), ang=-20, rear=(188, 146), rang=-30)
DAGGER_MOVES = {
    "stab1": [(0.0, DG),                                                              # jab: cocked back, then snapped out
              (0.06, km(DG, hand=(180, 134), ang=-14, lean=-5, sx=-4, flex_B=6, cape=4)),
              (0.14, km(DG, hand=(178, 134), ang=-16, lean=-6, sx=-5, flex_B=7, cape=5, head=-1)),
              (0.18, km(DG, hand=(244, 128), ang=0, lean=11, sx=10, thigh_F=9, cape=-9, head=2)),
              (0.24, km(DG, hand=(246, 130), ang=4, lean=12, sx=11, thigh_F=9, cape=-12, head=2)),
              (0.50, km(DG, hand=(245, 130), ang=4, lean=12, sx=11, thigh_F=9, cape=-12, head=2)),
              (0.78, km(DG, hand=(214, 138), ang=-12, lean=4, sx=3, cape=-4)),
              (1.0, DG)],
    "stab2": [(0.0, DG),                                                              # off-hand cut: the second blade high behind, ripped down and across
              (0.06, km(DG, hand=(194, 150), rear=(172, 104), rang=-120, lean=-5, sx=-3, cape=4)),
              (0.14, km(DG, hand=(194, 150), rear=(170, 100), rang=-126, lean=-6, sx=-4, cape=5, head=-1)),
              (0.18, km(DG, hand=(190, 152), rear=(236, 142), rang=30, lean=11, sx=9, thigh_F=8, cape=-9)),
              (0.24, km(DG, hand=(190, 152), rear=(220, 164), rang=78, lean=12, sx=10, thigh_F=9, bob=2, cape=-12)),
              (0.50, km(DG, hand=(190, 152), rear=(219, 165), rang=80, lean=12, sx=10, thigh_F=9, bob=2, cape=-12)),
              (0.78, km(DG, hand=(198, 146), rear=(200, 154), rang=20, lean=5, sx=4, cape=-5)),
              (1.0, DG)],
    "stab3": [(0.0, DG),                                                              # finisher: both blades raised, crossed down hard
              (0.06, km(DG, hand=(182, 92), ang=-122, rear=(172, 96), rang=-132, lean=-7, sx=-5, bob=-3, flex_B=8, cape=7, head=-3)),
              (0.14, km(DG, hand=(180, 88), ang=-128, rear=(170, 92), rang=-138, lean=-8, sx=-6, bob=-4, flex_B=9, cape=8, head=-4)),
              (0.18, km(DG, hand=(238, 150), ang=40, rear=(232, 138), rang=20, lean=15, sx=13, bob=4, thigh_F=11, flex_F=9, cape=-13, head=4)),
              (0.24, km(DG, hand=(232, 162), ang=62, rear=(226, 152), rang=42, lean=17, sx=14, bob=8, thigh_F=12, flex_F=13, flex_B=8, cape=-17, head=5)),
              (0.56, km(DG, hand=(231, 163), ang=64, rear=(225, 153), rang=44, lean=16, sx=14, bob=8, thigh_F=12, flex_F=13, flex_B=8, cape=-18, head=5)),
              (0.82, km(DG, hand=(214, 148), ang=10, rear=(200, 150), rang=0, lean=6, sx=6, bob=2, cape=-6)),
              (1.0, DG)],
    "dash": [(0.0, km(DG, lean=12, sx=4, bob=3, cape=-8, hand=(196, 140), rear=(186, 146))),   # both blades driven in
             (0.09, km(DG, hand=(188, 134), ang=-10, rear=(180, 140), lean=14, sx=6, bob=3, cape=-10)),
             (0.18, km(DG, hand=(248, 132), ang=0, rear=(240, 140), rang=5, lean=22, sx=18, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, cape=-20, head=6)),
             (0.45, km(DG, hand=(248, 134), ang=2, rear=(240, 142), rang=6, lean=22, sx=19, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, cape=-22, head=6)),
             (0.70, km(DG, hand=(222, 138), ang=-10, lean=10, sx=8, cape=-10, head=2)),
             (1.0, DG)],
}
FL_OUT = dict(lean=12, sx=10, thigh_F=8, cape=-10, head=2)
FL_BACK = dict(lean=6, sx=6, thigh_F=4, cape=-6, head=1)
DAGGER_MOVES["special"] = [(0.0, DG)]
for j, t in enumerate((0.10, 0.24, 0.38, 0.52, 0.66)):            # flurry: five stabs, hand after hand, each drawn back between
    out = km(DG, **FL_OUT, hand=(246, 128 + 5 * j), ang=2 * j) if j % 2 == 0 else km(DG, **FL_OUT, hand=(196, 146), rear=(240, 134 + 4 * j), rang=8)
    back = km(DG, **FL_BACK, hand=(206, 136), rear=(198, 146)) if j % 2 == 0 else km(DG, **FL_BACK, hand=(214, 140), rear=(194, 140), rang=-20)
    DAGGER_MOVES["special"] += [(t, out), (t + 0.07, back)]
DAGGER_MOVES["special"] += [(1.0, DG)]

CL = km(READY, hand=(206, 142), ang=-15, rear=(190, 148), rang=-20)
CLAW_MOVES = {
    "rake1": [(0.0, CL),                                                              # rake: claw high, torn down through
              (0.07, km(CL, hand=(186, 84), ang=-72, lean=-6, sx=-4, flex_B=5, cape=5, head=-2)),
              (0.16, km(CL, hand=(184, 80), ang=-78, lean=-7, sx=-5, flex_B=6, cape=6, head=-3)),
              (0.20, km(CL, hand=(238, 140), ang=30, lean=13, sx=11, thigh_F=9, cape=-11, head=3)),
              (0.26, km(CL, hand=(226, 166), ang=66, lean=14, sx=12, bob=3, thigh_F=10, flex_F=6, cape=-14, head=3)),
              (0.52, km(CL, hand=(225, 167), ang=68, lean=14, sx=12, bob=3, thigh_F=10, flex_F=6, cape=-14, head=3)),
              (0.80, km(CL, hand=(210, 148), ang=5, lean=5, sx=4, cape=-5)),
              (1.0, CL)],
    "rake2": [(0.0, CL),                                                              # off-hand rake
              (0.07, km(CL, hand=(198, 150), rear=(180, 88), rang=-70, lean=-5, sx=-4, cape=5)),
              (0.16, km(CL, hand=(198, 150), rear=(178, 84), rang=-76, lean=-6, sx=-5, cape=6, head=-1)),
              (0.20, km(CL, hand=(198, 152), rear=(234, 146), rang=35, lean=13, sx=11, thigh_F=9, cape=-11, head=3)),
              (0.26, km(CL, hand=(198, 152), rear=(218, 168), rang=74, lean=14, sx=12, bob=3, thigh_F=10, cape=-14, head=3)),
              (0.52, km(CL, hand=(198, 152), rear=(217, 169), rang=76, lean=14, sx=12, bob=3, thigh_F=10, cape=-14, head=3)),
              (0.80, km(CL, hand=(202, 146), rear=(196, 154), rang=10, lean=5, sx=4, cape=-5)),
              (1.0, CL)],
    "rake3": [(0.0, CL),                                                              # finisher: both claws over the top, a hop in, down through
              (0.07, km(CL, hand=(186, 78), ang=-98, rear=(176, 82), rang=-108, lean=-9, sx=-6, bob=-4, flex_B=10, cape=8, head=-4)),
              (0.16, km(CL, hand=(184, 74), ang=-104, rear=(174, 78), rang=-114, lean=-10, sx=-7, bob=-5, flex_B=11, cape=9, head=-5)),
              (0.20, km(CL, hand=(242, 150), ang=45, rear=(234, 156), rang=55, lean=17, sx=15, bob=5, thigh_F=13, flex_F=10, thigh_B=-6, cape=-16, head=5)),
              (0.26, km(CL, hand=(231, 170), ang=72, rear=(223, 172), rang=82, lean=19, sx=16, bob=10, thigh_F=14, flex_F=15, flex_B=10, thigh_B=-7, cape=-20, head=6)),
              (0.58, km(CL, hand=(230, 171), ang=74, rear=(222, 173), rang=84, lean=18, sx=16, bob=10, thigh_F=14, flex_F=15, flex_B=10, thigh_B=-7, cape=-21, head=6)),
              (0.84, km(CL, hand=(212, 150), ang=10, rear=(198, 154), rang=0, lean=6, sx=6, bob=2, cape=-7)),
              (1.0, CL)],
    "dash": [(0.0, km(CL, hand=(190, 130), rear=(182, 136), lean=12, sx=4, bob=3, cape=-8)),
             (0.10, km(CL, hand=(182, 120), ang=-30, rear=(176, 128), rang=-35, lean=14, sx=6, bob=2, cape=-10)),
             (0.20, km(CL, hand=(250, 130), ang=5, rear=(242, 140), rang=12, lean=22, sx=18, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, cape=-20, head=6)),
             (0.45, km(CL, hand=(248, 134), ang=10, rear=(240, 144), rang=16, lean=22, sx=19, bob=6, thigh_F=16, flex_F=10, thigh_B=-12, cape=-22, head=6)),
             (0.70, km(CL, hand=(222, 140), ang=0, rear=(210, 146), lean=10, sx=8, cape=-10, head=2)),
             (1.0, CL)],
    "special": [(0.0, km(CL, hand=(176, 132), rear=(168, 140), ang=-30, rang=-35, lean=-6, sx=-8, bob=8, flex_B=16, flex_F=12, cape=8, head=-3)),   # crouch, then pounce
                (0.12, km(CL, hand=(172, 128), rear=(164, 136), ang=-38, rang=-42, lean=-8, sx=-10, bob=10, flex_B=18, flex_F=14, cape=9, head=-4)),
                (0.25, km(CL, hand=(254, 126), ang=10, rear=(246, 134), rang=15, lean=26, sx=22, bob=-2, thigh_F=18, flex_F=10, thigh_B=-14, cape=-24, head=7)),
                (0.40, km(CL, hand=(252, 136), ang=26, rear=(244, 142), rang=32, lean=25, sx=22, bob=4, thigh_F=18, flex_F=12, thigh_B=-14, cape=-24, head=7)),
                (0.58, km(CL, hand=(248, 144), ang=40, rear=(240, 150), rang=46, lean=23, sx=22, bob=7, thigh_F=18, flex_F=14, thigh_B=-14, cape=-24, head=7)),
                (0.80, km(CL, hand=(220, 144), ang=0, rear=(206, 148), lean=10, sx=8, cape=-10, head=2)),
                (1.0, CL)],
}

# weapon -> (moves, output folder, {move: (frames, exact)})
RIGS = {
    "spear": (MOVES, OUT, {"hold": (1, False)}),
    "bow": (BOW_MOVES, os.path.join(ROOT, "art", "hero", "bow_rig"), {"draw": (6, True)}),
    "gun": (GUN_MOVES, os.path.join(ROOT, "art", "hero", "gun_rig"), {}),
    "sword": (SWORD_MOVES, os.path.join(ROOT, "art", "hero", "sword_rig"), {}),
    "hammer": (HAMMER_MOVES, os.path.join(ROOT, "art", "hero", "hammer_rig"), {}),
    "daggers": (DAGGER_MOVES, os.path.join(ROOT, "art", "hero", "daggers_rig"), {}),
    "claws": (CLAW_MOVES, os.path.join(ROOT, "art", "hero", "claws_rig"), {}),
}
# Body amplitude per weapon: the keys were posed in source px, but the hero draws at HERO_H / SHEET_H = 0.31 of that,
# so a 12 px step read as 4 px on screen. Body channels are scaled by this, the hands carried along with the torso.
# Per channel: the step and the crouch can grow a lot; the joints only a little (a cut-out limb past ~25 degrees tears).
_A = {"lean": 1.5, "sx": 2.6, "bob": 1.8, "thigh_B": 1.3, "flex_B": 1.3, "thigh_F": 1.4, "flex_F": 1.4, "head": 1.4, "cape": 1.6}
AMP = {w: _A for w in ("sword", "spear", "hammer", "claws")}
AMP["daggers"] = dict(_A, lean=1.1, sx=1.3)            # short blades: a long lunge would carry the tip past the stab's hit range
AMP["bow"] = AMP["gun"] = dict(_A, lean=1.0, sx=3.2)   # recoil steps back; no extra lean, the aim stays level
CAPE_LAG = 0.08            # the cape follows the body this much later
HEAD_LAG = 0.03            # and the head a touch later


def _slope(keys, i, key, c=None):
    """Tangent at key i (per unit time): 0 at the ends and wherever the value turns (an extreme stays put), else
    the harmonic mean of both sides (Fritsch-Carlson: monotone, never overshoots a key)."""
    if i == 0 or i == len(keys) - 1:
        return 0.0
    def v(j):
        x = keys[j][1][key]
        return x[c] if c is not None else x
    d0 = (v(i) - v(i - 1)) / max(keys[i][0] - keys[i - 1][0], 1e-6)
    d1 = (v(i + 1) - v(i)) / max(keys[i + 1][0] - keys[i][0], 1e-6)
    if d0 * d1 <= 0:
        return 0.0
    return 2 * d0 * d1 / (d0 + d1)


def sample(keys, t):
    t = min(max(t, 0.0), 1.0)
    for i, ((t0, a), (t1, b)) in enumerate(zip(keys, keys[1:])):
        if t <= t1:
            h = max(t1 - t0, 1e-6)
            u = (t - t0) / h
            h00, h10, h01, h11 = 2 * u**3 - 3 * u**2 + 1, u**3 - 2 * u**2 + u, -2 * u**3 + 3 * u**2, u**3 - u**2
            def herm(va, vb, key, c=None):
                return h00 * va + h10 * h * _slope(keys, i, key, c) + h01 * vb + h11 * h * _slope(keys, i + 1, key, c)
            out = {}
            for key in a:
                va, vb = a[key], b[key]
                out[key] = tuple(herm(x, y, key, c) for c, (x, y) in enumerate(zip(va, vb))) if isinstance(va, tuple) else herm(va, vb, key)
            return out
    return dict(keys[-1][1])


def frames(keys, n=N, exact=False):
    for i in range(n):
        # frame i is on screen for progress [i/n, (i+1)/n): sample its middle, so frame 2 shows the hit (0.21).
        # exact: frames are picked by a level (the bow's draw by charge), so frame i is that level exactly
        t = i / max(n - 1, 1) if exact else (i + 0.5) / n
        p = sample(keys, t)
        if not exact:
            p["cape"] = sample(keys, t - CAPE_LAG)["cape"]
            p["head"] = sample(keys, t - HEAD_LAG)["head"]
        yield i, p


def build(debug=False, weapons=None):
    im, under, parts, arm = load_parts()
    out = {}
    for w in weapons or RIGS:
        moves, folder, counts = RIGS[w]
        out[w] = build_one(im, under, parts, arm, moves, folder, counts)
    if debug:
        dump_parts(im, parts)
    return out


def amplify(p, a):
    """p with its body motion scaled by a; the hand targets ride on the torso (same place relative to it) and the
    weapon turns with the lean, so a bigger lunge carries the swing instead of tearing the arm off."""
    if not a:
        return p
    q = dict(p)
    for key, k in a.items():
        q[key] = p[key] * k
    old = T(p["sx"], p["bob"]) @ Rot(math.radians(p["lean"]), HIP)
    new = T(q["sx"], q["bob"]) @ Rot(math.radians(q["lean"]), HIP)
    M = new @ np.linalg.inv(old)
    for key in ("hand", "rear"):
        if key in q:
            q[key] = tuple(apply(M, q[key]))
    turn = q["lean"] - p["lean"]
    q["ang"] = p["ang"] + turn
    if "rang" in q:
        q["rang"] = p["rang"] + turn
    return q


def plant(img, hand, rear, bob, ground):
    """Feet back on the ground row (a crouch bends the knees instead of sinking him); a jump (bob < 0) lifts him."""
    a = np.asarray(img)[..., 3]
    rows = np.nonzero(a.max(1) > 100)[0]
    dy = int(round(ground + min(bob, 0.0) - rows[-1])) if rows.size else 0
    if dy:
        img = img.transform(img.size, Image.AFFINE, (1, 0, 0, 0, 1, -dy), Image.NEAREST)
        hand = [hand[0], round(hand[1] + dy, 1)]
        rear = [rear[0], round(rear[1] + dy, 1)]
    return img, hand, rear


def build_one(im, under, parts, arm, moves, folder, counts):
    """Writes <folder>/<move>_NN.png and hold.json: key -> [front hand, angle, rear hand, rear weapon angle] (canvas px, degrees)."""
    os.makedirs(folder, exist_ok=True)
    hold = {}
    a = AMP.get(os.path.basename(folder).replace("_rig", ""))
    ground = None
    if a:
        r = np.asarray(pose(im, under, parts, arm, READY)[0])[..., 3]
        ground = np.nonzero(r.max(1) > 100)[0][-1]
    for name, keys in moves.items():
        n, exact = counts.get(name, (N, False))
        for i, p in frames(keys, n, exact):
            p = amplify(p, a)
            img, hand, rear = pose(im, under, parts, arm, p)
            if ground is not None:
                img, hand, rear = plant(img, hand, rear, p["bob"], ground)
            key = f"{name}_{i:02d}"
            for tries in range(6):   # Windows: a scanner or the editor's importer can hold the file a moment (Errno 22)
                try:
                    img.save(os.path.join(folder, key + ".png"))
                    break
                except OSError:
                    if tries == 5:
                        raise
                    time.sleep(0.5)
            hold[key] = [hand, round(float(p["ang"]), 1), rear, round(float(p.get("rang", p["ang"])), 1)]
    json.dump(hold, open(os.path.join(folder, "hold.json"), "w"), indent=0)
    return hold


def dump_parts(im, parts):
    if True:
        cols = {"fore": (255, 80, 255), "upper": (255, 255, 80), "head": (80, 160, 255), "shin_F": (255, 80, 80), "shin_B": (80, 255, 80),
                "thigh_F": (255, 160, 80), "thigh_B": (160, 255, 80), "cape": (200, 40, 40), "torso": (90, 90, 110)}
        dbg = np.zeros(im.shape, np.uint8)
        for key, m in parts.items():
            if key in cols:
                dbg[m] = (*cols[key], 255)
        Image.fromarray(dbg).resize((im.shape[1] * 3, im.shape[0] * 3), Image.NEAREST).save(os.path.join(OUT, "_parts.png"))


if __name__ == "__main__":
    allh = build("--debug" in sys.argv)
    hold = allh["spear"]
    # self-check: every move starts and ends ready (one motion), and the thrust reaches its farthest at the hit
    t1 = [hold[f"thrust1_{i:02d}"][0][0] for i in range(N)]
    for m in ("thrust1", "thrust2", "sweep"):   # the combo moves leave and return to the one ready pose (frames sample mid-interval: a few px)
        for key in (f"{m}_00", f"{m}_{N - 1:02d}"):
            assert np.hypot(*np.subtract(hold[key][0], hold["thrust1_00"][0])) < 12, (key, hold[key][0])
    assert 0.12 <= (max(range(N), key=lambda i: t1[i]) + 0.5) / N <= 0.5, t1   # farthest around the hit, not in the recovery
    bow = allh["bow"]
    assert bow["draw_05"][2][0] < bow["draw_00"][2][0] - 10, "the bow's draw hand pulls back with the charge"
    gun = allh["gun"]
    assert gun["special_00"][1] < gun["shot_00"][1] < 0, "the burst kicks the muzzle up harder than a shot"
    for w, moves in (("sword", SWORD_MOVES), ("hammer", HAMMER_MOVES), ("daggers", DAGGER_MOVES), ("claws", CLAW_MOVES)):
        h = allh[w]
        first = next(iter(moves))
        for m in moves:   # every move settles back into the weapon's one ready stance
            assert np.hypot(*np.subtract(h[f"{m}_{N - 1:02d}"][0], h[f"{first}_{N - 1:02d}"][0])) < 10, (w, m)
    print("ok", sum(len(h) for h in allh.values()), "frames")
