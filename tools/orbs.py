"""The mage's orbs, each a thing of its own after its picture (art/icons/relics) -> art/models/wr_<id>.glb. python tools/orbs.py [picture.png] [ids...]"""
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
sys.path.insert(0, "tools")
from solid import Room, cut, join, noise, picture, skin, unit, write
PI, TAU = np.pi, 2 * np.pi
GOLD = {"col": (1.0, .68, .24), "metal": .75, "rough": .3}; SILVER = {"col": (.78, .79, .83), "metal": .75, "rough": .3}; IRON = {"col": (.20, .19, .21), "metal": .6, "rough": .42}; DARK = {"col": (.10, .09, .10), "metal": .3, "rough": .35}
glow = lambda c, g, much, rough=.25: {"col": c, "metal": 0, "rough": rough, "glow": g, "much": much}
room = lambda y0=-.56, y1=.56, w=.56, h=.0195: Room((-w, y0, -w), (w, y1, w), h)
def on(a, b, r=1.0): return np.array([np.cos(b) * np.sin(a), np.sin(b), np.cos(b) * np.cos(a)]) * r      # a point of a ball: a round about, b up
def petal(R, root, tip, wide, thick, bend):          # a leaf from root to tip, broad in the middle
    root, tip, bend = np.array(root, float), np.array(tip, float), np.array(bend, float); way = unit(tip - root); side = unit(np.cross(way, bend)); up = np.cross(side, way); L = np.linalg.norm(tip - root)
    q = R.P - root; t = np.clip(q @ way / L, 0, 1); w = wide * np.sin(PI * np.clip(t, .02, 1) ** .72) ** .9 * (1 - t ** 5) + .004
    a = (q @ side) / w; b = (q @ up - .22 * L * t * t + .5 * wide * a * a * .6) / thick; c = np.maximum(np.abs(q @ way / L - .5) - .5, 0) * L / thick
    return ((np.sqrt(a * a + b * b + c * c) - 1) * thick * .6).astype(np.float32)

def cintamani():
    R = room(); core = R.ball((0, 0, 0), .33); ring, front = R.none(), R.none()
    for i in range(14): a = TAU * i / 14; d = np.array([np.sin(a), np.cos(a), 0]); ring = join(ring, petal(R, d * .28, d * (.54 if i % 2 else .47), .085, .022, (0, 0, 1)), .008)
    for s in (1, -1):
        for n, r, z, w in ((8, .30, .30, .085), (6, .20, .37, .07)):
            for i in range(n): a = TAU * (i + .5 * (n == 6)) / n; d = np.array([np.sin(a), np.cos(a), 0]); front = join(front, petal(R, d * .05 + (0, 0, .30 * s), d * r + np.array([0, 0, z * s]), w, .02, (0, 0, s)), .006)
    heart = join(R.ball((0, 0, .36), .085), R.ball((0, 0, -.36), .085)); band = R.ring((0, 0, 0), (0, 0, 1), .335, .02)
    return [("core", core, DARK), ("ring", ring, glow((1, .32, .05), (1, .20, .02), .9)), ("lotus", front, glow((1, .42, .10), (1, .24, .03), .55)), ("heart", heart, glow((1, .85, .5), (1, .72, .3), 2.2)), ("band", band, GOLD)]
def kanju():
    R = room(); core = R.ball((0, 0, 0), .40); wave, foam = R.none(), R.none()
    for s in (0, PI):
        t = np.linspace(0, 1, 40); path = [on(s + 2.6 * (q - .5) * 1.25, 1.15 * np.sin((q - .5) * PI), .405 + .02 * np.sin(q * PI)) for q in t]; wave = join(wave, R.tube(path, .02 + .085 * np.sin(t * PI) ** .8, .012), .02)
        for k, (a, b, r) in enumerate([(s + .75, .28, .11), (s - .45, -.42, .10), (s + 1.35, -.2, .075), (s + .1, .75, .07)]):
            u = np.linspace(0, 1, 26); c = [on(a + r * 3.1 * (1 - q) * np.cos(q * 9 + k), b + r * 3.1 * (1 - q) * np.sin(q * 9 + k), .425) for q in u]; foam = join(foam, R.tube(c, .022 * (1 - .55 * u), .008), .01)
    drops = R.none()
    for i in range(9): a = i * 2.4; drops = join(drops, R.ball(on(a, -.9 + i * .2, .46), .016 + .008 * (i % 3)))
    return [("water", core, glow((.10, .30, .55), (.07, .30, .60), .75, .08)), ("wave", wave, SILVER), ("foam", foam, {"col": (.85, .93, 1), "metal": .3, "rough": .25}), ("drops", drops, glow((.6, .9, 1), (.3, .7, 1), 1.2))]
def phanes():
    R = room(); r = np.sqrt((R.X / .36) ** 2 + (R.Z / .36) ** 2 + (np.where(R.Y > 0, R.Y / .50, R.Y / .42)) ** 2); egg = ((r - 1) * .36).astype(np.float32)
    n = np.abs(noise(R.P * 5.5) * 2 - 1); cracks = np.clip(1.6 - n * 9, 0, 1) * np.clip((.34 - R.Y) * 3, 0, 1); egg = egg + .045 * cracks; inner = ((r - 1) * .36 + .022).astype(np.float32)
    shell = lambda a, y: np.array([np.sin(a), 0, np.cos(a)]) * .37 * np.sqrt(max(1 - (y / (.50 if y > 0 else .42)) ** 2, 0.02)) + (0, y, 0)
    t = np.linspace(0, 1, 90); snake = R.tube([shell(q * TAU * 2.1, -.33 + .72 * q) for q in t], .018 + .034 * np.sin(np.clip(t * 1.1, 0, 1) * PI * .62) ** 1.2, .01)
    h = shell(TAU * 2.1, .39); d = unit(shell(TAU * 2.1 + .3, .40) - h); head = join(R.ball(h + d * .05, (.055, .042, .055)), R.tube([h + d * .05, h + d * .13], [.045, .02], .01), .02)
    fire = R.none()
    for i in range(16): a = TAU * i / 16; y = -.34 + .03 * (i % 2); fire = join(fire, petal(R, shell(a, y) * (1.0, 1, 1.0), shell(a + .22, y + (.34 if i % 3 == 0 else .22)) * np.array([1.18, 1, 1.18]), .06, .02, (np.sin(a), 0, np.cos(a))), .01)
    eyes = join(R.ball(h + d * .07 + (0, .035, 0) + np.cross(d, (0, 1, 0)) * .03, .012), R.ball(h + d * .07 + (0, .035, 0) - np.cross(d, (0, 1, 0)) * .03, .012))
    return [("egg", egg, {"col": (.15, .14, .16), "metal": .45, "rough": .3}), ("within", inner, glow((1, .5, .1), (1, .36, .05), 1.8)), ("snake", join(snake, head, .02), GOLD), ("fire", fire, glow((1, .55, .12), (1, .33, .04), .8)), ("eyes", eyes, glow((1, .2, .1), (1, .1, .05), 2.5))]
def mictlan():
    R = room(h=.0165); two = lambda x, y, z, r: join(R.ball((x, y, z), r), R.ball((-x, y, z), r))
    s = R.ball((0, .10, -.06), (.33, .33, .38)); s = join(s, R.ball((0, -.09, .13), (.215, .24, .20)), .07); s = join(s, two(.185, -.075, .17, (.075, .05, .10)), .05); s = join(s, two(.12, .125, .275, (.10, .035, .05)), .04)
    s = join(s, R.box((0, -.315, .125), (.135, .085, .125), .05), .05); s = join(s, two(.15, -.22, .02, (.04, .14, .07)), .04)
    s = cut(s, two(.112, .035, .32, (.082, .076, .15)), .02); s = cut(s, join(R.ball((.022, -.115, .335), (.028, .055, .09)), R.ball((-.022, -.115, .335), (.028, .055, .09)), .01), .012); s = cut(s, two(.35, -.03, .10, (.085, .12, .13)), .05)
    jaw = np.clip(1 - np.abs(R.Y + .245) / .085, 0, 1) * np.clip((R.Z - .12) * 12, 0, 1); s = s + (.030 * np.clip(np.abs(np.sin(R.X * PI / .052)) ** -.25 - 1.06, 0, 1) + .035 * np.exp(-((R.Y + .245) / .010) ** 2)) * np.where(jaw > 0, 1, 0)
    line = R.none()
    for b, r in ((.95, .0),): pass
    top = lambda a, b: (0, .10, -.06) + on(a, b) * np.array([.335, .335, .385])
    for a0 in (0, TAU / 3, 2 * TAU / 3): u = np.linspace(0, 1, 30); line = join(line, R.tube([top(a0 + .55 * np.sin(q * TAU), .75 + .35 * np.cos(q * TAU)) for q in u], .011))
    line = join(line, R.tube([top(a, .42 + .05 * np.sin(a * 8)) for a in np.linspace(.9, TAU - .9, 60)], .011))
    studs = R.ball(top(0, .80), (.05, .05, .04))
    for a, b, r in [(.42, .62, .026), (-.42, .62, .026), (0, 1.15, .028), (0, .52, .022), (.85, .45, .026), (-.85, .45, .026), (1.5, .2, .024), (-1.5, .2, .024), (2.3, .5, .03), (-2.3, .5, .03), (PI, .4, .04), (PI, .9, .03)]: studs = join(studs, R.ball(top(a, b), r))
    return [("skull", s, {"col": (.56, .59, .64), "metal": .65, "rough": .32}), ("line", line, GOLD), ("studs", studs, glow((.10, .75, .78), (.03, .55, .60), .8)), ("eyes", two(.112, .035, .265, .05), glow((.3, 1, 1), (.10, .9, 1), 2.6))]
def urania():
    R = room(-.60, .60, .60); sky = R.ball((0, .10, 0), .30); a = unit(np.array([.35, .9, .15])); gold = join(R.ring((0, .10, 0), (1, 0, .25), .385, .022), R.ring((0, .10, 0), a, .44, .034, 1.0), .01); stars = R.none()
    gold = np.maximum(gold, -9); gold = join(gold, R.tube([np.array([0, .10, 0]) + a * .29, np.array([0, .10, 0]) + a * .40], .016)); gold = join(gold, R.tube([np.array([0, .10, 0]) - a * .29, np.array([0, .10, 0]) - a * .40], .016))
    q = np.hypot(R.X, R.Z); y = R.Y; prof = np.interp(y, [-.56, -.52, -.485, -.44, -.40, -.36, -.33, -.29, -.26], [.20, .205, .17, .085, .045, .06, .045, .04, .06]); foot = np.maximum(q - prof, np.maximum(-.56 - y, y + .262)) * .7
    for i in range(8): b = TAU * i / 8; c = np.array([0, .10, 0]); n = on(.35, .25); u = unit(np.cross(n, (0, 1, 0))); w = np.cross(n, u); L = .62 if i % 2 == 0 else .40; stars = join(stars, R.tube([c + unit(n + (u * np.cos(b) + w * np.sin(b)) * L * k) * .303 for k in np.linspace(0, 1, 9)], np.linspace(.026, .004, 9)))
    dots = R.none(); g = np.random.default_rng(3)
    for i in range(26): dots = join(dots, R.ball(np.array([0, .10, 0]) + unit(g.normal(size=3)) * .30, g.uniform(.008, .016)))
    return [("sky", sky, glow((.06, .13, .34), (.02, .07, .24), .8, .12)), ("gold", gold, GOLD), ("foot", foot.astype(np.float32), {"col": (.62, .52, .40), "metal": .7, "rough": .35}), ("star", stars, glow((1, .75, .35), (1, .55, .15), .8)), ("dots", dots, glow((.9, .95, 1), (.6, .8, 1), 2.0))]
def eris():
    R = room(-.56, .60); a = np.arctan2(R.X, R.Z); q = np.hypot(R.X, R.Z); lob = 1 + .035 * np.cos(a * 5) * np.clip(-R.Y * 2 + .5, 0, 1); apple = (np.hypot(q / (.42 * lob), (R.Y + .05 - .13 * np.exp(-(q / .16) ** 2) * -1 * (R.Y > -.05)) / .40) - 1) * .36
    apple = cut(apple.astype(np.float32), R.ball((0, .40, 0), (.17, .13, .17)), .07); apple = cut(apple, R.ball((0, -.49, 0), (.12, .07, .12)), .05)
    veins = np.clip(1.5 - np.abs(noise(R.P * 6.0 + 3) * 2 - 1) * 10, 0, 1) * np.clip((.05 - R.Y) * 5, 0, 1); inner = apple + .018; body = apple + .036 * veins
    drip = .02 - .20 * np.abs(np.cos(a * 4)) ** 6 - .11 * np.abs(np.cos(a * 4 + PI / 2)) ** 5; cap = np.maximum(apple - .020, np.maximum(drip - R.Y, R.Y - .235)); cap = join(cap.astype(np.float32), R.tube([(np.sin(b) * .425, .03 + .018 * np.sin(b * 8), np.cos(b) * .425) for b in np.linspace(0, TAU, 60)], .017), .02)
    for i in range(8): b = TAU * (i + .5) / 8; d = np.array([np.sin(b), 0, np.cos(b)]); cap = join(cap, R.tube([d * .40 + (0, .10, 0), d * .475 + (0, .17, 0)], [.03, .004]), .015)
    stem = R.tube([(0, .22, 0), (.01, .36, 0), (.05, .46, .01)], [.028, .022, .03], .01); leaf = R.tube([(.04, .43, .01), (.16, .52, .04), (.30, .50, .08), (.41, .40, .10)], [.018, .022, .018, .004], .01)
    for x, y, z in ((.12, .50, .03), (.21, .525, .055), (.30, .50, .08), (.36, .455, .09)): leaf = join(leaf, R.tube([(x, y, z), (x + .025, y + .06, z)], [.015, .003]), .01)
    return [("apple", body, {"col": (1.0, .62, .12), "metal": .55, "rough": .28, "glow": (.55, .24, .02), "much": .5}), ("within", inner, glow((1, .75, .2), (1, .50, .06), 1.5)), ("thorns", cap, {"col": (.14, .10, .17), "metal": .6, "rough": .35}), ("stem", join(stem, leaf), IRON)]
def lapis():
    R = room(-.60, .60, .60); ball_ = R.ball((0, 0, 0), .345); rim = join(R.ring((0, 0, 0), (0, 0, 1), .40, .045), R.ring((0, 0, 0), (0, 0, 1), .40, .06, .35)); cross = R.none(); studs = R.none()
    for i in range(8): b = TAU * i / 8; d = np.array([np.sin(b), np.cos(b), 0]); L = .585 if i % 2 == 0 else .52; rim = join(rim, R.tube([d * .40, d * .45, d * L], [.045, .034, .004]), .02); studs = join(studs, R.ball(d * .40 + (0, 0, .045), .018)); studs = join(studs, R.ball(d * .40 - (0, 0, .045), .018))
    for s in (1, -1):
        cross = join(cross, R.ring((0, 0, .295 * s), (0, 0, 1), .195, .017), .01)
        for i in range(4): b = TAU * i / 4; d = np.array([np.sin(b), np.cos(b), 0]); cross = join(cross, R.tube([unit(d * k + (0, 0, s * (1 - k) + .001 * s)) * .355 for k in np.linspace(.06, 1, 10)], np.linspace(.030, .016, 10)), .012)
        for i in range(8): b = TAU * (i + .5) / 8; d = np.array([np.sin(b), np.cos(b), 0]); cross = join(cross, R.tube([(0, 0, .36 * s), d * .115 + (0, 0, .345 * s)], [.03, .004]), .008)
    gem = join(R.ball((0, 0, .385), (.06, .06, .035)), R.ball((0, 0, -.385), (.06, .06, .035)))
    return [("stone", ball_, glow((.62, .03, .02), (.75, .03, .01), .9, .07)), ("rim", rim, {"col": (.60, .56, .50), "metal": .7, "rough": .36}), ("cross", cross, {"col": (.92, .78, .52), "metal": .75, "rough": .3}), ("studs", studs, GOLD), ("gem", gem, glow((1, .15, .1), (1, .06, .03), 2.4))]
def ryujin():
    R = room(-.58, .58); pearl = R.ball((0, .0, 0), .255); t = np.linspace(0, 1, 120); turn = lambda q: TAU * 2.35 * q + .4
    path = lambda q: np.array([np.sin(turn(q)), 0, np.cos(turn(q))]) * (.335 + .03 * np.sin(q * 11)) * np.sqrt(max(1 - ((q - .5) * 1.25) ** 2, .1)) + (0, -.40 + .80 * q, 0)
    r = lambda q: .014 + .062 * np.sin(min(q * 1.25, 1) * PI * .56) ** 1.1; body = R.tube([path(q) for q in t], [r(q) for q in t], .008); a = turn(0); scale = noise(R.P * 26); body = body + .008 * np.abs(scale * 2 - 1)
    fins = R.none()
    for q in np.linspace(.10, .95, 34): p = path(q); o = unit(p * (1, 0, 1)); w = unit(path(q + .01) - path(q - .01)); fins = join(fins, R.tube([p + (0, r(q) * .5, 0) + o * r(q) * .6, p + o * (r(q) + .05) + (0, r(q) + .02, 0) - w * .03], [.018, .003]))
    h = path(1.0); w = unit(path(1.0) - path(.97)); o = unit(h * (1, 0, 1)); up = np.array([0, 1.0, 0]); f = unit(w + o * .5 - up * .1); side = unit(np.cross(f, up)); head = R.ball(h + f * .03, .072); head = join(head, R.tube([h + f * .04, h + f * .13, h + f * .185], [.062, .046, .034], .02), .03); jaw = R.tube([h + f * .03 - up * .045, h + f * .15 - up * .075], [.034, .018], .01); head = join(head, jaw, .015)
    horn = R.none()
    for s in (1, -1):
        horn = join(horn, R.tube([h + side * .035 * s + up * .045, h - f * .07 + side * .07 * s + up * .11, h - f * .15 + side * .075 * s + up * .20], [.022, .016, .003], .006)); horn = join(horn, R.tube([h + side * .055 * s, h - f * .08 + side * .12 * s - up * .01], [.022, .003])); horn = join(horn, R.tube([h + f * .17 + side * .02 * s, h + f * .20 + side * .09 * s + up * .03, h + f * .13 + side * .15 * s + up * .05], [.008, .006, .002]))
    eyes = join(R.ball(h + f * .075 + side * .045 * 1 + up * .035, .015), R.ball(h + f * .075 - side * .045 + up * .035, .015))
    return [("pearl", pearl, glow((.95, .97, .93), (.45, .62, .52), .6, .12)), ("dragon", join(body, head, .02), {"col": (.05, .38, .22), "metal": .4, "rough": .32}), ("fins", fins, {"col": (.42, .85, .52), "metal": .3, "rough": .4, "glow": (.05, .3, .14), "much": .6}), ("horn", horn, GOLD), ("eyes", eyes, glow((1, .5, .1), (1, .35, .04), 2.6))]
def dawn():
    R = room(-.62, .62, .5); q = np.sqrt((R.X / .37) ** 2 + (R.Z / .37) ** 2 + (R.Y / .43) ** 2); glass = ((q - 1) * .37).astype(np.float32); cr = np.clip(1 - np.abs(noise(R.P * 4.6 + 5) * 2 - 1) * 12, 0, 1); heart = R.ball((0, 0, 0), .30); cage = R.none(); shell = lambda a, b, k=1.03: on(a, b) * np.array([.37, .43, .37]) * k
    for i in range(6): a = TAU * i / 6; cage = join(cage, R.tube([shell(a, b) for b in np.linspace(-1.45, 1.45, 24)], .02), .01)
    cage = join(cage, R.tube([shell(a, .02) for a in np.linspace(0, TAU, 60)], .034), .012); cage = join(cage, R.tube([shell(a, .14) for a in np.linspace(0, TAU, 60)], .012)); cage = join(cage, R.tube([shell(a, -.10) for a in np.linspace(0, TAU, 60)], .012))
    cage = join(cage, join(R.ball((0, .43, 0), (.10, .035, .10)), R.ball((0, .47, 0), (.05, .04, .05)), .02), .02); cage = join(cage, R.ring((0, .555, 0), (0, 0, 1), .038, .012)); cage = join(cage, R.tube([(0, -.40, 0), (0, -.47, 0), (0, -.60, 0)], [.07, .045, .004], .01), .02)
    stars = R.none()
    for i in range(3):
        a = TAU * i / 3; c = shell(a, .02, 1.12); n = on(a, 0); u = np.array([np.cos(a), 0, -np.sin(a)])
        for k in range(8): b = TAU * k / 8; L = (.17 if k % 4 == 2 else .115) if k % 2 == 0 else .06; stars = join(stars, R.tube([c, c + (u * np.cos(b) + np.array([0, 1, 0]) * np.sin(b)) * L - n * L * .22], [.024, .003]), .006)
    return [("glass", glass + .012 * cr, glow((1, .72, .42), (1, .50, .18), .85, .15)), ("heart", heart, glow((1, .9, .7), (1, .7, .35), 1.5)), ("cage", cage, IRON), ("stars", stars, {"col": (.66, .60, .55), "metal": .75, "rough": .28})]

ALL = {"w_orb_cintamani": cintamani, "w_orb_kanju": kanju, "w_orb_phanes": phanes, "w_orb_mictlan": mictlan, "w_orb_urania": urania, "w_orb_eris": eris, "w_orb_lapis": lapis, "w_orb_ryujin": ryujin, "g_star_weapon": dawn}
def make(i):
    made = ALL[i](); hold = {"w_orb_mictlan": .0165}.get(i, .0195); d = made[0][1].shape; w = {"w_orb_urania": (-.6, -.6), "w_orb_lapis": (-.6, -.6), "w_orb_ryujin": (-.58, -.56), "g_star_weapon": (-.62, -.5)}.get(i, (-.56, -.56)); R = Room.__new__(Room); R.lo = np.array([w[1], w[0], w[1]]); R.h = hold
    whole = made[0][1]
    for m in made[1:]: whole = np.minimum(whole, m[1])
    parts = [(n, skin(R, D, whole if "glow" not in m else None), m) for n, D, m in made]; write(f"art/models/wr_{i}.glb", parts)
    return i, sum(len(p[1][3]) for p in parts), picture(parts, 300, 235, .35, .3)
if __name__ == "__main__":
    ids = [a for a in sys.argv[1:] if a in ALL] or list(ALL)
    with ProcessPoolExecutor(4) as ex: out = list(ex.map(make, ids))
    for i, n, _ in out: print(i, n, "faces")
    pic = next((a for a in sys.argv[1:] if a.endswith(".png")), "")
    if pic:
        from PIL import Image
        W = Image.new("RGB", (5 * 300, 300 * ((len(out) + 4) // 5)))
        for k, (_, _, im) in enumerate(out): W.paste(Image.fromarray(im), (k % 5 * 300, k // 5 * 300))
        W.save(pic)
