"""Movement of every enemy and boss, animated by Wan 2.2 from its one key painting (tools/comfy/gen_foes.py) and cut out by
BiRefNet, so the creature keeps its design in every frame. Clips: tools/_gen/foe_moves_704/<id>/<move>__s<seed>/ with meta.json.
KEY names the take picked by eye.   Run: python tools/comfy/gen_foe_moves.py [id | id/move ...]   (SEED=n re-rolls)
Then tools/install_foes.py cuts them into game frames.
"""
import json, os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from PIL import Image, ImageOps
import i2v, sdxl
from gen_foes import ENEMY, BOSS

ROOT = os.path.dirname(os.path.dirname(HERE))
KEYS = os.path.join(ROOT, "tools", "_gen", "foes")
OUT = os.path.join(ROOT, "tools", "_gen", "foe_moves_704")
KEY = {"gate_hound": 1, "cursed_sentinel": 1, "spawnling": 1, "soul_leaper": 1, "infernal_slime": 1, "voidbeast": 1, "forge_cultist": 1, "ash_archer": 1, "lava_hound": 1, "soulforge_mage": 1, "root_stalker": 1, "gilded_lancer": 1, "seraph_knight": 1, "throne_guard": 1, "fallen_champion": 1, "forge_titan": 1, "gate_warden": 1, "storm_archon": 1, "god_king": 1}   # id: take picked by eye (default 0)
TAIL = "same creature, same design, facing right the whole time, realistic grim dark fantasy, static camera, plain flat grey background"
NEG = i2v.NEG + ", zoom, turning around, facing left, morphing, new weapon, smoke filling the frame, cartoon"
# "static camera" and "stay in the frame" freeze a walker on the spot: the camera has to follow him instead
WALK_TAIL = ("side view, the camera tracks it so it stays in the centre of the frame, never stops moving, same creature, same design, "
             "realistic grim dark fantasy, plain flat grey background")
WALK_NEG = ("blurry, low quality, extra limbs, text, watermark, background scenery, standing still, static pose, stopping, feet together, "
            "zoom, turning around, facing left, morphing, cartoon")
# painted with the weapon on the left: mirrored, so it leads towards the right like every figure in the game
MIRROR = {"gate_warden", "forge_titan", "storm_archon", "god_king", "ash_thrall", "forge_cultist", "forge_sentinel", "astral_sentinel", "shade_stalker", "spore_shaman"}
ARM = {"gate_warden": "the long poleaxe", "forge_titan": "the war hammer", "heart_tree": "its huge clawed arms", "storm_archon": "the long sword", "god_king": "the skull staff"}
FLY = {"soul_wraith", "storm_wisp"}
QUAD = {"gate_hound", "lava_hound", "thorn_crawler"}
BEAST = {"gate_hound", "lava_hound", "soul_leaper", "thorn_crawler", "voidbeast", "spawnling", "bramble_brute"}
RANGED = {"cinder_archer": "draws the bowstring fully back, then looses the arrow", "ash_archer": "draws the bowstring fully back, then looses the arrow",
          "soulforge_mage": "raises the burning orb high, then thrusts the arm forward casting it", "spore_shaman": "raises the staff high, then swings it forward casting",
          "void_acolyte": "raises both arms with the energy sphere, then thrusts them forward casting it", "soul_wraith": "raises both claws, then lunges them forward casting",
          # not ranged, but the plain wording made them invent a new weapon or drop their gear
          "shade_stalker": "draws the long thin curved scythe back, then sweeps it forward in a wide low slash, holding the same scythe",
          "throne_guard": "holds the shield close and thrusts the straight sword forward in a fast lunge, helmet plume and shield stay on",
          "storm_wisp": "swells up crackling, then lashes forward with lightning"}


def moves(fid):
    if fid in BOSS:
        m = {"idle": "stands in place breathing heavily, cloth and chains swaying, feet planted, staying in place",
             "walk": "strides forward to the right with huge stomping steps, lifting each knee high, the left leg swings forward and plants, then the right leg swings past it, shoulders and arms swaying with every step",
             "cast": f"raises {ARM[fid]} high overhead with a roar, then thrusts forward to the right unleashing a spell, arm fully extended",
             "bash": "crouches, then charges forward to the right in a violent ramming lunge, shoulder first, the whole body leaning far forward",
             "hurt": "is struck hard, recoils backward staggering, head thrown back, almost falling"}
        if fid == "gate_warden":
            m["slam"] = "heaves the long poleaxe high over his head with both hands, then chops it down with crushing force into the ground in front of him"
        return m
    walk = ("drifts forward hovering, body leaning into the movement, tattered shrouds streaming far behind" if fid in FLY else
            "gallops forward to the right at full speed, front legs reaching far out, then hind legs driving under the body, spine flexing with every bound" if fid in QUAD else
            "strides forward to the right with big fast steps, lifting each knee high, the left leg swings forward and plants, then the right leg swings past it, "
            "shoulders and arms swaying with every step")   # milder wording left most of them standing on the spot
    att = RANGED.get(fid) or ("crouches back, then lunges forward biting and slashing with full force" if fid in BEAST or fid == "infernal_slime"
                              else "pulls the weapon back, then lunges forward swinging it in a fast powerful slash to the right, then recovers")
    return {"walk": walk, "attack": att}


def start(fid, move):
    """The key on a canvas with room to swing; two invisible dots set i2v.prep's content box."""
    key = Image.open(os.path.join(KEYS, f"{fid}__{KEY.get(fid, 0)}.png")).convert("RGBA")
    if fid in MIRROR:
        key = ImageOps.mirror(key)
    calm = move in ("idle", "walk", "hurt")
    px, py = (0.16, 0.08) if calm else (0.34, 0.34 if fid in BOSS else 0.22)
    W, H = round(key.width * (1 + 2 * px)), round(key.height * (1 + py + 0.05))
    side = max(W, H)
    can = Image.new("RGBA", (side, side))
    x, y = round((side - key.width) * (0.5 if calm else 0.42)), side - round(key.height * 0.05) - key.height
    can.alpha_composite(key, (x, y))
    can.putpixel((0, 0), (0, 0, 0, 1)); can.putpixel((side - 1, side - 1), (0, 0, 0, 1))
    return can, {"side": side, "box": [x, y, key.width, key.height]}


def clip(img, out, prompt, seed, size, frames, neg):
    """i2v.run with the whole square used and every frame cut out by BiRefNet."""
    bg = Image.new("RGB", img.size, i2v.BG); bg.paste(img, (0, 0), img)
    g = i2v.graph(sdxl._up(bg.resize((size, size), Image.LANCZOS)), prompt, seed, size, frames, neg)
    g.update(sdxl.cut_nodes(["10", 0]))
    g["11"]["inputs"]["images"] = ["c4", 0]
    os.makedirs(out, exist_ok=True)
    pid = i2v._json("/prompt", {"prompt": g})["prompt_id"]
    return i2v.collect(pid, out)


def main(only):
    seed = int(os.environ.get("SEED", "0"))
    jobs = [(f, m) for f in [*BOSS, *ENEMY] for m in moves(f) if not only or f in only or f"{f}/{m}" in only]
    for i, (f, m) in enumerate(jobs):
        d = os.path.join(OUT, f, f"{m}__s{seed}")
        if os.path.exists(os.path.join(d, "meta.json")):
            continue
        img, meta = start(f, m)
        size, frames = 704, 33 if f in BOSS else 25   # smaller sizes tear blades and armour apart
        desc = {**ENEMY, **BOSS}[f].split(",")[0].strip("(")   # short: a long description drowns the action out
        walk = m == "walk"
        if walk:
            frames = 33   # it starts from standing: the cycle needs room after the first steps
        n = clip(img, d, f"{desc} {moves(f)[m]}, {WALK_TAIL if walk else TAIL if m == 'idle' else 'fast powerful motion, the whole body moves, ' + TAIL}", zlib.crc32(f"{f}{m}".encode()) % 100000 + seed * 977, size, frames, WALK_NEG if walk else NEG)
        json.dump(meta | {"size": size}, open(os.path.join(d, "meta.json"), "w"))
        print(f"{i + 1}/{len(jobs)} {f}/{m} {n}", flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
