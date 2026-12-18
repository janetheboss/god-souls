"""Attack poses for the Hades-style characters: Wan 2.2 animates a short clip from each installed sprite (art/enemies/<id>_0.png)
with an attack prompt; frames go to tools/_gen/atk_<id>/. tools/install_attacks.py then picks the peak frame.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_attacks.py [id ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v
from gen_hades import CREATURES

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
BOSSES = {"heart_tree", "storm_archon", "god_king"}
ACT = ("{d}, lunges forward and strikes hard in a powerful attack, dynamic action pose, same character, same colours, "
       "hand-painted with bold ink outlines, static camera, plain flat grey background")
CAST = ("{d}, unleashes a powerful magic attack with a burst of energy, dramatic action pose, same character, same colours, "
        "hand-painted with bold ink outlines, static camera, plain flat grey background")


HARD = ("{d}, winds up and swings its weapon in a huge fast sweeping attack, big body motion, the whole body twists into the strike, "
        "same character, same colours, hand-painted with bold ink outlines, static camera, plain flat grey background")
HARD_CAST = ("{d}, thrusts both arms forward and blasts a huge glowing energy bolt, big body motion, bright magic burst, "
             "same character, same colours, hand-painted with bold ink outlines, static camera, plain flat grey background")


def retry(ids):
    """Second pass for clips that barely moved: longer clip, stronger action, another seed (tools/_gen/atk2_<id>/)."""
    for eid in ids:
        out = os.path.join(ROOT, "tools", "_gen", f"atk2_{eid}")
        if os.path.exists(os.path.join(out, "f032.png")): continue
        caster = eid in BOSSES or eid in ("spore_shaman", "storm_wisp", "void_acolyte")
        n = i2v.run(os.path.join(ROOT, "art", "enemies", f"{eid}_0.png"), out, (HARD_CAST if caster else HARD).format(d=CREATURES[eid]), 9, 512, 33)
        print(eid, n, flush=True)


SPECIFIC = {   # third pass: one concrete, big action per character that barely moved in the generic clips
    "spore_shaman": "{d}, slams its staff into the ground and a huge cloud of glowing green spores bursts out around it",
    "fallen_champion": "{d}, raises its burning greatsword high overhead with both hands and slashes it down hard",
    "god_king": "{d}, raises its great sceptre high and slams it down, crimson fire erupting around it",
    "ash_thrall": "{d}, lunges forward slashing its curved blade in a wide arc",
    "cinder_archer": "{d}, draws the bow fully back and looses a blazing fire arrow",
    "cursed_sentinel": "{d}, raises its sword high overhead behind the shield and chops down hard",
    "spawnling": "{d}, pounces forward with claws outstretched and mouth wide open",
    "soul_leaper": "{d}, leaps high into the air with claws raised to strike",
    "infernal_slime": "{d}, swells up and erupts a spray of molten lava",
    "forge_cultist": "{d}, lunges forward thrusting its spear hard",
    "ash_archer": "{d}, draws the bow fully back and looses a glowing ember arrow",
    "soulforge_mage": "{d}, thrusts its hand forward and blasts the violet soul orb as a bolt of energy",
    "lava_hound": "{d}, leaps forward with jaws wide open and molten sparks flying",
    "forge_sentinel": "{d}, braces behind its shield and stabs its spear forward",
    "forge_titan": "{d}, raises the huge forge hammer overhead and slams it down, molten sparks bursting",
}
TAIL = ", big body motion, same character, same colours, hand-painted with bold ink outlines, static camera, plain flat grey background"


def specific(ids):
    for eid in ids:
        out = os.path.join(ROOT, "tools", "_gen", f"atk3_{eid}")
        if os.path.exists(os.path.join(out, "f032.png")): continue
        n = i2v.run(os.path.join(ROOT, "art", "enemies", f"{eid}_0.png"), out, SPECIFIC[eid].format(d=CREATURES[eid]) + TAIL, 21, 512, 33)
        print(eid, n, flush=True)


def main(only):
    for eid, desc in CREATURES.items():
        if only and eid not in only: continue
        out = os.path.join(ROOT, "tools", "_gen", f"atk_{eid}")
        if os.path.exists(os.path.join(out, "f016.png")): continue
        prompt = (CAST if eid in BOSSES or eid in ("spore_shaman", "storm_wisp", "void_acolyte") else ACT).format(d=desc)
        n = i2v.run(os.path.join(ROOT, "art", "enemies", f"{eid}_0.png"), out, prompt, 3, 512, 17)
        print(eid, n, flush=True)


if __name__ == "__main__":
    if sys.argv[1:2] == ["retry"]: retry(sys.argv[2:])
    elif sys.argv[1:2] == ["specific"]: specific(sys.argv[2:] or list(SPECIFIC))
    else: main(sys.argv[1:])
