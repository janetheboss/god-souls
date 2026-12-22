"""Painted attacks for the realistic hero: Wan 2.2 animates him holding each weapon (tools/comfy/gen_hero_gear.py) through
every move of tools/comfy/gen_hero_attacks.py. Clips go to tools/_gen/hero_i2v_real/<w>/<move>__sN/ with meta.json in the
installer's terms (start image at sheet scale: his height FIG_SHEET px), so
    HERO_I2V=hero_i2v_real PAINT_SUFFIX=_paint_real python tools/install_hero_attacks.py <w>
cuts them into art/hero/<w>_paint_real/. Also writes his ready stance per weapon: art/hero/sheet_real/ready_<w>.png.
Run: python tools/comfy/gen_hero_attacks_real.py [weapon[/move] ...]   (SEED_OFFSET=n re-rolls)
"""
import json, os, shutil, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import i2v
from gen_hero_attacks import WEAPONS
from gen_hero_gear import compose, FIG

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "hero_i2v_real")
SIZE = 704
FIG_SHEET = 262.0   # his height in game frames (install_hero_moves.FIG)
HERO = "a grim knight in worn blackened steel plate armour with a horned closed helm and a long tattered crimson cape, side view facing right"
TAIL = ("then returns to his stance, fast powerful motion, the whole body moves, he stays in side profile facing right the "
        "whole time, one weapon, same character, same armour, same weapon, realistic dark fantasy, static camera, "
        "plain flat grey background")   # s0 takes were rendered without the profile / one-weapon words: he turned or grew a second blade


# Second pass (the first takes of these read badly): clearer moves, and the new altar weapons (a revolver, short daggers,
# straight knuckle blades). Moves not listed keep gen_hero_attacks' wording.
MOVES = {w: dict(spec[4]) for w, spec in WEAPONS.items()}
MOVES["hammer"].update({
    "slam": "raises the huge war hammer high over his head with both hands and brings it crashing straight down onto the ground in front of him, the head hits the floor, then he lifts it back",
    "swing": "swings the huge war hammer with both hands in a powerful level arc from behind him across his front, his body twisting with its weight",
    "quake": "swings the war hammer up over his head in a full circle and smashes it down hard into the ground in front of him",
    "special": "jumps up with the war hammer raised over his head in both hands and comes down smashing it into the ground",
    "dash": "charges forward and swings the war hammer upward from the ground in a rising blow"})
MOVES["sword"].update({
    "special": "swings the sword in one wide full horizontal circle around his body at waist height, the blade sweeping all the way around him, he stays facing the side"})
MOVES["spear"].update({
    "thrust1": "pulls the spear back at waist height with both hands, then thrusts it straight forward at full reach, the spear stays level",
    "thrust2": "takes a big lunging step forward, front knee bent, and stabs the spear hard straight ahead, the spear stays level and pointing forward the whole time",
    "sweep": "twists his whole body and slashes the spear point in a fast wide horizontal arc at hip height, the spear swinging around in front of him",
    "special": "draws the spear far back over his shoulder like a javelin, then lunges his whole body forward in one huge level thrust",
    "dash": "runs forward with the spear leveled and drives it straight through"})
MOVES["bow"].update({
    "shoot": "raises the bow upright, pulls the bowstring back to his cheek and releases the arrow straight forward, the bow stays upright",
    "special": "raises the bow upright and slowly draws the bowstring back as far as it goes, holds it, then looses a powerful arrow and the bow kicks"})
MOVES["gun"].update({
    "shot": "raises the revolver in one hand at arm's length and fires once, the pistol kicks up from the recoil and he brings it back level",
    "special": "holds the revolver out at hip height and fans the hammer with his other hand, firing rapid shots, the pistol bucking with each one"})
MOVES["daggers"].update({
    "stab1": "quickly stabs forward with the short knife in his front fist, a small knife in each hand",
    "stab2": "slashes across in front of him with the short knife in his back fist, a small knife in each hand",
    "stab3": "raises both short knives and slashes them down crossing in front of him, a small knife in each hand",
    "special": "unleashes a rapid flurry of short stabs with the small knives in both fists",
    "dash": "lunges forward and stabs both small knives ahead"})
MOVES["claws"].update({
    "rake1": "savagely slashes the long parallel steel claw blades on his front fist diagonally down across in front of him, feral and ferocious",
    "rake2": "rips a backhand slash upward with the long steel claw blades on his other fist, feral and ferocious",
    "rake3": "leaps in and slashes both fists of steel claw blades down together in a ferocious cross slash",
    "special": "crouches low like a beast, then pounces forward slashing both fists of steel blades wildly",
    "dash": "lunges forward ripping a slash with his fist blades"})


# per weapon, added to the shared negative: what the model turned that weapon into in the first takes
NEG = {"claws": "sword, single long blade, dagger, knife, spear", "daggers": "sword, long blade, spear, staff, pole, stick, two-handed weapon",
       "gun": "rifle, long gun, smoke cloud, green light", "hammer": "axe, sword", "spear": "sword, flag, vertical spear, spear held upright, standing still, zoom in, close-up, camera moving closer", "bow": "crossbow, sword", "sword": "red blade, giant sword, glowing sword, turning his back"}


def prepare(w):
    """Start image (him + weapon, room ahead and above to swing), its meta, and his ready stance at sheet scale."""
    d = os.path.join(OUT, w)
    os.makedirs(d, exist_ok=True)
    fig = compose(w)
    bb = fig.getbbox()
    fig = fig.crop(bb)
    r = FIG_SHEET / FIG
    stance = fig.resize((round(fig.width * r), round(fig.height * r)), Image.LANCZOS)
    os.makedirs(os.path.join(ROOT, "art", "hero", "sheet_real"), exist_ok=True)
    ready = Image.new("RGBA", (600, 300))   # wide: a levelled spear reaches far ahead (drawn bottom-centred, so only room is added)
    ready.alpha_composite(stance, (300 - round((362 - bb[0]) * r), 300 - 8 - stance.height))   # torso at the centre, like the moves
    from install_hero_moves import light
    light(ready).save(os.path.join(ROOT, "art", "hero", "sheet_real", f"ready_{w}.png"))
    W, H = round(fig.width * 1.75), round(fig.height * 1.5)
    ox, oy = round(fig.width * 0.18), round(fig.height * 0.4)
    room = Image.new("RGBA", (W, H))
    room.alpha_composite(fig, (ox, oy))
    room.putpixel((0, 0), (0, 0, 0, 1))          # i2v.prep fits the content box: two invisible dots set it
    room.putpixel((W - 1, H - 1), (0, 0, 0, 1))
    room.save(os.path.join(d, "start.png"))
    s = (SIZE * 0.8) / max(W, H)
    feet_x = 380 - bb[0] + ox                     # his feet in base.png: x ~380, y = the figure's bottom
    meta = {"scale": s / r, "pad": [(SIZE - round(W * s)) // 2, (SIZE - round(H * s)) // 2],
            "start_size": [round(W * r), round(H * r)], "feet": [feet_x * r, (bb[3] - bb[1] + oy) * r]}
    json.dump(meta, open(os.path.join(d, "meta.json"), "w"), indent=1)
    return os.path.join(d, "start.png")


# Blows the model kept winding up for and never struck: these clips start from the wound-up pose of an earlier take.
# "weapon/name": (take, frame, what he does); cut together in install_hero_attacks.SEQ.
WOUND = {
    "spear/thrust1w": ("special__s0", 17, "thrusts the spear straight forward with explosive force in a deep lunge, the spearhead stabbing far out to the right, then pulls it back"),
    "spear/thrust2w": ("special__s0", 13, "stabs the spear forward to the right in a fast powerful lunging thrust at chest height, arms fully extended"),
    "spear/sweepw": ("special__s0", 17, "whips the spear around in a fast wide horizontal slash in front of him, the spearhead sweeping in a big arc to the right"),
    "hammer/slamw": ("special__s0", 25, "smashes the war maul down with crushing force onto the ground in front of him, bending his knees, the block head hits the floor"),
    "hammer/quakew": ("dash__s0", 28, "slams the war maul down in a huge arc into the ground in front of him, his whole body dropping with the blow"),
}


def wound(args):
    from gen_foe_moves import clip
    off = int(os.environ.get("SEED_OFFSET", "0"))
    for i, (key, (take, k, act)) in enumerate(WOUND.items()):
        w, m = key.split("/")
        d = os.path.join(OUT, w, f"{m}__s{off}")
        if (args and key not in args and w not in args) or os.path.exists(os.path.join(d, "f032.png")):
            continue
        src = os.path.join(OUT, w, take)
        im = Image.open(os.path.join(src, f"f{k:03d}.png")).convert("RGBA")
        n = clip(im, d, f"{HERO}, {act}, fast powerful motion, one weapon, same character, same armour, same weapon, realistic dark fantasy, static camera, plain flat grey background",
                 811 + i * 7 + off, SIZE, 33, i2v.NEG + ", raising the weapon, " + NEG.get(w, ""))
        shutil.copy(os.path.join(src, "meta.json"), os.path.join(d, "meta.json"))
        print("wound", key, n, flush=True)
    print("done", flush=True)


def main(args):
    if args[:1] == ["wound"]:
        return wound(args[1:])
    jobs = [(w, m) for w, spec in WEAPONS.items() for m in spec[4] if not args or w in args or f"{w}/{m}" in args]
    off = int(os.environ.get("SEED_OFFSET", "0"))
    for i, (w, m) in enumerate(jobs):
        start = prepare(w)
        d = os.path.join(OUT, w, f"{m}__s{off}")
        if os.path.exists(os.path.join(d, "f032.png")):
            continue
        n = i2v.run(start, d, f"{HERO}, {MOVES[w][m]}, {TAIL}", seed=31 + i * 7 + off, size=SIZE, frames=33,
                  neg=i2v.NEG + (", " + NEG[w] if w in NEG else ""), cut=True)
        shutil.copy(os.path.join(OUT, w, "meta.json"), os.path.join(d, "meta.json"))
        print(f"{i + 1}/{len(jobs)} {w}/{m} {n} frames", flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
