"""Hades-inspired renders through the local ComfyUI (Wan 2.2 5B, one frame): bold dark ink outlines, hand-painted, saturated colour,
strong rim light, three-quarter top-down view, in the game's red/black/gold palette. One isolated subject per render on flat grey.
Raw renders: tools/_gen/h_<kind>_<id>_<seed>.png. Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hades.py [props|creatures] [id ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v
from gen_props import ITEMS as PROPS

OUT = os.path.join(os.path.dirname(__file__), "..", "_gen")
LOOK = ("in the style of a hand-painted isometric action roguelike, bold dark ink outlines, vibrant saturated colours, strong rim light, "
        "painterly cel shading, Greek underworld dark fantasy, three-quarter top-down view, single subject, full body, centered, "
        "isolated on a plain flat dark grey background, high detail game sprite")
NEG = ("blurry, photo, 3d render, text, watermark, multiple subjects, cropped, cut off, frame, border, floor, ground, scenery, "
       "background details, shadow, deformed, extra limbs")
CREATURES = {
    "thorn_crawler": "a giant thorned beetle-scorpion beast of black bark and crimson thorns, facing right",
    "spore_shaman": "a hunched fungal shaman with a glowing green mushroom cap hood and a gnarled staff, facing right",
    "root_stalker": "a lean wooden dryad warrior made of twisted roots holding a thorn club, facing right",
    "bramble_brute": "a huge hulking brute covered in bramble armour and moss, massive fists, facing right",
    "astral_sentinel": "a tall celestial sentinel in white and gold plate armour with a glowing halo and a star spear, facing right",
    "storm_wisp": "a floating crackling blue lightning spirit with a mask-like face and trailing storm wisps",
    "gilded_lancer": "a charging gilded knight with a long golden lance and blue cape, facing right",
    "seraph_knight": "a winged seraph knight in silver and gold armour with feathered wings and a holy sword, facing right",
    "void_acolyte": "a hooded void cultist in black and purple robes casting violet void magic, facing right",
    "throne_guard": "an armoured black and crimson royal guard with a tower shield and halberd, facing right",
    "shade_stalker": "a lean shadow assassin wreathed in black smoke with glowing red eyes and twin blades, facing right",
    "fallen_champion": "a towering fallen champion in cracked black and gold armour with a burning greatsword, facing right",
    "heart_tree": "a colossal corrupted tree monster with a glowing crimson heart in its trunk and grasping root arms",
    "storm_archon": "a giant storm archon god in gold armour with lightning wings and a thunderbolt spear, facing right",
    "god_king": "a colossal fallen god-king on foot in blackened gold armour with a crimson cape, a burning crown and a great sceptre, facing right",
    # floor 1 (designs from the supplied Floor 1 boards) and its boss
    "ash_thrall": "a hooded ash-grey cultist thrall in tattered crimson robes holding a curved blade, facing right",
    "cinder_archer": "a hooded cultist archer in black and crimson robes drawing a bow with a burning arrow, facing right",
    "gate_hound": "a lean infernal hellhound with cracked black hide, glowing ember veins and a fiery mane, facing right",
    "chain_warden": "a hulking abyssal brute in heavy black armour with chains wrapped around its fists, facing right",
    "soul_wraith": "a ghostly hooded purple soul wraith with trailing spectral tatters and glowing eyes",
    "cursed_sentinel": "an undead cursed knight in rusted black plate armour with a tower shield and a sword, facing right",
    "spawnling": "a small horned red imp spawnling with claws and a spiked tail, facing right",
    "soul_leaper": "a lean crouching demon leaper with long clawed limbs and glowing violet eyes, facing right",
    "infernal_slime": "a bubbling blob of molten lava slime with a dark crust and glowing eyes",
    "voidbeast": "a huge shadowy void wolf beast with violet glowing cracks and wisps of black smoke, facing right",
    "gate_warden": "a towering armoured warden of the sealed gate in black and crimson plate with a red cape and a giant stone war hammer, facing right",
    # floor 2, the Eternal Forge (designs from the supplied Floor 2 board) and its boss
    "forge_cultist": "a hooded forge cultist in black and crimson robes with bronze armour plates holding a spear, facing right",
    "ash_archer": "a hooded ash archer in dark crimson robes drawing a bow with a glowing ember arrow, facing right",
    "soulforge_mage": "a hooded soulforge mage in crimson robes channeling a swirling violet soul orb in one hand, facing right",
    "lava_hound": "a lean lava hound with black volcanic hide split by glowing molten cracks and a burning mane, four legs, facing right",
    "forge_sentinel": "an armoured forge sentinel knight in black and bronze plate with a crimson cape, a tall shield and a spear, facing right",
    "forge_titan": "a colossal forge titan in blackened molten-cracked armour with horns, a red cape and a huge glowing forge hammer, facing right",
}


NPCS = {
    "ferryman": "a tall gaunt skeletal ferryman god of the river of the dead in a tattered teal-black hooded cloak, holding a long oar-staff with a glowing soul lantern, facing right",
    "keeper": "an elegant gambler god in a deep crimson and black robe with a golden mask, holding golden scales and a deck of cards, gold jewellery, facing right",
}


def main(kind, only):
    os.makedirs(OUT, exist_ok=True)
    items = {"props": PROPS, "npcs": NPCS}.get(kind, CREATURES)
    for name, desc in items.items():
        if only and name not in only: continue
        for seed in (5, 17):
            p = os.path.join(OUT, f"h_{kind}_{name}_{seed}.png")
            if os.path.exists(p): continue
            i2v.t2i(p, f"{desc}, {LOOK}", seed=seed, w=512, h=640, neg=NEG); print(p, flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
