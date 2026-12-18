"""Rebuilds the NPC, training-dummy and structure sprites from their ComfyUI renders (tools/_gen) and gives them the detailed
Dead Cells-style pass (tools/deadcells_hero.style), blocks matched to the hero's on-screen pixel size.
Run: python tools/install_world.py"""
import os, subprocess, sys
sys.path.insert(0, os.path.dirname(__file__))
from PIL import ImageEnhance, Image
from cut_generated import cut
from deadcells_hero import style

ROOT = os.path.join(os.path.dirname(__file__), "..")
GEN = os.path.join(ROOT, "tools", "_gen")
PROPS = {"arch": 5, "banner": 17, "brazier": 5, "brazier2": 17, "candelabra": 5, "chest": 5, "column": 17, "column_ornate": 5,
         "crystal": 5, "flame_blue": 17, "gate": 5, "obelisk": 5, "portal": 17, "rune": 5, "statue": 17, "urn": 17}


def main():
    for npc in ("ferryman", "keeper"):
        im = style(cut(os.path.join(GEN, f"h_npcs_{npc}_5.png"), 450), 2)
        im.save(os.path.join(ROOT, "art", "npcs", f"{npc}_0.png"))
        ImageEnhance.Brightness(im).enhance(1.15).save(os.path.join(ROOT, "art", "npcs", f"{npc}_1.png"))   # player near
    d = style(cut(os.path.join(GEN, "h_dummy_5.png"), 520), 3)
    d.save(os.path.join(ROOT, "art", "npcs", "dummy_0.png")); d.save(os.path.join(ROOT, "art", "npcs", "dummy_1.png"))
    for name, seed in PROPS.items():
        style(cut(os.path.join(GEN, f"h_props_{name}_{seed}.png"), 256), 2).save(os.path.join(ROOT, "art", "props", f"{name}.png"))
    tree = os.path.join(ROOT, "art", "props", "tree.png")   # the Wager Tree is code-painted (tools/gen_tree.py), restyled in place
    subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "gen_tree.py")], check=True)
    style(Image.open(tree), 2).save(tree)
    print("npcs, dummy,", len(PROPS) + 1, "structures styled")


if __name__ == "__main__":
    main()
