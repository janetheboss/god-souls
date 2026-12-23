"""Movement of every enemy and boss, animated by Wan 2.2 from its one key painting (tools/comfy/gen_foes.py) and cut out by
BiRefNet, so the creature keeps its design in every frame. Clips: tools/_gen/foe_moves_704/<id>/<move>__s<seed>/ with meta.json.
KEY names the take picked by eye.   Run: python tools/comfy/gen_foe_moves.py [id | id/move ...]   (SEED=n re-rolls)
Walks that start mid-stride: python tools/comfy/gen_foe_moves.py stride [id ...]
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


# "stride": a walk that starts mid-stride (a frame of an earlier clip, picked by eye), so the creature is already moving and
# steps through whole cycles, like gen_hero_walk.py. id: (clip, frame)
STRIDE = {"ash_thrall": ("walk__s0", 1), "cinder_archer": ("walk__s1", 32), "gate_hound": ("walk__s0", 32), "chain_warden": ("walk__s0", 13), "soul_wraith": ("walk__s0", 0),
          "cursed_sentinel": ("walk__s1", 26), "soul_leaper": ("walk__s1", 27), "infernal_slime": ("walk__s0", 0), "voidbeast": ("walk__s1", 32), "gate_warden": ("walk__s0", 16),
          "forge_cultist": ("walk__s0", 10), "ash_archer": ("walk__s0", 32), "soulforge_mage": ("walk__s0", 4), "lava_hound": ("walk__s0", 21), "forge_sentinel": ("walk__s1", 12), "forge_titan": ("walk__s1", 7),
          "thorn_crawler": ("walk__s0", 2), "spore_shaman": ("walk__s0", 12), "heart_tree": ("walk__s1", 4),
          "astral_sentinel": ("walk__s0", 8), "storm_wisp": ("walk__s0", 0), "gilded_lancer": ("walk__s0", 32), "seraph_knight": ("walk__s0", 1), "storm_archon": ("walk__s1", 4),
          "void_acolyte": ("walk__s0", 4), "throne_guard": ("walk__s0", 30), "shade_stalker": ("walk__s0", 31), "fallen_champion": ("walk__s0", 3), "god_king": ("walk__s1", 5)}
STEP = "walks forward to the right at a steady even pace and never stops, step after step, left leg then right leg swinging past each other, knees bending, feet lifting, "
RUN = "keeps running forward to the right and never stops, bound after bound, front legs then hind legs swinging under the body, paws lifting off the ground, spine flexing, "
STRIDE_ACT = {"gate_hound": RUN, "lava_hound": RUN,
              "thorn_crawler": "scuttles forward to the right on its many jointed legs and never stops, legs lifting and stepping one after another in a fast rippling wave, antennae whipping, ",
              "infernal_slime": "oozes forward to the right and never stops, the whole body squashing flat and then stretching tall again and again, tentacle skirt rippling, molten drips swinging, ",
              "soul_wraith": "glides forward to the right and never stops, floating above the ground, cloak and tattered robe streaming and billowing behind in the wind, arms swaying, ",
              "storm_wisp": "glides forward to the right and never stops, floating above the ground, tattered shroud streaming and billowing behind in the wind, claws swaying, ",
              "storm_archon": "flies forward to the right and never stops, great wings beating slowly up and down in full strokes, legs trailing, cape streaming, ",
              "ash_archer": STEP + "bow and arrow held low and ready, ", "cinder_archer": STEP + "bow and burning arrow held low and ready, "}
STRIDE_TAIL = "side view, the camera pans with it keeping it centred at the same distance, same creature, same design, same weapon in hand, realistic dark fantasy, plain flat grey background"
STRIDE_NEG = "blurry, low quality, extra limbs, text, watermark, standing still, stopping, feet together, static pose, zoom in, camera moving closer, turning around, new weapon, dropping the weapon"


def stride(only):
    for f, (take, k) in STRIDE.items():
        for seed in range(int(os.environ.get("SEED", "0")), int(os.environ.get("SEED", "0")) + 1):
            d = os.path.join(OUT, f, f"stride__s{seed}")
            if (only and f not in only) or os.path.exists(os.path.join(d, "meta.json")):
                continue
            src = os.path.join(OUT, f, take)
            desc = {**ENEMY, **BOSS}[f].split(",")[0].strip("(")
            n = clip(Image.open(os.path.join(src, f"f{k:03d}.png")).convert("RGBA"), d, f"{desc} {STRIDE_ACT.get(f, STEP)}{STRIDE_TAIL}",
                     zlib.crc32(f"{f}stride".encode()) % 100000 + seed * 977, 704, 49, STRIDE_NEG)
            json.dump(json.load(open(os.path.join(src, "meta.json"))), open(os.path.join(d, "meta.json"), "w"))
            print(f, seed, n, flush=True)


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
    stride(sys.argv[2:]) if sys.argv[1:2] == ["stride"] else main(sys.argv[1:])
