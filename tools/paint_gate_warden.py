"""Floor 1 boss, the Warden of the Sealed Gate, redesigned: a towering, hunched gaoler in dark iron with an ember glow.

Padlock helm with a burning keyhole visor, a portcullis tower-shield on the far arm with the gate's seal burning at its
centre, a giant key carried as a war-maul in the near hand, padlocked chains at the belt, tattered tabard and cape.
Phase two ("broken"): the seal is cracked open, the visor and seal flare, embers bleed through the bars.

One posable figure (forward kinematics on a few joints), painted as flat palette polygons, then a light rim on top
edges, a shade on bottom edges, a 1 px ink outline and a soft ember glow. Facing right, feet on the bottom line.
Writes art/bosses/gate_warden/<set>_<pose>_<i>.png (set = sealed | broken) and frames.json (pose -> frame count).
The old sprites (art/enemies/gate_warden_*.png) are left as they are.
Run: python tools/paint_gate_warden.py
"""
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "bosses", "gate_warden")
W, H = 1120, 940
GROUND = 920

INK = (10, 8, 12)
IRON = [(34, 35, 48), (52, 55, 72), (74, 78, 100), (100, 106, 132), (132, 139, 168), (168, 176, 204), (208, 214, 234)]   # light enough to read in the dim rooms
EMBER = [(110, 26, 8), (176, 52, 12), (236, 108, 30), (255, 186, 92), (255, 236, 196)]
CLOTH = [(44, 16, 20), (70, 24, 28), (100, 34, 36), (132, 48, 44)]
BRASS = [(70, 46, 22), (112, 76, 34), (158, 112, 52)]


def ang_pt(p, length, a):
    """From p, length along angle a (degrees from straight down, + toward the facing side)."""
    r = math.radians(a)
    return (p[0] + length * math.sin(r), p[1] + length * math.cos(r))


def rot(p, c, a):
    r = math.radians(a)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(r) - y * math.sin(r), c[1] + x * math.sin(r) + y * math.cos(r))


def limb(a, b, w0, w1):
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / n, dx / n
    return [(a[0] + nx * w0, a[1] + ny * w0), (b[0] + nx * w1, b[1] + ny * w1), (b[0] - nx * w1, b[1] - ny * w1), (a[0] - nx * w0, a[1] - ny * w0)]


def ellipse_pts(c, rx, ry, n=20, rot_a=0.0):
    return [rot((c[0] + rx * math.cos(2 * math.pi * i / n), c[1] + ry * math.sin(2 * math.pi * i / n)), c, rot_a) for i in range(n)]


POSE = dict(lean=8, bob=0, hip_x=520, thigh_N=6, shin_N=-4, thigh_F=-10, shin_F=6, head=0, cape=0, chain=0,
            ua_N=10, fa_N=-30, key=-150, ua_F=-6, fa_F=-50, sh_rot=0, shield_front=False, glow=0.0, crouch=0)


def pose(**kw):
    p = dict(POSE)
    p.update(kw)
    return p


class Painter:
    def __init__(self, broken):
        self.im = Image.new("RGBA", (W, H))
        self.d = ImageDraw.Draw(self.im)
        self.broken = broken

    def poly(self, pts, c):
        self.d.polygon([(float(x), float(y)) for x, y in pts], fill=(*c, 255))

    def line(self, pts, c, w):
        self.d.line([(float(x), float(y)) for x, y in pts], fill=(*c, 255), width=int(w), joint="curve")

    def disk(self, c, r, col):
        self.d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=(*col, 255))

    # --- parts -------------------------------------------------------------------------------------------------
    def leg(self, hip, ta, sa, far, lift=0.0):
        knee = ang_pt(hip, 150, ta)
        ankle = ang_pt(knee, 148, sa)
        s = 1 if far else 2
        self.poly(limb(hip, knee, 40, 34), IRON[s])
        self.poly(limb(hip, ang_pt(hip, 80, ta), 34, 28), IRON[s + 1])            # thigh plate
        self.poly(limb(knee, ankle, 34, 30), IRON[s])
        self.poly(limb(ang_pt(knee, 18, sa), ang_pt(knee, 110, sa), 26, 22), IRON[s + 1])   # greave
        self.poly(ellipse_pts(knee, 30, 26), IRON[s + 2])                        # knee cop
        self.disk(knee, 8, IRON[s + 3])
        toe = (ankle[0] + 66, ankle[1] + 18)
        self.poly([(ankle[0] - 36, ankle[1] - 10), (ankle[0] + 26, ankle[1] - 14), toe, (toe[0] - 6, toe[1] + 8), (ankle[0] - 40, ankle[1] + 26)], IRON[s + 1])
        return ankle

    def cape(self, top_l, top_r, sway, bottom):
        pts = [top_r, top_l]
        n = 9
        for i in range(n + 1):
            f = i / n
            x = top_l[0] - 70 - 40 * f + sway * (0.4 + f) - 30 * math.sin(f * 3)
            y = bottom - (22 if i % 2 else 0) - 14 * math.sin(i * 1.7)
            pts.append((x + 190 * f, y))
        self.poly(pts, CLOTH[1])
        for i in range(4):   # folds
            f = (i + 0.5) / 4
            a = (top_l[0] + (top_r[0] - top_l[0]) * f, top_l[1] + 20)
            self.line([a, (a[0] - 60 + 150 * f + sway * 0.8, bottom - 30)], CLOTH[0], 5)

    def key(self, hand, ka):
        """The great key: bow (ring) behind the hand, the shaft out along ka, the heavy toothed bit at the end."""
        back = ang_pt(hand, -46, ka)
        tip = ang_pt(hand, 300, ka)
        self.poly(limb(back, tip, 13, 13), IRON[3])
        self.line([ang_pt(hand, 20, ka), ang_pt(hand, 290, ka)], IRON[5], 4)            # lit edge
        for t in (60, 140, 220):                                                      # brass collars
            self.poly(limb(ang_pt(hand, t, ka), ang_pt(hand, t + 14, ka), 17, 17), BRASS[1])
        ring = ang_pt(hand, -78, ka)
        self.disk(ring, 44, IRON[3])
        self.disk(ring, 30, (0, 0, 0))
        self.d.ellipse([ring[0] - 30, ring[1] - 30, ring[0] + 30, ring[1] + 30], fill=(0, 0, 0, 0))
        self.disk(ring, 12, EMBER[2] if not self.broken else EMBER[3])                 # ember set in the bow
        # bit: a slab across the end of the shaft with teeth, ember slots
        side = ka + 90
        b0 = ang_pt(tip, -70, ka)
        pts = [ang_pt(b0, 0, 0), ang_pt(b0, 96, side), ang_pt(ang_pt(b0, 96, side), 74, ka), ang_pt(tip, 0, 0)]
        self.poly([b0, ang_pt(b0, 100, side), ang_pt(ang_pt(b0, 100, side), 84, ka), ang_pt(b0, 84, ka)], IRON[2])
        for j in range(3):                                                            # teeth notches
            n0 = ang_pt(ang_pt(b0, 30 + 24 * j, side), 66, ka)
            self.poly([n0, ang_pt(n0, 12, side), ang_pt(ang_pt(n0, 12, side), 20, ka), ang_pt(n0, 20, ka)], (0, 0, 0))
            self.d.polygon([(float(x), float(y)) for x, y in [n0, ang_pt(n0, 12, side), ang_pt(ang_pt(n0, 12, side), 20, ka), ang_pt(n0, 20, ka)]], fill=(0, 0, 0, 0))
        for j in range(2):
            s0 = ang_pt(ang_pt(b0, 26 + 36 * j, side), 18, ka)
            self.poly(limb(s0, ang_pt(s0, 34, ka), 5, 5), EMBER[2 + (1 if self.broken else 0)])
        self.poly(limb(ang_pt(b0, -8, ka), ang_pt(b0, 6, ka), 18, 18), BRASS[2])
        del pts

    def gauntlet(self, elbow, hand, s):
        self.poly(limb(elbow, hand, 30, 30), IRON[s])
        self.poly(limb(elbow, ang_pt(elbow, 50, math.degrees(math.atan2(hand[0] - elbow[0], hand[1] - elbow[1]))), 36, 32), IRON[s + 1])
        self.poly(ellipse_pts(hand, 30, 28), IRON[s + 1])
        self.disk(hand, 9, IRON[s + 3])

    def shield(self, c, r_a, front):
        """Portcullis tower-shield: arched iron frame, bars, the seal burning at the centre."""
        w, h = 116, 168
        out = [(-w, h), (-w, -h + 60)] + [(-w * math.cos(math.pi * i / 10), -h + 60 - 70 * math.sin(math.pi * i / 10)) for i in range(11)] + [(w, -h + 60), (w, h)]
        P = lambda p: rot((c[0] + p[0], c[1] + p[1]), c, r_a)
        s = 2 if front else 1
        self.poly([P(p) for p in out], IRON[s])
        inner = [(x * 0.84, y * 0.88 + 4) for x, y in out]
        self.poly([P(p) for p in inner], (0, 0, 0) if not self.broken else (40, 8, 4))
        ember = EMBER[1] if not self.broken else EMBER[2]
        for i in range(5):                                                            # glow between the bars
            x = -w * 0.7 + w * 1.4 * (i + 0.5) / 5
            self.poly([P((x - 6, -h + 40)), P((x + 6, -h + 40)), P((x + 6, h * 0.86)), P((x - 6, h * 0.86))], ember)
        for i in range(6):                                                            # vertical bars
            x = -w * 0.84 + w * 1.68 * i / 5
            self.poly(limb(P((x, -h + 10 if abs(x) < w * 0.5 else -h + 50)), P((x, h * 0.9)), 7, 7), IRON[s + 2])
        for y in (-h * 0.25, h * 0.25, h * 0.7):                                      # cross bars with rivets
            self.poly(limb(P((-w * 0.86, y)), P((w * 0.86, y)), 8, 8), IRON[s + 1])
            for i in range(6):
                self.disk(P((-w * 0.84 + w * 1.68 * i / 5, y)), 5, IRON[s + 3])
        for i in range(5):                                                            # spikes along the bottom
            x = -w + 2 * w * (i + 0.5) / 5
            self.poly([P((x - 12, h)), P((x + 12, h)), P((x, h + 30))], IRON[s + 1])
        sc = P((0, -h * 0.02))
        self.disk(sc, 50, BRASS[0])
        self.disk(sc, 42, EMBER[2] if not self.broken else EMBER[3])
        self.disk(sc, 28, EMBER[3] if not self.broken else EMBER[4])
        if not self.broken:                                                           # the seal: a barred circle
            self.poly(limb(P((-34, -h * 0.02)), P((34, -h * 0.02)), 6, 6), BRASS[1])
            self.poly(limb(P((0, -h * 0.02 - 34)), P((0, -h * 0.02 + 34)), 6, 6), BRASS[1])
            self.disk(sc, 9, BRASS[2])
        else:                                                                         # cracked open
            for a in (20, 110, 200, 290):
                self.line([sc, ang_pt(sc, 70, a + r_a)], EMBER[4], 5)

    def helm(self, c, tilt):
        P = lambda p: rot((c[0] + p[0], c[1] + p[1]), c, tilt)
        # shackle: a thick iron arch over the helm, like a padlock's
        arch_o = [(-58 * math.cos(math.pi * i / 12), -40 - 70 * math.sin(math.pi * i / 12)) for i in range(13)]
        arch_i = [(-36 * math.cos(math.pi * i / 12), -40 - 48 * math.sin(math.pi * i / 12)) for i in range(13)][::-1]
        self.poly([P(p) for p in arch_o + arch_i], IRON[3])
        body = [(-62, -46), (62, -46), (66, 30), (40, 64), (-40, 64), (-66, 30)]
        self.poly([P(p) for p in body], IRON[2])
        self.poly([P(p) for p in [(-50, -38), (54, -38), (56, -6), (-52, -6)]], IRON[3])          # brow plate
        for x in (-46, 0, 46):
            self.disk(P((x, -30)), 5, BRASS[1])
        vis = EMBER[3] if not self.broken else EMBER[4]
        self.poly([P(p) for p in [(14, 0), (34, 0), (30, 14), (40, 50), (8, 50), (18, 14)]], (0, 0, 0))   # keyhole visor
        self.disk(P((24, 6)), 12, (0, 0, 0))
        self.disk(P((24, 6)), 8, vis)
        self.poly([P(p) for p in [(20, 14), (28, 14), (32, 44), (16, 44)]], EMBER[2] if not self.broken else EMBER[3])
        if self.broken:                                                               # flame licking from the visor
            self.poly([P(p) for p in [(30, -4), (50, -30), (44, -2), (64, -18), (40, 10)]], EMBER[3])
        self.poly([P(p) for p in [(-66, 30), (66, 30), (60, 40), (-60, 40)]], BRASS[0])               # lip

    def chains(self, belt, swing):
        for k, (dx, ln) in enumerate(((-30, 7), (40, 5))):
            p = (belt[0] + dx, belt[1] + 10)
            for i in range(ln):
                a = swing * (0.5 + 0.1 * i) + (8 if k else -6)
                q = ang_pt(p, 16, a)
                self.poly(ellipse_pts(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2), 6 if i % 2 else 9, 9 if i % 2 else 6), IRON[4])
                p = q
            self.poly([(p[0] - 14, p[1]), (p[0] + 14, p[1]), (p[0] + 14, p[1] + 26), (p[0] - 14, p[1] + 26)], BRASS[1])   # padlock
            self.d.arc([p[0] - 10, p[1] - 14, p[0] + 10, p[1] + 6], 180, 360, fill=(*BRASS[1], 255), width=4)
            self.disk((p[0], p[1] + 12), 3, (0, 0, 0))

    # --- figure ------------------------------------------------------------------------------------------------
    def figure(self, p):
        lean = p["lean"]
        hip = (p["hip_x"], 0.0)
        # legs first, at a provisional hip height; then drop the whole figure so the lower foot meets the ground
        def foot_y(ta, sa):
            k = ang_pt((0, 0), 150, ta)
            return ang_pt(k, 148, sa)[1] + 26
        low = max(foot_y(p["thigh_N"], p["shin_N"]), foot_y(p["thigh_F"], p["shin_F"]))
        hy = GROUND - low + p["bob"]
        hip = (hip[0], hy)
        T = lambda q: rot((hip[0] + q[0], hip[1] + q[1]), hip, lean)
        sh_N, sh_F = T((34, -212)), T((-44, -206))
        neck = T((18, -236))
        # cape, far leg, far arm + shield (behind the body unless brought forward)
        self.cape(T((-80, -214)), T((40, -224)), p["cape"], GROUND - 34)
        self.leg((hip[0] - 22, hip[1]), p["thigh_F"], p["shin_F"], True)
        el_F = ang_pt(sh_F, 118, p["ua_F"])
        hd_F = ang_pt(el_F, 108, p["fa_F"])
        if not p["shield_front"]:
            self.gauntlet(el_F, hd_F, 1)
            self.shield(ang_pt(hd_F, 20, p["fa_F"] + 90), p["sh_rot"], False)
            self.poly(limb(sh_F, el_F, 32, 28), IRON[1])
        # torso: hunched cuirass, belt, tabard
        cuirass = [(-74, -6), (70, -6), (110, -120), (118, -186), (70, -238), (-60, -238), (-100, -190), (-96, -110)]
        self.poly([T(q) for q in cuirass], IRON[2])
        self.poly([T(q) for q in [(-60, -200), (96, -196), (104, -140), (40, -110), (-70, -130)]], IRON[3])   # chest plate
        for i in range(3):                                                            # plackart lames
            y = -100 + i * 28
            self.poly([T(q) for q in [(-70, y), (78 + i * 4, y - 4), (74, y + 18), (-70, y + 20)]], IRON[3 - (i % 2)])
        self.poly([T(q) for q in [(-80, -14), (76, -14), (78, 12), (-82, 12)]], CLOTH[2])                  # belt
        self.poly([T(q) for q in [(-16, -20), (22, -20), (22, 16), (-16, 16)]], BRASS[1])                   # buckle
        self.disk(T((3, -2)), 7, EMBER[2])
        tab = [(-50, 10), (60, 10), (70, 120), (52, 150), (36, 128), (18, 166), (0, 132), (-20, 160), (-36, 126), (-56, 140)]
        self.poly([T(q) for q in tab], CLOTH[2])
        self.poly([T(q) for q in [(-6, 14), (14, 14), (18, 118), (-4, 118)]], EMBER[0])                     # trim
        # near leg, chains
        self.leg((hip[0] + 24, hip[1]), p["thigh_N"], p["shin_N"], False)
        self.chains(T((0, 0)), p["chain"])
        # pauldrons, head
        self.poly(ellipse_pts(sh_F, 64, 52, 20, lean - 10), IRON[2])
        self.helm(T((26, -296)), p["head"] + lean * 0.5)
        if p["shield_front"]:
            self.poly(limb(sh_F, el_F, 32, 28), IRON[2])
            self.gauntlet(el_F, hd_F, 2)
            self.shield(ang_pt(hd_F, 30, p["fa_F"] - 90), p["sh_rot"], True)
        # near arm and the key (key first, the gauntlet closes over it)
        el_N = ang_pt(sh_N, 118, p["ua_N"])
        hd_N = ang_pt(el_N, 110, p["fa_N"])
        self.key(hd_N, p["key"])
        self.poly(limb(sh_N, el_N, 34, 30), IRON[3])
        self.gauntlet(el_N, hd_N, 3)
        pa = ellipse_pts(sh_N, 72, 58, 20, lean - 8)
        self.poly(pa, IRON[3])
        self.poly([rot((sh_N[0] + x, sh_N[1] + y), sh_N, lean - 8) for x, y in [(-60, -20), (60, -26), (66, -6), (-62, 0)]], IRON[4])
        for i in range(3):                                                            # spikes on the pauldron
            b = rot((sh_N[0] - 30 + 30 * i, sh_N[1] - 50), sh_N, lean - 8)
            self.poly([(b[0] - 10, b[1] + 8), (b[0] + 10, b[1] + 8), (b[0] + 2, b[1] - 34)], IRON[4])

    def finish(self, glow):
        a = np.array(self.im)
        solid = a[..., 3] > 0
        edge = np.zeros_like(solid)
        edge[1:] = ~solid[:-1] | (np.abs(a[1:, :, :3].astype(int) - a[:-1, :, :3].astype(int)).sum(-1) > 60)
        up = ndi.binary_dilation(edge, structure=np.array([[0], [1], [1]], bool), iterations=3) & solid
        down = np.zeros_like(solid)
        down[:-1] = ~solid[1:]
        lift = {c: IRON[min(i + 2, 6)] for i, c in enumerate(IRON)}
        lift.update({c: CLOTH[min(i + 1, 3)] for i, c in enumerate(CLOTH)})
        lift.update({c: BRASS[min(i + 1, 2)] for i, c in enumerate(BRASS)})
        drop = {c: IRON[max(i - 1, 0)] for i, c in enumerate(IRON)}
        drop.update({c: CLOTH[max(i - 1, 0)] for i, c in enumerate(CLOTH)})
        out = a.copy()
        for y, x in zip(*np.nonzero(solid & up)):
            out[y, x, :3] = lift.get(tuple(a[y, x, :3]), a[y, x, :3])
        for y, x in zip(*np.nonzero(solid & down & ~up)):
            out[y, x, :3] = drop.get(tuple(a[y, x, :3]), a[y, x, :3])
        rng = np.random.default_rng(7)
        wear = solid & ~up & (rng.random(solid.shape) < 0.05)
        for y, x in zip(*np.nonzero(wear)):
            out[y, x, :3] = drop.get(tuple(out[y, x, :3]), out[y, x, :3])
        ring = ndi.binary_dilation(solid, structure=np.ones((3, 3)), iterations=4) & ~solid
        out[ring] = (*INK, 255)
        img = Image.fromarray(out)
        # ember glow: the hot pixels, blurred, laid under the figure
        hot = np.zeros((H, W, 4), np.uint8)
        em = np.isin(a[..., :3].reshape(-1, 3).view([("", a.dtype)] * 3), np.array(EMBER[2:], np.uint8).view([("", np.uint8)] * 3)).reshape(H, W)
        hot[em] = (255, 120, 40, 255)
        halo = Image.fromarray(hot).filter(ImageFilter.GaussianBlur(14))
        ha = np.array(halo).astype(float)
        ha[..., 3] *= 0.55 + 0.45 * glow
        base = Image.new("RGBA", (W, H))
        base.alpha_composite(Image.fromarray(ha.clip(0, 255).astype(np.uint8)))
        base.alpha_composite(img)
        return base


IDLE = pose()
# pose name -> list of poses (frames)
FRAMES = {
    "idle": [pose(bob=2 * math.sin(i / 4 * 2 * math.pi), cape=6 * math.sin(i / 4 * 2 * math.pi + 1), chain=4 * math.sin(i / 4 * 2 * math.pi), ua_N=10 + 2 * math.sin(i / 4 * 2 * math.pi)) for i in range(4)],
    "walk": [pose(thigh_N=24 * math.sin(f), shin_N=-4 - 16 * max(0, -math.sin(f + 0.6)), thigh_F=-24 * math.sin(f), shin_F=-4 - 16 * max(0, math.sin(f + 0.6)),
                  bob=-5 * abs(math.cos(f)), lean=12, cape=-10 + 6 * math.sin(f * 2), chain=10 * math.sin(f), ua_N=10 - 8 * math.sin(f), ua_F=-6 + 8 * math.sin(f))
             for f in [i / 6 * 2 * math.pi for i in range(6)]],
    # gate slam: the key wound up overhead and back, then brought down on the ground ahead
    "slam_wind": [pose(lean=8 - 8 * k, ua_N=10 - 150 * k, fa_N=-30 - 130 * k, key=-150 + 40 * k, thigh_N=6 + 4 * k, thigh_F=-10 - 8 * k, shin_F=6 + 6 * k,
                       bob=-4 * k, cape=8 * k, head=-6 * k, glow=k) for k in (0.35, 0.7, 1.0)],
    "slam_hit": [pose(lean=26, ua_N=50, fa_N=35, key=25, thigh_N=30, shin_N=-18, thigh_F=-22, shin_F=10, bob=26, cape=-16, head=10, chain=14, glow=1.0),
                 pose(lean=24, ua_N=48, fa_N=34, key=26, thigh_N=28, shin_N=-16, thigh_F=-20, shin_F=10, bob=22, cape=-12, head=8, chain=-8, glow=0.7),
                 pose(lean=16, ua_N=40, fa_N=24, key=-20, thigh_N=16, shin_N=-8, thigh_F=-14, shin_F=8, bob=10, cape=-6, head=4, glow=0.3)],
    # shield bash: crouched behind the portcullis, then driven forward
    "bash_wind": [pose(lean=4, crouch=1, thigh_N=20, shin_N=-30, thigh_F=-26, shin_F=-10, bob=10, ua_F=40, fa_F=70, sh_rot=6, shield_front=True,
                       ua_N=-20, fa_N=-40, key=-170, cape=10, glow=0.6)],
    "bash": [pose(lean=24, thigh_N=34, shin_N=-6, thigh_F=-30, shin_F=12, bob=4, ua_F=70, fa_F=84, sh_rot=-4, shield_front=True,
                  ua_N=-30, fa_N=-50, key=-176, cape=-26, chain=-20, head=6, glow=1.0)],
    # cast: the key raised high, the seal blazes; then the key driven into the floor
    "cast_wind": [pose(lean=0, ua_N=-110 - 40 * k, fa_N=-140 - 20 * k, key=-100 + 6 * k, ua_F=20 * k, fa_F=10 * k, bob=-6 * k, head=-10 * k, cape=6 * k, glow=k)
                  for k in (0.5, 1.0)],
    "cast": [pose(lean=18, ua_N=40, fa_N=20, key=12, thigh_N=20, shin_N=-14, thigh_F=-16, shin_F=6, bob=18, head=6, cape=-8, chain=10, glow=1.0),
             pose(lean=16, ua_N=38, fa_N=18, key=12, thigh_N=18, shin_N=-12, thigh_F=-14, shin_F=6, bob=16, head=4, cape=-4, chain=-6, glow=0.6)],
    "hurt": [pose(lean=-10, head=-14, ua_N=-10, fa_N=-60, key=-140, bob=4, cape=12, chain=-12, ua_F=-20, fa_F=-70)],
}


def run():
    os.makedirs(OUT, exist_ok=True)
    counts = {}
    for broken in (False, True):
        tag = "broken" if broken else "sealed"
        for name, poses in FRAMES.items():
            counts[name] = len(poses)
            for i, p in enumerate(poses):
                pt = Painter(broken)
                pt.figure(p)
                img = pt.finish(p["glow"] if not broken else min(1.0, p["glow"] + 0.5))
                img.save(os.path.join(OUT, f"{tag}_{name}_{i}.png"))
    json.dump({"frames": counts, "size": [W, H], "ground": GROUND, "anchor": [POSE["hip_x"], GROUND]}, open(os.path.join(OUT, "frames.json"), "w"), indent=1)
    return counts


if __name__ == "__main__":
    c = run()
    # self-check: every frame painted, feet on the ground line, figure inside the canvas
    for tag in ("sealed", "broken"):
        for name, n in c.items():
            for i in range(n):
                a = np.array(Image.open(os.path.join(OUT, f"{tag}_{name}_{i}.png")))[..., 3] > 128
                ys, xs = np.nonzero(a)
                assert ys.max() >= GROUND - 4 and ys.max() < H, (tag, name, i, ys.max())
                assert xs.min() > 0 and xs.max() < W - 1 and ys.min() > 0, (tag, name, i, xs.min(), xs.max(), ys.min())
    print("ok", sum(c.values()) * 2, "frames")
