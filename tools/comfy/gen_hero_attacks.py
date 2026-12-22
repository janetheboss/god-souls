"""Painted attack clips for the hero: Wan 2.2 image-to-video animates his own ready stance (the rig frame with the weapon in
his hand, tools/rig_spear.py) through each move. Clips go to tools/_gen/hero_i2v/<weapon>/<move>/f000..f032.png, with
start.png and meta.json (how the start image sits in the 512 px frame, and where his feet are) per weapon;
tools/install_hero_attacks.py cuts them into game frames.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hero_attacks.py [weapon[/move] ...]   (SEED_OFFSET=n re-rolls)
"""
import json, os, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
import i2v

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "tools", "_gen", "hero_i2v")
SIZE = int(os.environ.get("I2V_SIZE", "512"))   # the model was trained at 1280x704; 704 holds him and the weapon better
HERO = "a dark armored knight with a long red cape, side view facing right"
TAIL = ("then returns to his ready stance, fast powerful motion, the whole body moves, same character, same colours, "
        "pixel art, static camera, plain flat grey background")   # "slow motion" was tried: it changed his design or froze him

# weapon -> (ready rig key, held texture, grip px, dual, {move: action})
WEAPONS = {
    "sword": ("cut1_23", "sword/held.png", (30, 30), False, {
        "cut1": "swings his sword in a wide horizontal slash from behind his shoulder across his front",
        "cut2": "sweeps his sword upward in a rising backhand slash over his head",
        "cut3": "leaps forward and brings his sword down in a heavy overhead two-handed smash",
        "special": "spins around once in a full whirlwind circle with his sword held out",
        "dash": "dashes forward and slashes his sword through in one running cut"}),
    "spear": ("thrust1_23", "spear/held.png", (230, 26), False, {
        "thrust1": "draws his spear back and thrusts it straight forward hard",
        "thrust2": "crouches low and stabs his spear forward low",
        "sweep": "raises his spear high and sweeps it down in a wide arc",
        "special": "lunges with his whole body in one huge spear thrust",
        "dash": "charges forward with his spear leveled and drives it through"}),
    "hammer": ("slam_23", "hammer/held.png", (104, 54), False, {
        "slam": "lifts his huge war hammer over his head and slams it down onto the ground",
        "swing": "swings his huge war hammer around in a wide horizontal arc",
        "quake": "swings his war hammer around over his head once and smashes it down into the ground, staying on his feet",
        "special": "leaps into the air and crashes down with his war hammer",
        "dash": "charges forward and swings his war hammer up from below"}),
    "bow": ("draw_00", "bow/held.png", (34, 60), False, {
        "shoot": "holds his drawn bow steady and releases the arrow forward, his drawing hand snaps back past his ear, then he nocks and draws again, feet planted, same armour and cape",
        "special": "draws the bow fully and fires a powerful shot, stepping back from the force"}),
    "gun": ("shot_23", "gun/held.png", (74, 14), False, {
        "shot": "fires the rifle forward, it kicks back hard into his shoulder and the barrel jumps up, his shoulders jolt back, then he levels it again, feet planted, same armour and cape",
        "special": "fires a powerful blast and is pushed backward by the recoil"}),
    "daggers": ("stab1_23", "daggers/held.png", (18, 17), True, {
        "stab1": "quickly stabs forward with the dagger in his front hand",
        "stab2": "slashes across with the dagger in his back hand",
        "stab3": "raises both daggers and slashes them down crossing in front of him",
        "special": "unleashes a rapid flurry of stabs with both daggers",
        "dash": "lunges forward and stabs both daggers ahead"}),
    "claws": ("rake1_23", "claws/held.png", (28, 22), True, {
        "rake1": "rakes his clawed gauntlet down from high to low",
        "rake2": "slashes across with his other clawed gauntlet",
        "rake3": "jumps in and rakes both clawed gauntlets down together",
        "special": "crouches then pounces forward with both claws outstretched",
        "dash": "lunges forward slashing with both claws"}),
}


def _blade(tex, grip, ang, tint=1.0):
    """The weapon rotated about its grip: (image, grip position in it)."""
    pad = max(tex.size) * 2
    big = Image.new("RGBA", (pad, pad))
    big.alpha_composite(tex, (pad // 2 - grip[0], pad // 2 - grip[1]))
    if tint != 1.0:
        r, g, b, a = big.split()
        big = Image.merge("RGBA", [c.point(lambda v: int(v * tint)) for c in (r, g, b)] + [a])
    return big.rotate(-ang, Image.BICUBIC), (pad // 2, pad // 2)


def compose(weapon):
    """The ready stance with the weapon in hand; returns (image, rig canvas offset in it, rig canvas size)."""
    key, tex_path, grip, dual, _ = WEAPONS[weapon]
    rig = os.path.join(ROOT, "art", "hero", f"{weapon}_rig")
    hold = json.load(open(os.path.join(rig, "hold.json")))[key]
    body = Image.open(os.path.join(rig, key + ".png")).convert("RGBA")
    tex = Image.open(os.path.join(ROOT, "art", "hero", tex_path)).convert("RGBA")
    M = 260
    cv = Image.new("RGBA", (body.width + 2 * M, body.height + 2 * M))
    if dual:
        b, g = _blade(tex, grip, hold[3], 0.55)
        cv.alpha_composite(b, (int(M + hold[2][0] - g[0]), int(M + hold[2][1] - g[1])))
    cv.alpha_composite(body, (M, M))
    b, g = _blade(tex, grip, hold[1])
    hx, hy = M + hold[0][0], M + hold[0][1]
    cv.alpha_composite(b, (int(hx - g[0]), int(hy - g[1])))
    if weapon == "bow":   # the string, tip to tip (left off the painted bow)
        import math
        a = math.radians(hold[1])
        def at(p):
            dx, dy = p[0] - grip[0], p[1] - grip[1]
            return (hx + dx * math.cos(a) - dy * math.sin(a), hy + dx * math.sin(a) + dy * math.cos(a))
        ImageDraw.Draw(cv).line([at((12, 6)), at((12, 114))], fill=(235, 228, 215, 255), width=1)
    bb = cv.getbbox()
    fig = cv.crop(bb)
    # Room to move: him on the left, space ahead and above for the swing (i2v.prep fits the content box, so two
    # invisible corner dots set that box).
    W, H = round(fig.width * 1.75), round(fig.height * 1.5)
    ox, oy = round(fig.width * 0.18), round(fig.height * 0.4)
    room = Image.new("RGBA", (W, H))
    room.alpha_composite(fig, (ox, oy))
    room.putpixel((0, 0), (0, 0, 0, 1))
    room.putpixel((W - 1, H - 1), (0, 0, 0, 1))
    return room, (M - bb[0] + ox, M - bb[1] + oy), body.size


def prepare(weapon):
    d = os.path.join(OUT, weapon)
    os.makedirs(d, exist_ok=True)
    im, off, rig_size = compose(weapon)
    im.save(os.path.join(d, "start.png"))
    s = (SIZE * 0.8) / max(im.size)          # i2v.prep: crop to content, fit 80%, centre
    w, h = round(im.width * s), round(im.height * s)
    meta = {"scale": s, "pad": [(SIZE - w) // 2, (SIZE - h) // 2], "start_size": list(im.size),
            "feet": [off[0] + rig_size[0] / 2, off[1] + rig_size[1]]}   # the rig draws bottom-centre on his feet
    json.dump(meta, open(os.path.join(d, "meta.json"), "w"), indent=1)
    return os.path.join(d, "start.png")


def main(args):
    jobs = []
    for w, spec in WEAPONS.items():
        for m in spec[4]:
            if not args or w in args or f"{w}/{m}" in args:
                jobs.append((w, m))
    off = int(os.environ.get("SEED_OFFSET", "0"))
    for i, (w, m) in enumerate(jobs):
        start = prepare(w)
        d = os.path.join(OUT, w, m + (f"__s{off}" if off else ""))   # each seed its own take; the installer keeps the best
        if os.path.exists(os.path.join(d, "f032.png")):
            continue
        prompt = f"{HERO}, {WEAPONS[w][4][m]}, {TAIL}"
        n = i2v.run(start, d, prompt, seed=31 + i * 7 + off, size=SIZE, frames=33)
        import shutil
        shutil.copy(os.path.join(OUT, w, "meta.json"), os.path.join(d, "meta.json"))   # this take's framing
        print(f"{i + 1}/{len(jobs)} {w}/{m} {n} frames", flush=True)
    print("done")


if __name__ == "__main__":
    main(sys.argv[1:])
