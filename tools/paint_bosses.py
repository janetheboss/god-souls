"""Posed frames for the bosses of floors 2-5, in the Warden's style (tools/paint_gate_warden.py): forward-kinematics
figures painted flat, then rim light, shade, wear, a heavy ink outline and a glow under the hot parts.

  forge_titan   The Forge Titan: an obsidian smith-colossus, furnace grille in its chest, anvil helm, a forge hammer
  heart_tree    The Heart of the Thornwild: a walking blighted tree, root legs, thorn-claw branches, a burning heart
  storm_archon  The Storm Archon: a winged seraph in gold, crested helm and halo, a lightning spear
  god_king      The God-King: a robed tyrant in a gold mask, a crown of horns, a void-orb sceptre

Each boss gets the poses the game asks for (creature_art.gd boss_pose): idle, walk, cast_wind, cast, bash_wind, bash,
hurt, in a "sealed" set and a "broken" set for its later phases (wounds open, glow flares).
Writes art/bosses/<id>/<set>_<pose>_<i>.png and frames.json. The old sprites in art/enemies/ stay as they are.
Run: python tools/paint_bosses.py [id ...]
"""
import json, math, os, sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint_gate_warden import ang_pt, rot, limb, ellipse_pts, INK  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1560, 1200   # roomier than the Warden's canvas: long weapons thrust and raised stay inside
GROUND = 1160
HIP_X = 660


def ramp(a, b, n):
    return [tuple(int(a[k] + (b[k] - a[k]) * i / (n - 1)) for k in range(3)) for i in range(n)]


POSE = dict(lean=6, bob=0, hip_x=HIP_X, thigh_N=6, shin_N=-4, thigh_F=-10, shin_F=6, head=0, cape=0,
            ua_N=14, fa_N=-24, wpn=20, ua_F=-8, fa_F=-30, glow=0.0, hover=0)   # at rest the weapon points down and forward


def pose(**kw):
    p = dict(POSE)
    p.update(kw)
    return p


def s4(i, n=4, ph=0.0):
    return math.sin(i / n * 2 * math.pi + ph)


FRAMES = {
    "idle": [pose(bob=3 * s4(i), cape=6 * s4(i, ph=1), ua_N=14 + 3 * s4(i), ua_F=-8 - 3 * s4(i), head=2 * s4(i, ph=2), hover=6 * s4(i)) for i in range(4)],
    "walk": [pose(thigh_N=24 * math.sin(f), shin_N=-4 - 16 * max(0, -math.sin(f + 0.6)), thigh_F=-24 * math.sin(f), shin_F=-4 - 16 * max(0, math.sin(f + 0.6)),
                  bob=-5 * abs(math.cos(f)), lean=12, cape=-10 + 6 * math.sin(f * 2), ua_N=14 - 10 * math.sin(f), ua_F=-8 + 10 * math.sin(f), hover=4 * math.sin(f * 2))
             for f in [i / 6 * 2 * math.pi for i in range(6)]],
    # cast: the weapon raised high and the power gathered, then driven forward
    "cast_wind": [pose(lean=-2 * k, ua_N=14 - 150 * k, fa_N=-24 - 140 * k, wpn=-130 - 10 * k, ua_F=-8 - 90 * k, fa_F=-30 - 110 * k, bob=-6 * k, head=-10 * k, cape=8 * k, glow=k, hover=10 * k)
                  for k in (0.5, 1.0)],
    "cast": [pose(lean=16, ua_N=70, fa_N=84, wpn=96, ua_F=40, fa_F=70, thigh_N=20, shin_N=-14, thigh_F=-16, shin_F=6, bob=14, head=6, cape=-10, glow=1.0),
             pose(lean=12, ua_N=60, fa_N=70, wpn=86, ua_F=30, fa_F=50, thigh_N=16, shin_N=-10, thigh_F=-12, shin_F=6, bob=10, head=4, cape=-6, glow=0.6)],
    "bash_wind": [pose(lean=-4, thigh_N=20, shin_N=-30, thigh_F=-26, shin_F=-10, bob=12, ua_N=-40, fa_N=-90, wpn=-200, ua_F=30, fa_F=50, cape=12, glow=0.6)],
    "bash": [pose(lean=26, thigh_N=34, shin_N=-6, thigh_F=-30, shin_F=12, bob=4, ua_N=80, fa_N=90, wpn=100, ua_F=60, fa_F=80, cape=-26, head=6, glow=1.0)],
    "hurt": [pose(lean=-12, head=-16, ua_N=-14, fa_N=-70, wpn=-150, bob=4, cape=14, ua_F=-24, fa_F=-80)],
}


class Figure:
    """Shared drawing and finishing; a boss subclass fills PAL and draws itself in figure()."""
    PAL = {}           # name -> list of tones dark..light; "glow" is the hot palette
    HOVER = 0          # lifts the figure off the ground (fliers)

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

    def frame(self, p, thigh=150, shin=148, sh_y=-212):
        """Hip on the ground line (feet down), the lean transform and the shoulder/neck points."""
        def foot_y(ta, sa):
            return ang_pt(ang_pt((0, 0), thigh, ta), shin, sa)[1] + 26
        low = max(foot_y(p["thigh_N"], p["shin_N"]), foot_y(p["thigh_F"], p["shin_F"]))
        hy = GROUND - low + p["bob"] - self.HOVER - (p["hover"] if self.HOVER else 0)
        hip = (p["hip_x"], hy)
        T = lambda q: rot((hip[0] + q[0], hip[1] + q[1]), hip, p["lean"])
        return hip, T

    def arm(self, sh, ua, fa, l1=118, l2=110):
        el = ang_pt(sh, l1, ua)
        return el, ang_pt(el, l2, fa)

    def finish(self, glow):
        a = np.array(self.im)
        solid = a[..., 3] > 0
        edge = np.zeros_like(solid)
        edge[1:] = ~solid[:-1] | (np.abs(a[1:, :, :3].astype(int) - a[:-1, :, :3].astype(int)).sum(-1) > 60)
        up = ndi.binary_dilation(edge, structure=np.array([[0], [1], [1]], bool), iterations=3) & solid
        down = np.zeros_like(solid)
        down[:-1] = ~solid[1:]
        lift, drop = {}, {}
        for name, tones in self.PAL.items():
            if name == "glow":
                continue
            for i, c in enumerate(tones):
                lift[c] = tones[min(i + 2, len(tones) - 1)]
                drop[c] = tones[max(i - 1, 0)]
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
        g = self.PAL["glow"]
        hot = np.zeros((H, W, 4), np.uint8)
        flat = a[..., :3].reshape(-1, 3)
        em = np.zeros(H * W, bool)
        for c in g[2:]:
            em |= (flat == np.array(c, np.uint8)).all(1)
        hot[em.reshape(H, W)] = (*g[2], 255)
        halo = np.array(Image.fromarray(hot).filter(ImageFilter.GaussianBlur(16))).astype(float)
        halo[..., 3] *= 0.6 + 0.4 * glow
        base = Image.new("RGBA", (W, H))
        base.alpha_composite(Image.fromarray(halo.clip(0, 255).astype(np.uint8)))
        base.alpha_composite(img)
        return base


# --------------------------------------------------------------------------------------------------------------
class ForgeTitan(Figure):
    """Obsidian and bronze colossus; a furnace burns behind its chest grille; anvil helm; forge hammer."""
    ROCK = ramp((44, 38, 40), (190, 172, 160), 7)   # light enough to read in the dim rooms
    BRONZE = ramp((70, 40, 16), (230, 168, 84), 4)
    LEATHER = ramp((40, 22, 14), (118, 74, 44), 4)
    MAGMA = [(110, 26, 6), (190, 56, 10), (255, 112, 20), (255, 190, 70), (255, 244, 200)]
    PAL = {"rock": ROCK, "bronze": BRONZE, "leather": LEATHER, "glow": MAGMA}

    def leg(self, hip, ta, sa, far):
        knee = ang_pt(hip, 150, ta); ankle = ang_pt(knee, 148, sa)
        s = 1 if far else 2
        self.poly(limb(hip, knee, 52, 44), self.ROCK[s]); self.poly(limb(knee, ankle, 46, 40), self.ROCK[s])
        for f in (0.3, 0.7):   # bronze bands
            b = (knee[0] + (ankle[0] - knee[0]) * f, knee[1] + (ankle[1] - knee[1]) * f)
            self.poly(limb(ang_pt(b, -8, sa), ang_pt(b, 8, sa), 48, 48), self.BRONZE[s])
        self.poly(ellipse_pts(knee, 40, 34), self.BRONZE[s + 1])
        self.line([ang_pt(hip, 30, ta), ang_pt(knee, -20, ta)], self.MAGMA[2 + self.broken], 5)   # a magma vein
        foot = [(ankle[0] - 50, ankle[1] - 16), (ankle[0] + 40, ankle[1] - 20), (ankle[0] + 84, ankle[1] + 20), (ankle[0] - 56, ankle[1] + 26)]
        self.poly(foot, self.ROCK[s + 1])

    def hammer(self, hand, a):
        end = ang_pt(hand, 250, a); butt = ang_pt(hand, -70, a)
        self.poly(limb(butt, end, 12, 12), self.LEATHER[2])
        for f in (0.1, 0.4):
            b = ang_pt(butt, 320 * f, a)
            self.poly(limb(b, ang_pt(b, 14, a), 15, 15), self.BRONZE[2])
        head = [rot((end[0] + x, end[1] + y), end, -a) for x, y in [(-90, -50), (90, -50), (100, 50), (-100, 50)]]
        self.poly(head, self.ROCK[3])
        self.poly([rot((end[0] + x, end[1] + y), end, -a) for x, y in [(-90, -50), (90, -50), (84, -30), (-84, -30)]], self.ROCK[5])
        self.poly([rot((end[0] + x, end[1] + y), end, -a) for x, y in [(-104, -20), (104, -20), (104, 20), (-104, 20)]], self.BRONZE[2])
        self.disk(end, 18, self.MAGMA[3]); self.disk(end, 9, self.MAGMA[4])   # rune

    def figure(self, p):
        hip, T = self.frame(p)
        sh_N, sh_F = T((44, -220)), T((-56, -214))
        el_F, hd_F = self.arm(sh_F, p["ua_F"], p["fa_F"], 124, 112)
        self.leg((hip[0] - 28, hip[1]), p["thigh_F"], p["shin_F"], True)
        self.poly(limb(sh_F, el_F, 44, 40), self.ROCK[1]); self.poly(limb(el_F, hd_F, 40, 36), self.ROCK[1])
        self.poly(ellipse_pts(hd_F, 40, 36), self.ROCK[2]); self.disk(hd_F, 12, self.MAGMA[2])   # glowing knuckles
        # barrel chest, furnace grille, apron
        chest = [(-96, 0), (92, 0), (132, -110), (126, -200), (80, -250), (-80, -250), (-130, -200), (-124, -100)]
        self.poly([T(q) for q in chest], self.ROCK[2])
        self.poly([T(q) for q in [(-70, -210), (100, -206), (110, -150), (40, -120), (-80, -140)]], self.ROCK[3])
        gw = 46 if not self.broken else 62
        self.poly([T(q) for q in [(-gw, -190), (gw + 20, -190), (gw + 16, -110), (-gw + 4, -110)]], self.MAGMA[2 + self.broken])
        self.poly([T(q) for q in [(-gw + 12, -176), (gw + 8, -176), (gw + 6, -124), (-gw + 14, -124)]], self.MAGMA[3 + self.broken])
        if not self.broken:
            for x in range(-gw, gw + 20, 18):
                self.poly([T(q) for q in [(x, -192), (x + 7, -192), (x + 7, -108), (x, -108)]], self.ROCK[1])
        else:   # the grille burst open: torn bars
            for x in (-gw, gw + 12):
                self.poly([T(q) for q in [(x, -192), (x + 8, -192), (x + 30, -150), (x + 20, -146)]], self.ROCK[1])
        for c0, c1 in [((-110, -60), (-60, -20)), ((90, -70), (60, -10)), ((-100, -180), (-70, -150))]:   # cracks
            self.line([T(c0), T(c1)], self.MAGMA[2 + self.broken], 4 + 3 * self.broken)
        self.poly([T(q) for q in [(-84, -20), (84, -20), (96, 130), (-90, 130)]], self.LEATHER[2])   # apron
        self.poly([T(q) for q in [(-84, -20), (84, -20), (82, 0), (-82, 0)]], self.BRONZE[1])
        self.leg((hip[0] + 30, hip[1]), p["thigh_N"], p["shin_N"], False)
        self.poly([T(q) for q in [(-60, 0), (60, 0), (70, 120), (-62, 120)]], self.LEATHER[1])
        # head sunk between the shoulders: anvil helm, one slit eye
        hc = T((30, -290))
        P = lambda q: rot((hc[0] + q[0], hc[1] + q[1]), hc, p["head"] + p["lean"] * 0.5)
        self.poly([P(q) for q in [(-60, -40), (60, -40), (110, -56), (60, -20), (54, 40), (-54, 40), (-60, -20), (-96, -50)]], self.ROCK[3])
        self.poly([P(q) for q in [(-60, -40), (60, -40), (110, -56), (100, -64), (-96, -60)]], self.ROCK[5])
        self.poly([P(q) for q in [(-10, -6), (50, -6), (46, 8), (-8, 8)]], (0, 0, 0))
        self.poly([P(q) for q in [(-4, -2), (44, -2), (40, 4), (-2, 4)]], self.MAGMA[3 + self.broken])
        if self.broken:
            self.poly([P(q) for q in [(20, -6), (40, -40), (36, -10), (60, -30), (46, 0)]], self.MAGMA[3])
        # shoulders with chimney stacks
        for sh, s in ((sh_F, 2), (sh_N, 3)):
            self.poly(ellipse_pts(sh, 74, 58, 20, p["lean"] - 8), self.ROCK[s])
            self.poly(ellipse_pts(sh, 74, 18, 20, p["lean"] - 8), self.BRONZE[s - 1])
            top = rot((sh[0] - 20, sh[1] - 50), sh, p["lean"])
            self.poly([(top[0] - 16, top[1] + 20), (top[0] + 16, top[1] + 20), (top[0] + 14, top[1] - 50), (top[0] - 14, top[1] - 50)], self.ROCK[s - 1])
            self.disk((top[0], top[1] - 52), 12, self.MAGMA[2])
            for j in range(3):   # smoke
                self.disk((top[0] - 14 - j * 16, top[1] - 76 - j * 26), 16 + j * 5, self.ROCK[4 - (j > 1)])
        el_N, hd_N = self.arm(sh_N, p["ua_N"], p["fa_N"], 124, 112)
        self.hammer(hd_N, p["wpn"])
        self.poly(limb(sh_N, el_N, 46, 42), self.ROCK[3]); self.poly(limb(el_N, hd_N, 42, 38), self.ROCK[3])
        self.poly(ellipse_pts(el_N, 30, 30), self.BRONZE[2])
        self.poly(ellipse_pts(hd_N, 40, 36), self.ROCK[4]); self.disk(hd_N, 10, self.BRONZE[3])


# --------------------------------------------------------------------------------------------------------------
class HeartTree(Figure):
    """A blighted treant: root legs, a hollow trunk with a burning heart, thorn-claw branches, an antler crown."""
    BARK = ramp((50, 36, 28), (196, 160, 116), 7)
    MOSS = ramp((20, 40, 18), (96, 150, 60), 4)
    BLIGHT = [(60, 10, 60), (130, 30, 120), (196, 70, 230), (240, 150, 255), (255, 236, 255)]
    PAL = {"bark": BARK, "moss": MOSS, "glow": BLIGHT}

    def leg(self, hip, ta, sa, far):
        knee = ang_pt(hip, 150, ta); ankle = ang_pt(knee, 148, sa)
        s = 1 if far else 2
        self.poly(limb(hip, knee, 50, 40), self.BARK[s]); self.poly(limb(knee, ankle, 40, 30), self.BARK[s])
        self.line([ang_pt(hip, 20, ta), ang_pt(knee, 0, ta), ang_pt(ankle, -20, sa)], self.BARK[s - 1], 6)   # bark grain
        self.poly(ellipse_pts(knee, 40, 30), self.BARK[s + 1])
        for dx, ln in ((-60, 50), (10, 70), (70, 60)):   # root toes splayed on the ground
            self.poly([(ankle[0] - 20, ankle[1] - 10), (ankle[0] + 20, ankle[1] - 10), (ankle[0] + dx + 10, ankle[1] + 26), (ankle[0] + dx - 6, ankle[1] + 26)], self.BARK[s + 1])

    def branch(self, sh, el, hd, s):
        self.poly(limb(sh, el, 34, 26), self.BARK[s]); self.poly(limb(el, hd, 26, 16), self.BARK[s])
        self.line([ang_pt(el, 0, 0), (el[0] - 40, el[1] - 50)], self.BARK[s], 9)   # a side twig
        a = math.degrees(math.atan2(hd[0] - el[0], hd[1] - el[1]))
        for k in (-34, -12, 12, 34):   # thorn claws
            tip = ang_pt(hd, 74, a + k)
            self.poly([(hd[0] - 6, hd[1]), (hd[0] + 6, hd[1]), tip], self.BARK[s + 2])
        for k in range(3):
            t = ang_pt(sh, 40 + 30 * k, math.degrees(math.atan2(el[0] - sh[0], el[1] - sh[1])))
            self.poly([(t[0] - 6, t[1]), (t[0] + 6, t[1]), (t[0] + 2, t[1] - 22)], self.BARK[s + 2])

    def figure(self, p):
        hip, T = self.frame(p)
        sh_N, sh_F = T((40, -250)), T((-50, -244))
        el_F, hd_F = self.arm(sh_F, p["ua_F"], p["fa_F"], 130, 120)
        self.leg((hip[0] - 26, hip[1]), p["thigh_F"], p["shin_F"], True)
        self.branch(sh_F, el_F, hd_F, 1)
        # trunk, tall and twisted
        trunk = [(-80, 10), (80, 10), (100, -90), (90, -200), (110, -290), (-90, -290), (-100, -190), (-110, -80)]
        self.poly([T(q) for q in trunk], self.BARK[2])
        for x in (-60, -20, 30, 70):   # bark ridges
            self.line([T((x, 0)), T((x + 10, -140)), T((x - 6, -280))], self.BARK[1], 8)
        self.line([T((-40, -10)), T((-50, -120))], self.BARK[4], 4)
        # hollow and heart
        hr = 40 if not self.broken else 54
        self.poly([T(q) for q in ellipse_pts((6, -170), hr + 14, hr + 26)], (12, 8, 10))
        self.poly([T(q) for q in ellipse_pts((6, -170), hr - 6, hr)], self.BLIGHT[2])
        heart = [(6, -140), (-26, -176), (-20, -198), (-4, -200), (6, -186), (16, -200), (32, -198), (38, -176)]
        self.poly([T((q[0] * (1.2 if self.broken else 1), -170 + (q[1] + 170) * (1.2 if self.broken else 1))) for q in heart], self.BLIGHT[3 + self.broken])
        for v in ((-30, -150, -70, -110), (40, -150, 90, -120), (0, -130, 10, -60)):   # veins of blight out of the heart
            self.line([T(v[:2]), T(v[2:])], self.BLIGHT[2 + self.broken], 5 + 3 * self.broken)
        self.leg((hip[0] + 28, hip[1]), p["thigh_N"], p["shin_N"], False)
        # head: a bark mask, hollow glowing eyes, an antler crown of dead branches, moss
        hc = T((14, -330))
        P = lambda q: rot((hc[0] + q[0], hc[1] + q[1]), hc, p["head"] + p["lean"] * 0.5)
        self.poly([P(q) for q in [(-56, -50), (50, -54), (60, 20), (20, 70), (-20, 70), (-60, 20)]], self.BARK[3])
        for side in (-1, 1):
            base = P((side * 34, -48))
            for j, (ln, a) in enumerate(((120, side * 24 + 180), (80, side * 60 + 180), (60, side * 5 + 180))):
                tip = ang_pt(base, ln, a)
                self.line([base, tip], self.BARK[4], 12 - j * 2)
                self.line([ang_pt(base, ln * 0.6, a), ang_pt(ang_pt(base, ln * 0.6, a), 40, a + side * 40)], self.BARK[4], 6)
        for x in (-22, 22):
            self.disk(P((x, 0)), 14, (0, 0, 0)); self.disk(P((x, 0)), 8, self.BLIGHT[3 + self.broken])
        self.poly([P(q) for q in [(-20, 30), (20, 30), (10, 50), (-10, 50)]], (0, 0, 0))
        # moss hanging from the shoulders
        for sh in (sh_F, sh_N):
            for j in range(5):
                x = sh[0] - 50 + j * 24
                self.poly([(x, sh[1] - 10), (x + 14, sh[1] - 10), (x + 8 + 6 * math.sin(j + p["cape"] * 0.1), sh[1] + 60 + 20 * (j % 2))], self.MOSS[1 + j % 3])
        for sh, s in ((sh_F, 2), (sh_N, 3)):
            self.poly(ellipse_pts(sh, 60, 46, 16, p["lean"]), self.BARK[s])
            if self.broken:
                for j in range(3):
                    b = rot((sh[0] - 30 + 30 * j, sh[1] - 40), sh, p["lean"])
                    self.poly([(b[0] - 10, b[1] + 8), (b[0] + 10, b[1] + 8), (b[0] + 2, b[1] - 50)], self.BARK[5])
        el_N, hd_N = self.arm(sh_N, p["ua_N"], p["fa_N"], 130, 120)
        self.branch(sh_N, el_N, hd_N, 3)


# --------------------------------------------------------------------------------------------------------------
class StormArchon(Figure):
    """A seraph in gold and ivory over a storm-blue robe: great wings, crested helm, halo, lightning spear. Hovers."""
    GOLD = ramp((70, 52, 20), (255, 236, 170), 7)
    ROBE = ramp((16, 24, 56), (70, 104, 180), 4)
    FEATHER = ramp((120, 124, 140), (250, 250, 255), 4)
    STORM = [(20, 60, 120), (40, 120, 220), (90, 200, 255), (180, 240, 255), (250, 255, 255)]
    PAL = {"gold": GOLD, "robe": ROBE, "feather": FEATHER, "glow": STORM}
    HOVER = 34

    def wing(self, root, spread, s, torn):
        for j in range(7):   # long feathers fanned from straight up to straight back
            a = 194 + j * 14 + spread
            ln = 360 - abs(j - 2) * 30
            if torn and j in (2, 5):
                ln *= 0.55
            tip = ang_pt(root, ln, a)
            self.poly(limb(root, tip, 30, 6), self.FEATHER[s - (j % 2)])
        self.poly(ellipse_pts(root, 70, 46, 16, -30 + spread * 0.3), self.FEATHER[s])
        self.poly(ellipse_pts(root, 48, 20, 16, -30 + spread * 0.3), self.GOLD[3])

    def leg(self, hip, ta, sa, far):
        knee = ang_pt(hip, 150, ta); ankle = ang_pt(knee, 148, sa)
        s = 2 if far else 3
        self.poly(limb(hip, knee, 34, 28), self.ROBE[1]); self.poly(limb(knee, ankle, 28, 20), self.GOLD[s])
        self.poly(ellipse_pts(knee, 26, 22), self.GOLD[s + 1])
        self.poly([(ankle[0] - 20, ankle[1] - 10), (ankle[0] + 20, ankle[1] - 10), (ankle[0] + 56, ankle[1] + 26), (ankle[0] - 10, ankle[1] + 20)], self.GOLD[s + 1])   # pointed sabaton

    def spear(self, hand, a):
        end = ang_pt(hand, 330, a); butt = ang_pt(hand, -150, a)
        self.poly(limb(butt, end, 9, 9), self.GOLD[3])
        tip = ang_pt(end, 110, a)
        self.poly([rot((end[0] + x, end[1] + y), end, -a) for x, y in [(-24, 0), (24, 0)]] + [tip], self.STORM[3])
        self.poly([rot((end[0] + x, end[1] + y), end, -a) for x, y in [(-12, 10), (12, 10)]] + [ang_pt(end, 90, a)], self.STORM[4])
        self.poly(limb(ang_pt(end, -14, a), ang_pt(end, 6, a), 40, 40), self.GOLD[5])   # crossguard wings
        for k in range(3):   # lightning crackling along the shaft
            b = ang_pt(hand, 60 + 80 * k, a)
            self.line([b, (b[0] + 24, b[1] - 18), (b[0] + 8, b[1] - 30), (b[0] + 30, b[1] - 50)], self.STORM[3], 4)

    def figure(self, p):
        hip, T = self.frame(p)
        sh_N, sh_F = T((34, -230)), T((-40, -226))
        spread = 10 * math.sin(p["cape"] * 0.15) + 20 * p["glow"]
        self.wing(T((-50, -210)), spread - 10, 2, self.broken)
        self.wing(T((10, -214)), spread + 6, 3, self.broken)
        # halo behind the head
        hc = T((20, -300))
        ring = ellipse_pts(hc, 74, 74, 32)
        inner = ellipse_pts(hc, 60, 60, 32)
        if self.broken:
            self.poly(ring[:20] + inner[:20][::-1], self.GOLD[5])
        else:
            for i in range(32):
                self.poly([ring[i], ring[(i + 1) % 32], inner[(i + 1) % 32], inner[i]], self.GOLD[5])
        el_F, hd_F = self.arm(sh_F, p["ua_F"], p["fa_F"])
        self.leg((hip[0] - 20, hip[1]), p["thigh_F"], p["shin_F"], True)
        self.poly(limb(sh_F, el_F, 26, 22), self.GOLD[2]); self.poly(limb(el_F, hd_F, 22, 20), self.GOLD[2])
        self.disk(hd_F, 34, self.STORM[2]); self.disk(hd_F, 22, self.STORM[3 + self.broken])   # an orb of lightning
        # robe skirt and breastplate
        skirt = [(-60, -10), (60, -10), (100, 150), (60, 170), (20, 150), (-20, 172), (-60, 150), (-96, 160)]
        self.poly([T(q) for q in skirt], self.ROBE[2])
        self.poly([T(q) for q in [(-8, -10), (14, -10), (22, 160), (-4, 160)]], self.GOLD[4])
        chest = [(-60, 0), (60, 0), (84, -110), (80, -190), (48, -236), (-46, -236), (-80, -190), (-80, -100)]
        self.poly([T(q) for q in chest], self.GOLD[3])
        self.poly([T(q) for q in [(-50, -200), (70, -196), (74, -140), (10, -110), (-56, -130)]], self.GOLD[4])
        sun = T((10, -160))
        for i in range(10):   # sunburst on the breast
            a = i * 36
            self.poly([ang_pt(sun, 10, a - 12), ang_pt(sun, 40, a), ang_pt(sun, 10, a + 12)], self.GOLD[6])
        self.disk(sun, 14, self.STORM[3])
        self.poly([T(q) for q in [(-66, -10), (66, -10), (66, 10), (-66, 10)]], self.GOLD[2])
        self.leg((hip[0] + 22, hip[1]), p["thigh_N"], p["shin_N"], False)
        # helm: tall crest, faceless glowing visor
        P = lambda q: rot((hc[0] + q[0], hc[1] + q[1]), hc, p["head"] + p["lean"] * 0.5)
        self.poly([P(q) for q in [(-40, -50), (44, -50), (50, 20), (24, 56), (-24, 56), (-46, 20)]], self.GOLD[4])
        self.poly([P(q) for q in [(-20, -50), (14, -50), (40, -150), (10, -120), (-30, -160)]], self.FEATHER[3])   # crest
        self.poly([P(q) for q in [(-10, 0), (42, 0), (38, 14), (-8, 14)]], self.STORM[3 + self.broken])
        for sh, s in ((sh_F, 3), (sh_N, 4)):
            self.poly(ellipse_pts(sh, 54, 40, 16, p["lean"] - 8), self.GOLD[s])
            self.poly([rot((sh[0] + x, sh[1] + y), sh, p["lean"]) for x, y in [(-50, -20), (-70, -70), (-20, -30)]], self.FEATHER[3])
        el_N, hd_N = self.arm(sh_N, p["ua_N"], p["fa_N"])
        self.spear(hd_N, 168 if abs(p["wpn"]) < 40 else p["wpn"] + 40)   # at rest the spear stands upright
        self.poly(limb(sh_N, el_N, 28, 24), self.GOLD[4]); self.poly(limb(el_N, hd_N, 24, 22), self.GOLD[4])
        self.poly(ellipse_pts(hd_N, 24, 22), self.GOLD[5])


# --------------------------------------------------------------------------------------------------------------
class GodKing(Figure):
    """A robed tyrant: black and violet robes to the floor, gold mask and collar, a crown of horns, a void sceptre."""
    ROBE = ramp((34, 24, 46), (150, 116, 180), 7)
    GOLD = ramp((76, 52, 18), (252, 220, 130), 5)
    BONE = ramp((70, 60, 54), (220, 210, 196), 4)
    VOID = [(40, 6, 60), (100, 20, 150), (176, 60, 255), (230, 150, 255), (255, 240, 255)]
    PAL = {"robe": ROBE, "gold": GOLD, "bone": BONE, "glow": VOID}

    def sceptre(self, hand, a):
        end = ang_pt(hand, 300, a); butt = ang_pt(hand, -210, a)
        self.poly(limb(butt, end, 11, 11), self.ROBE[1])
        for f in (0.15, 0.55, 0.9):
            b = ang_pt(butt, 510 * f, a)
            self.poly(limb(b, ang_pt(b, 16, a), 16, 16), self.GOLD[3])
        top = ang_pt(end, 50, a)
        for side in (-1, 1):   # gold crescent cradling the orb
            self.poly([ang_pt(end, 0, a), ang_pt(end, 70, a + side * 60), ang_pt(end, 90, a + side * 30), ang_pt(end, 20, a)], self.GOLD[3])
        self.disk(top, 40, self.VOID[1]); self.disk(top, 30, self.VOID[2]); self.disk(top, 14, self.VOID[4])

    def figure(self, p):
        hip, T = self.frame(p)
        sh_N, sh_F = T((40, -240)), T((-50, -236))
        # cape of shadow, enormous
        cape = [T((-90, -250)), T((60, -250))]
        for i in range(10):
            f = i / 9
            cape.append((T((60, -250))[0] - 300 * f + p["cape"] * 2 * f, GROUND - 4 - 24 * (i % 2)))
        self.poly(cape, self.ROBE[1])
        # void halo behind the head
        hc = T((20, -320))
        for r, c in ((100, self.VOID[1]), (86, self.ROBE[0])):
            self.poly(ellipse_pts(hc, r, r, 36), c)
        for i in range(12):
            self.poly([ang_pt(hc, 86, i * 30 - 6), ang_pt(hc, 120 + 20 * (i % 2), i * 30), ang_pt(hc, 86, i * 30 + 6)], self.VOID[2])
        el_F, hd_F = self.arm(sh_F, p["ua_F"], p["fa_F"], 124, 112)
        self.poly(limb(sh_F, el_F, 36, 40), self.ROBE[2]); self.poly(limb(el_F, hd_F, 40, 30), self.ROBE[2])   # flared sleeve
        self.poly(ellipse_pts(hd_F, 20, 22), self.BONE[2])
        for j in range(3):   # void flame in the raised hand
            self.poly([(hd_F[0] - 20 + j * 20, hd_F[1] - 10), (hd_F[0] - 10 + j * 20, hd_F[1] - 10), (hd_F[0] - 14 + j * 20, hd_F[1] - 70 - 20 * (j == 1))], self.VOID[2 + (j == 1)])
        # robe to the floor (the legs only move its hem)
        sway = (p["thigh_N"] - p["thigh_F"]) * 0.8
        robe = [T((-70, -40)), T((70, -40)), (hip[0] + 130 + sway, GROUND), (hip[0] - 140 + sway * 0.5, GROUND)]
        self.poly(robe, self.ROBE[3])
        for x in (-70, -20, 30, 80):
            self.line([T((x * 0.6, -20)), (hip[0] + x * 1.6 + sway * 0.6, GROUND - 6)], self.ROBE[2], 8)
        self.poly([(hip[0] - 140 + sway * 0.5, GROUND - 24), (hip[0] + 130 + sway, GROUND - 24), (hip[0] + 130 + sway, GROUND), (hip[0] - 140 + sway * 0.5, GROUND)], self.GOLD[2])
        torso = [(-70, -30), (70, -30), (96, -140), (90, -220), (56, -260), (-56, -260), (-96, -220), (-100, -130)]
        self.poly([T(q) for q in torso], self.ROBE[4])
        self.poly([T(q) for q in [(-40, -230), (50, -230), (40, -120), (6, -90), (-34, -120)]], self.GOLD[3])
        self.disk(T((6, -170)), 18, self.VOID[2 + self.broken])
        self.poly([T(q) for q in [(-110, -250), (110, -250), (90, -210), (-90, -210)]], self.GOLD[2])   # collar
        # head: gold mask, three eye slits, crown of horns
        P = lambda q: rot((hc[0] + q[0], hc[1] + q[1]), hc, p["head"] + p["lean"] * 0.5)
        self.poly([P(q) for q in [(-44, -50), (44, -50), (50, 10), (24, 60), (-24, 60), (-50, 10)]], self.GOLD[3])
        self.poly([P(q) for q in [(-44, -50), (44, -50), (46, -30), (-46, -30)]], self.GOLD[4])
        for x, y in ((-18, -4), (18, -4), (0, -26)):
            self.poly([P(q) for q in [(x - 12, y), (x + 12, y), (x + 8, y + 6), (x - 8, y + 6)]], self.VOID[3 + self.broken])
        if self.broken:   # half the mask gone, the void behind
            self.poly([P(q) for q in [(0, -50), (44, -50), (50, 10), (24, 60), (6, 60), (14, 20), (-4, -10)]], self.VOID[1])
            self.disk(P((22, 0)), 10, self.VOID[4])
        for side in (-1, 1):
            for j, (ln, a) in enumerate(((150, side * 20 + 180), (110, side * 50 + 180))):
                base = P((side * (20 + 16 * j), -50))
                ln *= 1.25 if self.broken else 1.0
                mid = ang_pt(base, ln * 0.6, a)
                self.poly(limb(base, mid, 14, 9), self.BONE[2]); self.poly(limb(mid, ang_pt(mid, ln * 0.5, a + side * 30), 9, 2), self.BONE[3])
        for x in (-30, 0, 30):
            b = P((x, -50))
            self.poly([(b[0] - 9, b[1]), (b[0] + 9, b[1]), (b[0], b[1] - 34)], self.GOLD[4])
        for sh, s in ((sh_F, 4), (sh_N, 5)):
            self.poly(ellipse_pts(sh, 70, 50, 18, p["lean"] - 8), self.ROBE[s])
            self.poly(ellipse_pts(sh, 70, 16, 18, p["lean"] - 8), self.GOLD[2])
            for j in range(3):
                b = rot((sh[0] - 36 + 36 * j, sh[1] - 40), sh, p["lean"] - 8)
                self.poly([(b[0] - 10, b[1] + 8), (b[0] + 10, b[1] + 8), (b[0] + 2, b[1] - 40)], self.GOLD[3])
        el_N, hd_N = self.arm(sh_N, p["ua_N"], p["fa_N"], 124, 112)
        self.sceptre(hd_N, 172 if abs(p["wpn"]) < 40 else p["wpn"] + 10)   # at rest held upright, orb high
        self.poly(limb(sh_N, el_N, 38, 42), self.ROBE[5]); self.poly(limb(el_N, hd_N, 42, 30), self.ROBE[5])
        self.poly(ellipse_pts(hd_N, 22, 22), self.BONE[3])


BAD = []
BOSSES = {"forge_titan": ForgeTitan, "heart_tree": HeartTree, "storm_archon": StormArchon, "god_king": GodKing}


def paint(bid):
    cls = BOSSES[bid]
    out = os.path.join(ROOT, "art", "bosses", bid)
    os.makedirs(out, exist_ok=True)
    counts = {}
    for broken in (False, True):
        tag = "broken" if broken else "sealed"
        for name, poses in FRAMES.items():
            counts[name] = len(poses)
            for i, p in enumerate(poses):
                f = cls(broken)
                f.figure(p)
                img = f.finish(p["glow"] if not broken else min(1.0, p["glow"] + 0.5))
                a = np.array(img)[..., 3] > 128
                ys, xs = np.nonzero(a)
                ok = xs.min() > 0 and xs.max() < W - 1 and ys.min() > 0 and GROUND - 4 - cls.HOVER - 20 <= ys.max() < H   # inside, on (or just over) the ground
                if not ok:
                    BAD.append((bid, tag, name, i, int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())))
                img.resize((W // 2, H // 2), Image.LANCZOS).save(os.path.join(out, f"{tag}_{name}_{i}.png"))   # half size: drawn at ~0.36 on screen; a quarter of the memory and load time
    ys = np.nonzero(np.array(Image.open(os.path.join(out, "sealed_idle_0.png")))[..., 3] > 128)[0]
    # fig_h: the standing figure's height in canvas px; screen_h: its height in game (later floors' bosses loom larger)
    json.dump({"frames": counts, "size": [W // 2, H // 2], "ground": GROUND // 2, "anchor": [HIP_X // 2, GROUND // 2], "fig_h": int(GROUND // 2 - ys.min()), "screen_h": 285},
              open(os.path.join(out, "frames.json"), "w"), indent=1)
    return sum(counts.values()) * 2


if __name__ == "__main__":
    ids = sys.argv[1:] or list(BOSSES)
    n = sum(paint(b) for b in ids)
    for b in BAD:
        print("OUT OF CANVAS", b)
    assert not BAD
    print("ok", n, "frames for", ", ".join(ids))
