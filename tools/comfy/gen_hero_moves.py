"""The realistic hero's movement clips, animated by Wan 2.2 from the locked base (tools/comfy/gen_hero_base.py).
Clips go to tools/_gen/hero_moves/<move>__s<seed>/; tools/install_hero_moves.py cuts them into looping game frames.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hero_moves.py [move ...]   (SEEDS=3 takes per move)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import i2v

ROOT = os.path.dirname(os.path.dirname(HERE))
BASE = os.path.join(ROOT, "tools", "_gen", "hero_base", "base.png")
OUT = os.path.join(ROOT, "tools", "_gen", "hero_moves")
TAIL = ("side view, the camera tracks him so he stays in the centre of the frame, same character, same armour and crimson cape, "
        "realistic dark fantasy, plain flat grey background")
MOVES = {
    "run": ("the grim armored knight with a horned helm and torn crimson cape sprints forward at full speed, torso leaning far forward, knees driving "
            "high, long leaping strides with both feet off the ground, bent arms pumping hard, cape flying straight out behind him"),   # plain "runs" gave a brisk walk
    "walk": ("the grim armored knight with a horned helm and torn crimson cape walks forward at a brisk pace in a full walking cycle, left leg steps forward then right leg steps "
             "forward past it, legs crossing, arms swinging opposite the legs, cape swaying"),   # the first wording left one foot leading
    "idle": "the grim armored knight with a horned helm and torn crimson cape stands still in place breathing slowly, his cape moving gently in the wind, feet planted",
    "dead": "the grim armored knight with a horned helm and torn crimson cape is struck, staggers, falls to his knees and collapses face down onto the ground and lies still",
}
# Ready stances: he draws each weapon (as on the altar, tools/comfy/gen_altar.py) and settles into his stance; the settled
# frame is that weapon's stance and the start of all its attack clips.
GEAR = {
    "sword": "a long sword with a blackened steel blade and a gold crossguard",
    "spear": "a long war spear with a blackened steel spearhead and a gold collar",
    "hammer": "a huge two-handed war maul with a blackened steel head trimmed in gold",
    "bow": "a black recurve longbow with gold filigree",
    "gun": "a long gothic rifle with an engraved blackened steel barrel",
    "daggers": "two curved daggers with blackened steel blades, one in each hand",
    "claws": "steel gauntlets with long curved claw blades on both hands",
}
for _w, _g in GEAR.items():
    MOVES["ready_" + _w] = (f"the grim armored knight with a horned helm and torn crimson cape draws {_g} and raises it into a ready combat stance facing right, "
                            "then holds that stance still, feet planted")


def main(only):
    seeds = int(os.environ.get("SEEDS", "3"))
    for m, act in MOVES.items():
        if (only and m not in only) or (not only and m.startswith("ready_")):
            continue
        for k in range(int(os.environ.get("SEED_FROM", "0")), seeds):
            d = os.path.join(OUT, f"{m}__s{k}")
            if os.path.exists(os.path.join(d, "f032.png")):
                continue
            n = i2v.run(BASE, d, f"{act}, {TAIL}", seed=71 + k * 13, size=704, frames=33, cut=True)
            print(m, k, n, flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
