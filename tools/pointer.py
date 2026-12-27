"""The mouse pointer -> art/ui/pointer.png and pointer_foe.png (over a foe: its blade glows red): a small dagger of dark steel and gold with a ruby, made as a solid
thing (tools/solid.py) and seen from above, its tip at 5/128 of the square from the corner. A black edge and a pale one round it: it stands out on fire, on snow
and in the dark. python tools/pointer.py [picture.png]"""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import map_coordinates
sys.path.insert(0, "tools")
from solid import Room, cut, join, lit, noise, unit
SIZE, OVER = 256, 3
R = Room((-.50, -.72, -.02), (.50, .84, .24), .0033); X, Y, Z = R.X, R.Y, R.Z
wide = np.interp(Y, [-.02, .04, .10, .16, .24, .38, .54, .70, .82], [.075, .120, .178, .186, .168, .132, .096, .054, .0]).astype(np.float32); thick = .016 + .72 * wide
edge = np.abs(X) / np.maximum(wide, 1e-3); bevel = np.where(edge < .60, 1 - .62 * edge, (1 - edge) * 1.57)      # two slopes from the ridge, the outer one ground to the edge
blade = np.maximum((Z - thick * bevel) * .6, np.maximum((np.abs(X) - wide) * .9, np.maximum(-.02 - Y, Y - .82)))
blade = blade + .010 * np.clip(1 - np.abs(edge - .60) / .05, 0, 1)      # a line between the two
two = lambda pts, rad, k=.01: join(R.tube(pts, rad, k), R.tube([(-x, y, z) for x, y, z in pts], rad, k))
ridge = lambda y: .016 + .72 * float(np.interp(y, [.10, .16, .24, .38, .54, .70], [.178, .186, .168, .132, .096, .054]))
vine = R.tube([(0, y, ridge(y)) for y in (.08, .16, .24, .34, .44)], [.030, .024, .018, .012, .003], .004)
for y, w in ((.17, .062), (.27, .042)): vine = join(vine, two([(0, y - .03, ridge(y)), (w * .7, y + .005, ridge(y) - w * .42), (w, y + .055, ridge(y) - w * .62)], [.014, .011, .003], .004), .008)
guard = two([(0, 0, .05), (.12, -.015, .055), (.24, .02, .05), (.325, .10, .04), (.345, .215, .03)], [.062, .058, .046, .032, .003], .02)
guard = join(guard, two([(.15, .0, .06), (.215, .095, .055), (.215, .16, .05)], [.036, .020, .003], .012), .02); guard = join(guard, two([(.20, -.0, .05), (.29, -.055, .045), (.365, -.05, .04)], [.034, .020, .003], .012), .02)
guard = join(guard, two([(.07, -.03, .05), (.10, -.105, .045), (.075, -.165, .04)], [.032, .018, .003], .012), .02); guard = join(guard, R.ball((0, .0, .055), (.098, .098, .055)), .02)
bezel = R.ring((0, 0, .115), (0, 0, 1), .072, .018); gem = R.ball((0, 0, .105), (.066, .066, .056))
turn = np.sin((Y * 1.0 + np.arctan2(X, Z + .001) * .022) * 2 * np.pi / .062); grip = np.maximum(np.hypot(X, Z - .03) - (.046 + .008 * np.sin((Y + .1) * 9) + .007 * turn), np.maximum(Y + .06, -.47 - Y)) * .8
wire = np.maximum(np.hypot(X, Z - .03) - (.053 + .008 * np.sin((Y + .1) * 9) - .030 * np.clip(turn + .72, 0, 1)), np.maximum(Y + .08, -.45 - Y)) * .7
knob = join(R.ball((0, -.525, .035), (.072, .066, .060)), R.tube([(0, -.56, .035), (0, -.62, .03), (0, -.70, .03)], [.045, .026, .004], .01), .02); knob = join(knob, two([(.03, -.52, .035), (.095, -.56, .03), (.115, -.62, .03)], [.034, .020, .003], .01), .015); stud = R.ball((0, -.525, .080), (.030, .030, .024))
GOLD = {"col": (1.0, .66, .20), "metal": .85, "rough": .24}; STEEL = {"col": (.93, .95, 1.0), "metal": .8, "rough": .18}; RUBY = {"col": (.80, .02, .03), "rough": .06, "glow": (.55, .0, .01), "much": .7}
HOT = {"col": (1.0, .16, .08), "metal": .6, "rough": .22, "glow": (.80, .03, .01), "much": .45}; AMBER = {"col": (1.0, .62, .08), "rough": .06, "glow": (1, .45, .03), "much": .8}
def draw(foe):
    parts = [(blade, HOT if foe else STEEL), (vine, GOLD), (guard, GOLD), (bezel, GOLD), (gem, AMBER if foe else RUBY), (grip, {"col": (.16, .07, .06), "rough": .5}), (wire, GOLD), (knob, GOLD), (stud, AMBER if foe else RUBY)]
    w, h, d = R.dim; best = np.full((w, h), -1.0); col = np.zeros((w, h, 3)); whole = np.minimum.reduce([p for p, _ in parts]); A = -np.pi / 4 * -1; c, s = np.cos(A), np.sin(A)
    for D, m in parts:
        inside = D < 0; hit = inside.any(2); k = d - 1 - np.argmax(inside[:, :, ::-1], 2); x, y = np.nonzero(hit); k = np.minimum(k[x, y], d - 2); a, b = D[x, y, k], D[x, y, k + 1]; z = k + a / np.minimum(a - b, -1e-6); see = z > best[x, y]; x, y, z = x[see], y[see], z[see]
        p = np.stack([x, y, z]).astype(float); at = lambda F, q: map_coordinates(F, q, order=1, mode="nearest"); n = unit(np.stack([at(g, p) for g in np.gradient(D, R.h)], 1))
        dark = np.ones(len(x))
        for far in (.02, .05, .10): dark *= np.clip(.5 + .5 * at(whole, p + n.T * far / R.h) / far, .35, 1)
        n = np.stack([n[:, 0] * c - n[:, 1] * s, n[:, 0] * s + n[:, 1] * c, n[:, 2]], 1)      # the light stays where it is as the thing is turned
        worn = .92 + .16 * noise(np.stack([p[0], p[1], p[2]], 1) * R.h * 22); col[x, y] = lit(n, m["col"], m, np.clip(dark ** .7 * worn, 0, 1.1)); best[x, y] = z
    rgb = (np.clip(col * 1.25, 0, 1) ** (1 / 1.75) * 255).astype("uint8"); pic = Image.fromarray(np.dstack([rgb, ((best > 0) * 255).astype("uint8")]).transpose(1, 0, 2)[::-1], "RGBA")
    side = int(np.hypot(w, h)) + 40; sq = Image.new("RGBA", (side, side)); sq.paste(pic, ((side - w) // 2, (side - h) // 2)); sq = sq.rotate(45, Image.BICUBIC); box = sq.getchannel("A").point(lambda v: 255 if v > 90 else 0).getbbox()
    N = SIZE * OVER; edge = 5 / 128 * N; k = (N - 2 * edge) / max(box[2] - box[0], box[3] - box[1]); cutout = sq.crop(box).resize((round((box[2] - box[0]) * k), round((box[3] - box[1]) * k)), Image.LANCZOS)
    im = Image.new("RGBA", (N, N)); im.paste(cutout, (round(edge), round(edge)), cutout); a = im.getchannel("A")
    grow = lambda px, soft: a.filter(ImageFilter.GaussianBlur(px * OVER)).point(lambda v: min(255, max(0, (v - 18) * 9))).filter(ImageFilter.GaussianBlur(soft * OVER))
    out = Image.new("RGBA", (N, N)); out.paste((255, 214, 150, 255) if not foe else (255, 170, 120, 255), (0, 0), grow(5.2, .8).point(lambda v: int(v * .80))); out.paste((6, 3, 4, 255), (0, 0), grow(3.2, .5)); out.alpha_composite(im)
    return out.resize((SIZE, SIZE), Image.LANCZOS)
if __name__ == "__main__":
    both = [draw(False), draw(True)]; both[0].save("art/ui/pointer.png"); both[1].save("art/ui/pointer_foe.png")
    if len(sys.argv) > 1:
        W = Image.new("RGB", (1300, 560), (52, 44, 40))
        for i, im in enumerate(both): b = im.resize((500, 500), Image.LANCZOS); W.paste(b, (20 + 520 * i, 30), b)
        for i, (c, px) in enumerate([((20, 16, 16), 68), ((225, 225, 232), 68), ((235, 120, 30), 68), ((110, 30, 24), 48)]):
            W.paste(c, (1060, 20 + 130 * i, 1290, 140 + 130 * i))
            for k, im in enumerate(both): b = im.resize((px, px), Image.LANCZOS); W.paste(b, (1080 + 100 * k, 40 + 130 * i), b)
        W.save(sys.argv[1])
