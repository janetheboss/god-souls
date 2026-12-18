"""Installs the Hades-style ComfyUI renders (tools/comfy/gen_hades.py) as enemy/boss sprites: each pick is cut from its flat
background (tools/cut_generated.py) and written to art/enemies/<id>_0..3.png (one painted pose; CreatureArt animates the
anticipation, strike, bob and hurt flash in code). Bosses are cut taller so the boss scale (hit_radius * 6/250 * 0.25) shows
them at ~2x the hero. Run: python tools/install_hades.py [id ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from cut_generated import cut

ROOT = os.path.join(os.path.dirname(__file__), "..")
GEN = os.path.join(ROOT, "tools", "_gen")
OUT = os.path.join(ROOT, "art", "enemies")
# id -> chosen seed
PICK = {"thorn_crawler": 5, "spore_shaman": 5, "root_stalker": 5, "bramble_brute": 17, "astral_sentinel": 5, "storm_wisp": 5,
        "gilded_lancer": 17, "seraph_knight": 5, "void_acolyte": 5, "throne_guard": 17, "shade_stalker": 5, "fallen_champion": 5,
        "heart_tree": 5, "storm_archon": 5, "god_king": 5,
        "ash_thrall": 5, "cinder_archer": 5, "gate_hound": 41, "chain_warden": 5, "soul_wraith": 5, "cursed_sentinel": 5,
        "spawnling": 5, "soul_leaper": 5, "infernal_slime": 5, "voidbeast": 17, "gate_warden": 41,
        "forge_cultist": 5, "ash_archer": 5, "soulforge_mage": 17, "lava_hound": 17, "forge_sentinel": 5, "forge_titan": 17}
BOSS_H = {"heart_tree": 690, "storm_archon": 880, "god_king": 720, "gate_warden": 830, "forge_titan": 760}   # source px so the boss lands ~190 px tall on screen


def install(eid, seed):
    im = cut(os.path.join(GEN, f"h_creatures_{eid}_{seed}.png"), BOSS_H.get(eid, 256))
    for k in range(4):
        im.save(os.path.join(OUT, f"{eid}_{k}.png"))
    return im.size


if __name__ == "__main__":
    for eid, seed in PICK.items():
        if len(sys.argv) > 1 and eid not in sys.argv[1:]: continue
        print(eid, install(eid, seed))
