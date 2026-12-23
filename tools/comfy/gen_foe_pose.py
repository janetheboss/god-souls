"""Walks (and strikes) of the two-legged creatures, led by a drawn skeleton: Wan 2.2 Fun Control 5B (Apache-2.0, Comfy-Org repackaged)
repaints the key painting on every pose, so the legs really pass each other and the walk loops exactly.
Clips land beside the others: tools/_gen/foe_moves_704/<id>/<pwalk|move>__s<seed>/.
Run: python tools/comfy/gen_foe_pose.py [walk|attack] [id ...]   (SEED=n re-rolls; "sketch" as first argument only draws the skeletons)
"""
import io, json, math, os, sys, uuid, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from PIL import Image, ImageChops, ImageDraw
import i2v, sdxl
from gen_foes import ENEMY, BOSS
from gen_foe_moves import OUT, start

SIZE, CYCLE = 704, 24
# Joints read off each key painting on its "walk" canvas, 300 units wide: nose, neck, far shoulder, near shoulder, far hand, near hand, hips, ground
RIG = {
    "ash_thrall": ((152, 55), (148, 78), (118, 82), (180, 80), (98, 152), (195, 158), (148, 165), 278),
    "cinder_archer": ((163, 88), (155, 105), (128, 112), (180, 108), (100, 168), (218, 153), (150, 185), 280),
    "chain_warden": ((165, 60), (155, 80), (115, 85), (185, 85), (112, 160), (208, 160), (152, 165), 275),
    "cursed_sentinel": ((150, 55), (142, 78), (108, 85), (168, 82), (108, 155), (185, 158), (140, 160), 278),
    "soul_leaper": ((212, 90), (180, 92), (130, 110), (195, 102), (75, 175), (240, 158), (145, 180), 272),
    "voidbeast": ((185, 70), (160, 72), (110, 85), (200, 85), (85, 200), (230, 205), (145, 165), 275),
    "forge_cultist": ((160, 50), (152, 70), (125, 78), (180, 75), (112, 150), (205, 155), (152, 160), 275),
    "ash_archer": ((165, 78), (150, 92), (118, 98), (170, 95), (125, 172), (240, 118), (145, 175), 280),
    "forge_sentinel": ((155, 48), (148, 70), (115, 78), (178, 75), (105, 155), (200, 158), (145, 160), 278),
    "soulforge_mage": ((158, 55), (158, 78), (130, 85), (185, 85), (95, 135), (215, 80), (155, 165), 275),
    "spore_shaman": ((165, 65), (145, 80), (105, 90), (175, 88), (95, 170), (212, 130), (140, 165), 268),
    "astral_sentinel": ((128, 50), (125, 70), (98, 78), (155, 75), (85, 155), (175, 155), (130, 155), 278),
    "gilded_lancer": ((150, 75), (138, 92), (110, 98), (160, 98), (92, 168), (170, 175), (138, 175), 282),
    "seraph_knight": ((175, 95), (160, 110), (125, 120), (190, 115), (105, 180), (215, 185), (155, 180), 278),
    "void_acolyte": ((170, 50), (155, 70), (130, 80), (185, 78), (90, 130), (215, 78), (150, 150), 278),
    "throne_guard": ((158, 62), (150, 82), (120, 88), (180, 88), (105, 155), (200, 158), (150, 165), 278),
    "shade_stalker": ((150, 50), (148, 68), (120, 75), (178, 75), (108, 160), (195, 165), (148, 165), 278),
    "fallen_champion": ((185, 52), (165, 65), (145, 80), (185, 80), (150, 150), (215, 160), (155, 165), 278),
    "gate_warden": ((140, 60), (130, 80), (95, 95), (165, 90), (85, 185), (197, 160), (135, 170), 278),
    "forge_titan": ((145, 75), (140, 95), (85, 105), (190, 105), (78, 185), (208, 190), (140, 180), 275),
    "heart_tree": ((160, 80), (150, 95), (105, 105), (195, 105), (85, 210), (215, 205), (150, 180), 275),
    "god_king": ((165, 60), (155, 80), (115, 90), (190, 88), (105, 165), (225, 145), (155, 165), 278),
}
RIG_ATTACK = {"storm_archon": ((148, 118), (148, 130), (118, 142), (178, 142), (112, 195), (200, 188), (148, 200), 285)}
# Strikes: frame -> near hand, far hand (offsets from their shoulders), body shift, crouch, near foot, far foot (offsets from the hips)
SLASH = {0: None, 13: ((-32, -62), (-28, 50), -10, 4, 14, -34), 17: ((-36, -60), (-30, 48), -12, 6, 14, -34), 21: ((78, 22), (-40, 40), 16, 12, 52, -40),
         25: ((48, 78), (-42, 46), 18, 14, 54, -42), 32: ((40, 74), (-34, 56), 12, 8, 50, -38)}
SMASH = {0: None, 13: ((-14, -72), (20, -58), -8, 2, 16, -36), 17: ((-18, -72), (16, -60), -10, 2, 16, -36), 21: ((74, 52), (70, 40), 18, 20, 50, -40),
         25: ((66, 92), (62, 78), 20, 26, 52, -42), 32: ((62, 90), (50, 80), 16, 22, 50, -40)}
CAST = {0: None, 13: ((4, 34), (30, 40), -14, 8, 14, -36), 17: ((0, 34), (26, 40), -16, 10, 14, -36), 21: ((82, 2), (98, 12), 14, 6, 44, -44),
        25: ((86, 0), (104, 8), 16, 6, 46, -44), 32: ((80, 6), (92, 16), 12, 4, 44, -42)}
CLAW = {0: None, 13: ((-8, -66), (-34, -52), -12, 4, 14, -40), 17: ((-12, -64), (-38, -50), -14, 6, 14, -40), 21: ((84, 26), (66, 34), 24, 16, 56, -44),
        25: ((58, 84), (40, 90), 28, 22, 58, -46), 32: ((44, 88), (24, 92), 20, 16, 54, -42)}
STRIKE = {"ash_thrall": (SLASH, "swings the longsword down from overhead in one powerful slash"), "cursed_sentinel": (SLASH, "swings the straight longsword down from overhead in one powerful slash"),
          "soul_leaper": (SLASH, "swings the long curved scythe down from overhead in one powerful slash"), "voidbeast": (CLAW, "rears back with both claws raised, then rakes both claws down and forward"),
          "void_acolyte": (CAST, "draws the glowing violet sphere to the chest, then thrusts both arms forward hurling it"),
          "forge_titan": (SMASH, "heaves the war hammer overhead, then smashes it down to the ground in front"), "storm_archon": (SLASH, "swings the long sword down from overhead in one powerful slash, wings spread wide")}
# The weapon drawn into the lead, or it shrinks and changes on the way: length, half width, hammer head (length, half width) or
# None, and its angle in degrees (0 = right, 90 = down) at each key frame
WEAPON = {"cursed_sentinel": (96, 5, None, {0: 84, 13: -150, 17: -156, 21: -4, 25: 34, 32: 42}),
          "storm_archon": (92, 5, None, {0: 42, 13: -128, 17: -134, 21: -6, 25: 30, 32: 40}),
          "forge_titan": (66, 4, (18, 21), {0: -60, 13: -112, 17: -118, 21: 12, 25: 44, 32: 48})}
# OpenPose's own limbs and colours, which is what the model was trained on
LIMBS = [(1, 2), (1, 5), (2, 3), (3, 4), (5, 6), (6, 7), (1, 8), (8, 9), (9, 10), (1, 11), (11, 12), (12, 13), (1, 0), (0, 14), (14, 16), (0, 15), (15, 17)]
COL = [(255, 0, 0), (255, 85, 0), (255, 170, 0), (255, 255, 0), (170, 255, 0), (85, 255, 0), (0, 255, 0), (0, 255, 85), (0, 255, 170), (0, 255, 255),
       (0, 170, 255), (0, 85, 255), (0, 0, 255), (85, 0, 255), (170, 0, 255), (255, 0, 255), (255, 0, 170), (255, 0, 85)]


def bend(a, b, la, lb, side):
    """The joint between a and b (two bones la, lb), bent towards side."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    d = min(math.hypot(dx, dy), (la + lb) * 0.999)
    t = (la * la - lb * lb + d * d) / (2 * d)
    h = math.sqrt(max(la * la - t * t, 0)) * side
    n = math.hypot(dx, dy) or 1
    ux, uy = dx / n, dy / n
    return a[0] + ux * t + uy * h, a[1] + uy * t - ux * h


def leg(hip, ground, ph, reach):
    """Knee and ankle of one leg at phase ph (0-1): 0 heel strike ahead, 0.55 toe-off behind, then the swing forward with the knee up."""
    ankle_y = ground - 9
    L = ankle_y - hip[1]
    if ph < 0.55:
        x, y = reach * (1 - 2 * ph / 0.55), 0.0
    else:
        k = (ph - 0.55) / 0.45
        x, y = reach * (-math.cos(math.pi * k)), 0.2 * L * math.sin(math.pi * k) ** 1.2
    ank = (hip[0] + x, ankle_y - y)
    return bend(hip, ank, L * 0.52, L * 0.52, 1), ank


def walk_pose(fid, ph):
    nose, neck, sr, sl, hr, hl, hips, ground = RIG[fid]
    reach = 0.36 * (ground - hips[1])
    bob = 2.5 * math.cos(4 * math.pi * ph)
    up = lambda p, dx=0.0: (p[0] + dx, p[1] + bob)
    sw = math.cos(2 * math.pi * ph)
    r = up((hips[0] - 9, hips[1])); l = up((hips[0] + 9, hips[1]))
    kr, ar = leg(r, ground, ph % 1, reach)
    kl, al = leg(l, ground, (ph + 0.5) % 1, reach)
    hand_r, hand_l = up(hr, -13 * sw), up(hl, 5 * sw)            # the free arm swings, the armed one barely
    arm = lambda s, h, side: bend(s, h, max(math.dist(s, h) * 0.54, 38), max(math.dist(s, h) * 0.54, 38), side)
    s_r, s_l = up(sr, -2 * sw), up(sl, 2 * sw)
    n = up(nose)
    return [n, up(neck), s_r, arm(s_r, hand_r, -1), hand_r, s_l, arm(s_l, hand_l, -1), hand_l, r, kr, ar, l, kl, al,
            (n[0] - 5, n[1] - 5), (n[0] + 3, n[1] - 5), (n[0] - 14, n[1] - 1), None]


def strike_pose(fid, f):
    """The strike's pose at frame f, on the "attack" canvas (more room to swing)."""
    keys = STRIKE[fid][0]
    nose, neck, sr, sl, hr, hl, hips, ground = {**RIG, **RIG_ATTACK}[fid]
    rest = ((hl[0] - sl[0], hl[1] - sl[1]), (hr[0] - sr[0], hr[1] - sr[1]), 0, 0, 18, -20)
    fs = sorted(keys)
    a = max(k for k in fs if k <= f); b = min((k for k in fs if k > a), default=a)
    t = 0 if a == b else (f - a) / (b - a)
    t = t * t * (3 - 2 * t)
    A, B = keys[a] or rest, keys[b] or rest
    mix = lambda u, v: tuple(p + (q - p) * t for p, q in zip(u, v)) if isinstance(u, tuple) else u + (v - u) * t
    near, far, dx, dy, fl, fr = (mix(u, v) for u, v in zip(A, B))
    k = (ground - neck[1]) / 200                        # offsets are for a figure 200 units from neck to ground
    dx, dy = dx * k, dy * k
    up = lambda p, m=1.0: (p[0] + dx * m, p[1] + dy)
    s_r, s_l, n = up(sr), up(sl), up(nose, 1.2)
    r, l = up((hips[0] - 9, hips[1]), 0.5), up((hips[0] + 9, hips[1]), 0.5)
    h_r, h_l = (s_r[0] + far[0] * k, s_r[1] + far[1] * k), (s_l[0] + near[0] * k, s_l[1] + near[1] * k)
    L = (ground - 9 - hips[1]) * 0.54
    ar, al = (hips[0] + fr * k, ground - 9), (hips[0] + fl * k, ground - 9)
    arm = lambda s, h, side: bend(s, h, 46 * k, 46 * k, side)
    pts = [n, up(neck), s_r, arm(s_r, h_r, -1), h_r, s_l, arm(s_l, h_l, -1), h_l, r, bend(r, ar, L, L, 1), ar, l, bend(l, al, L, L, 1), al,
           (n[0] - 5, n[1] - 5), (n[0] + 3, n[1] - 5), (n[0] - 14, n[1] - 1), None]
    if fid in WEAPON:   # its outline, in the near hand
        long, half, head, turn = WEAPON[fid]
        A2, B2 = math.radians(turn[a]), math.radians(turn[b])
        g = A2 + (B2 - A2) * t
        ux, uy = math.cos(g), math.sin(g)
        at = lambda along, across: (h_l[0] + ux * along - uy * across, h_l[1] + uy * along + ux * across)
        shape = [at(-14, -half), at(long * 0.86, -half), at(long, 0), at(long * 0.86, half), at(-14, half)] if head is None else \
                [at(-16, -half), at(long, -half), at(long, -head[1]), at(long + head[0], -head[1]), at(long + head[0], head[1]), at(long, head[1]), at(long, half), at(-16, half)]
        pts += shape
    w, z = start(fid, "walk")[1], start(fid, "attack")[1]
    conv = lambda p, i: ((p * w["side"] / 300 - w["box"][i]) + z["box"][i]) * 300 / z["side"]
    return [q and (conv(q[0], 0), conv(q[1], 1)) for q in pts]


def draw(pts):
    k = SIZE / 300
    im = Image.new("RGB", (SIZE, SIZE)); d = ImageDraw.Draw(im)
    for (a, b), c in zip(LIMBS, COL):
        if pts[a] and pts[b]:
            c = tuple(int(v * 0.6) for v in c)
            d.line([(pts[a][0] * k, pts[a][1] * k), (pts[b][0] * k, pts[b][1] * k)], fill=c, width=9)
    if len(pts) > 18:
        d.line([(x * k, y * k) for x, y in pts[18:] + pts[18:19]], fill=(255, 255, 255), width=3)
    for p, c in zip(pts[:18], COL):
        if p:
            d.ellipse((p[0] * k - 5, p[1] * k - 5, p[0] * k + 5, p[1] * k + 5), fill=c)
    return im


def bare(img, meta):
    """The shaman without the ground he was painted on: below y 499 (of 600) only his feet and the staff's end stay, by hand."""
    k = img.width / 600
    keep = Image.new("L", img.size)
    d = ImageDraw.Draw(keep)
    d.rectangle((0, 0, img.width, 499 * k), fill=255)
    for poly in (((229, 499), (252, 499), (257, 516), (263, 540), (256, 549), (230, 547), (225, 530)),
                 ((311, 490), (352, 487), (380, 508), (378, 518), (340, 514), (311, 508)), ((385, 499), (399, 499), (397, 511), (387, 511))):
        d.polygon([(x * k, y * k) for x, y in poly], fill=255)
    out = img.copy()
    out.putalpha(ImageChops.multiply(img.getchannel("A"), keep))
    return out


def clip(fid, move, poses, out, prompt, seed, neg):
    """Fun Control: the key as the reference picture, the skeletons as the control video, every frame cut out by BiRefNet."""
    img, meta = start(fid, move)
    if fid == "spore_shaman":   # his painting stands on a mossy patch, which would walk along with him
        img = bare(img, meta)
    bg = Image.new("RGB", img.size, i2v.BG); bg.paste(img, (0, 0), img)
    b = io.BytesIO()
    poses[0].save(b, "WEBP", save_all=True, append_images=poses[1:], lossless=True, duration=40)
    ctl = i2v.upload(b.getvalue(), f"pose_{uuid.uuid4().hex[:12]}.webp")
    g = i2v.graph(sdxl._up(bg.resize((SIZE, SIZE), Image.LANCZOS)), prompt, seed, SIZE, len(poses), neg)
    g["1"]["inputs"]["unet_name"] = "wan2.2_fun_control_5B_bf16.safetensors"
    g["20"] = {"class_type": "LoadImage", "inputs": {"image": ctl}}
    g["8"] = {"class_type": "Wan22FunControlToVideo", "inputs": {"positive": ["5", 0], "negative": ["6", 0], "vae": ["3", 0], "width": SIZE, "height": SIZE,
              "length": len(poses), "batch_size": 1, "ref_image": ["7", 0], "control_video": ["20", 0]}}
    g["9"]["inputs"] |= {"positive": ["8", 0], "negative": ["8", 1], "latent_image": ["8", 2]}
    g.update(sdxl.cut_nodes(["10", 0]))
    g["11"]["inputs"]["images"] = ["c4", 0]
    os.makedirs(out, exist_ok=True)
    n = i2v.collect(i2v._json("/prompt", {"prompt": g})["prompt_id"], out)
    json.dump(meta | {"size": SIZE}, open(os.path.join(out, "meta.json"), "w"))
    return n


def borrow(fid, src, first, n=33):
    """Another creature's clip as the lead: its outlines, moved onto this one's place and size (the hounds share a build)."""
    import numpy as np
    from scipy import ndimage as ndi
    d = os.path.join(OUT, src)
    sm = json.load(open(os.path.join(d, "meta.json")))
    tm = start(fid, "walk")[1]
    out = []
    for k in range(first, first + n):
        im = Image.open(os.path.join(d, f"f{min(k, 48):03d}.png")).convert("RGBA")
        u = sm["size"] / sm["side"]
        x, y, w, h = [v * u for v in sm["box"]]
        t = SIZE / tm["side"]
        X, Y, W, H = [v * t for v in tm["box"]]
        s = min(W / w, H / h)
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        can = Image.new("RGBA", (SIZE, SIZE))
        can.alpha_composite(im, (max(0, round(X + W / 2 - (x + w / 2) * s)), max(0, round(Y + H - (y + h) * s))))
        a = np.asarray(can).astype(float)
        body = a[..., 3] > 120
        g = (a[..., :3].max(-1) / 255) ** 0.45 * 255 * body            # dark fur lifted, so the far legs keep their lines
        grad = lambda q: np.hypot(ndi.sobel(ndi.gaussian_filter(q, 2.4), 0), ndi.sobel(ndi.gaussian_filter(q, 2.4), 1))
        e = (grad(g) > 90) & ndi.binary_erosion(body, iterations=4) | (body ^ ndi.binary_erosion(body, iterations=3))
        out.append(Image.fromarray((e * 255).astype(np.uint8)).convert("RGB"))
    return out


LOOK = "same creature, same design, same weapon in hand, realistic grim dark fantasy, static camera, plain flat grey background"
NEG = "blurry, low quality, extra limbs, extra legs, text, watermark, background scenery, turning around, new weapon, dropping the weapon, cartoon, stick figure, coloured lines"


def main(move, only):
    seed = int(os.environ.get("SEED", "0"))
    if move == "hound":
        d = os.path.join(OUT, "lava_hound", f"pwalk__s{seed}")
        print(clip("lava_hound", "walk", borrow("lava_hound", "gate_hound/stride__s0", 12), d, "a monstrous hound of cracked black rock and glowing lava runs forward to the right, legs swinging, " + LOOK, 5 + seed * 977, NEG))
        return
    for f in RIG if move == "walk" else STRIKE:
        d = os.path.join(OUT, f, f"p{move}__s{seed}")
        if (only and f not in only) or os.path.exists(os.path.join(d, "meta.json")):
            continue
        desc = {**ENEMY, **BOSS}[f].split(",")[0].strip("(")
        poses = [draw(walk_pose(f, i / CYCLE) if move == "walk" else strike_pose(f, i)) for i in range(33)]
        act = "walks forward to the right with long steady strides, legs swinging past each other" if move == "walk" else STRIKE[f][1]
        n = clip(f, move, poses, d, f"{desc} {act}, {LOOK}", zlib.crc32(f"{f}p{move}".encode()) % 100000 + seed * 977, NEG)
        print(f, move, seed, n, flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main((sys.argv[1:] or ["walk"])[0], sys.argv[2:])
