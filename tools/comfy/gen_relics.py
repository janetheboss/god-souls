"""Realistic painted renders of every relic and the seven altar weapons, through the local ComfyUI (Wan 2.2 5B, one frame).
Raw renders (item on black) go to tools/_gen/real/<id>.png; tools/compose_real_icons.py turns them into game art.
Skips renders that already exist, so it can be stopped and rerun. Run: python tools/comfy/gen_relics.py [id ...]
"""
import os, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import i2v
from paint_relics import relics, h, CULTURE_METAL

OUT = os.path.join(HERE, "..", "_gen", "real")
STYLE = "game asset, realistic digital painting, highly detailed, dramatic rim light, isolated on pure black background"
LONG = "lying horizontally, the entire weapon visible from end to end"
NEG = ("text, watermark, letters, hand, person, face, body, mannequin, blurry, cartoon, pixel art, frame, border, "
       "multiple objects, reflection, floor, cropped, cut off, modern")
NEG_FLAT = ", coin, medallion, shield, emblem"   # Wan draws armour as a round emblem unless told not to
CULTURE = {"Greek": "ancient Greek, meander key pattern", "Norse": "Viking Norse, knotwork engraving", "Egyptian": "ancient Egyptian, hieroglyph inlay",
           "Irish": "Celtic, interlace knots", "Arthurian": "medieval Arthurian, heraldic", "Hindu": "ancient Indian temple filigree",
           "Indian": "ancient Indian temple filigree", "Vedic": "ancient Indian temple filigree", "Japanese": "Japanese, lacquer and silk cord",
           "Aztec": "Aztec, jade and obsidian", "Slavic": "Slavic, carved solar signs", "Sumerian": "Sumerian, lapis lazuli",
           "Arabian": "Arabian, arabesque", "Javanese": "Javanese, wavy kris pattern", "French": "Carolingian, gilded",
           "Old": "Anglo-Saxon, garnet cloisonne", "North": "Native North American, feathers and turquoise", "Gaulish": "Gaulish Celtic",
           "Babylonian": "Babylonian", "Persian": "Persian, arabesque", "Chinese": "ancient Chinese, cloud motifs", "Finnish": "Finnish runic"}
RARITY = {"common": "plain and worn, simple",
          "rare": "fine craftsmanship, set with a blue sapphire",
          "epic": "ornate, set with a small glowing purple amethyst",
          "set": "ornate, set with a small glowing green emerald",
          "legendary": "legendary masterwork with gold filigree and one small glowing orange gem"}
KIND = {"ring": "fantasy finger ring", "amulet": "fantasy amulet pendant on a chain", "head": "medieval fantasy helmet, front three-quarter view",
        "torso": "knight's plate armor breastplate with shoulder pauldrons, shaped like a human torso, front view", "arm": "single armored gauntlet glove with forearm bracer, fingers visible",
        "pants": "medieval fantasy ornate belt with a large buckle", "legs": "pair of medieval fantasy armored boots, front three-quarter view"}
WEAPON = {"sword": "ornate longsword", "spear": "ornate war spear", "hammer": "ornate two-handed war hammer", "bow": "ornate recurve longbow",
          "gun": "ornate gothic flintlock pistol in side view", "daggers": "pair of crossed ornate daggers", "claws": "single armored metal glove gauntlet with four long curved steel claw blades extending from the knuckles"}
LONG_KIND = ("sword", "spear", "hammer", "bow")
NOUNS = [("trident", "a trident"), ("prong", "a trident"), ("axe", "a battle axe"), ("club", "a great studded club"), ("kanabo", "an iron studded club"),
         ("mallet", "a war mallet"), ("mace", "a heavy flanged mace"), ("chakra", "a spinning bladed war disc"), ("disc", "a bladed war disc"),
         ("vajra", "a golden thunderbolt sceptre"), ("keraunos", "a crackling thunderbolt"), ("feather", "a great feather crackling with lightning"),
         ("spark", "a pistol wreathed in fire"), ("fire of", "a pistol wreathed in fire"), ("bolt of", "a pistol with a lightning stone"),
         ("sickle", "a sickle blade"), ("harpe", "a curved sickle-sword"), ("kris", "a wavy-bladed kris dagger"), ("mistletoe", "a dagger carved from mistletoe wood"),
         ("athame", "a ritual black-handled dagger"), ("hide of", "knight's breastplate shaped like a human torso with a lion pelt over the shoulders, front view"), ("pelt", "leather armor chest piece with a wolf pelt over the shoulders, front view"), ("fleece", "knight's breastplate shaped like a human torso with a golden ram fleece draped over the shoulders, front view"),
         ("crown", "a crown"), ("circlet", "a circlet"), ("hood", "a hooded cowl"), ("veil", "a dark veil headdress"), ("mask", "a mask"),
         ("sandal", "winged sandals"), ("buskin", "laced hunting boots"), ("cloak", "a cloak"), ("robe", "a robe"), ("tunic", "a tunic"),
         ("torc", "a twisted torc necklace"), ("valknut", "a valknut pendant"), ("scarab", "a scarab beetle amulet pendant on a chain"), ("eye of", "an eye amulet")]
ALTAR = {   # the seven altar weapons, in the hero's palette
    "pick_sword": "ornate longsword, blackened steel blade, gold crossguard, red leather grip, ruby pommel",
    "pick_spear": "ornate war spear, long leaf-shaped blackened steel blade, gold collar, dark wooden shaft, red tassel",
    "pick_hammer": "medieval war hammer weapon with a huge heavy rectangular blackened steel hammer head like a sledgehammer, gold bands, long wooden handle",
    "pick_bow": "wooden recurve longbow weapon shaped like a letter D, curved dark wood limbs with gold tips, straight taut glowing red bowstring",
    "pick_gun": "ornate gothic flintlock pistol in side view, long engraved blackened barrel, gold inlay, dark wooden grip",
    "pick_daggers": "pair of crossed ornate curved daggers, blackened steel, gold hilts, red grips",
    "pick_claws": "armored metal glove gauntlet with four long curved steel claw blades extending from the knuckles like a beast's claws, gold knuckle plates",
}


# The nine set-equipment sets: each piece is drawn in its set's own look (GAME_DESIGN.md "Equipment sets").
SET_LOOK = {
    "holy": "ivory and bone with aged gold decorations, sacred cloth, skeletal details, a broken golden halo motif, faint golden holy glow",
    "dragon": "emerald green dragon scales, horns and claws, organic armour with vines and enchanted emeralds, volcanic stone and dark bronze, glowing molten orange cracks",
    "demon": "obsidian black and crimson, cursed leather, chains, horns, glowing violet demonic runes, light armour",
    "berserker": "black iron and charcoal steel, glowing crimson cracks, spikes and horns, cursed living armour",
    "cyber": "sleek black and gunmetal cybernetic armour, silver segmented plates, glowing electric blue circuits, exposed cables, red optical light",
    "metal": "black leather with metal spikes, chains and silver skulls, glowing red and purple energy, heavy metal style",
    "revenant": "massive black iron and dark steel, heavy chains, glowing crimson runes, violet and green spectral fire",
    "wildhunt": "dark green, brown and black layered leather, bronze animal decorations, glowing emerald runes, feathers, bones and claws",
    "tempest": "dark metal and silver, glowing blue and violet runes, wind and lightning energy, floating arrow fragments",
}
SET_KIND = {"pants": "pair of fantasy armored trousers with leg armour plates, front view", "arm_l": "single armored gauntlet glove with forearm bracer, fingers visible",
            "arm_r": "single armored gauntlet glove with forearm bracer, fingers visible", "legs": "pair of fantasy armored greaves and boots, front three-quarter view"}
SET_NOUN = {"g_storm_armr": "a quiver full of glowing arrows", "g_cyber_weapon": "katana with a glowing blue plasma blade",
            "g_demon_amulet": "fantasy amulet pendant on a chain", "g_metal_amulet": "fantasy amulet pendant on a chain shaped like a skull",
            "g_holy_head": "crown with a broken halo", "g_dragon_head": "horned dragon crown", "g_berserk_head": "enclosed monstrous horned helmet with glowing red eyes",
            "g_cyber_head": "cybernetic samurai helmet with a red visor", "g_metal_head": "spiked crown", "g_rev_head": "heavy iron crown",
            "g_hunt_head": "antlered hunter's crown", "g_storm_head": "storm crown", "g_demon_head": "horned crown",
            "g_holy_pants": "burial shroud cloth wrap skirt", "g_demon_pants": "dark robe skirt", "g_rev_pants": "iron shackles and chains",
            "g_dragon_ring": "fantasy finger ring with a serpent eye gem", "g_hunt_arml": "clawed leather gauntlet",
            "g_holy_armr": "single armored gauntlet glove clenched into a fist, bone knuckles", "g_cyber_ring": "fantasy finger ring, a single metal band",
            "g_metal_ring": "fantasy finger ring shaped like a skull, a single band", "g_storm_head": "ornate crown with lightning spikes"}


def set_prompt(r):
    noun = SET_NOUN.get(r["id"]) or (WEAPON[r["weapon"]] if r["kind"] == "weapon" else SET_KIND.get(r["kind"], KIND.get(r["kind"], "")))
    long = r["kind"] == "weapon" and r["weapon"] in LONG_KIND
    neg = NEG + ("" if r["kind"] in ("amulet", "ring") else NEG_FLAT)
    return f"{noun}, {LONG + ', ' if long else ''}{SET_LOOK[r['set']]}, {STYLE}", neg, (1024 if long else 512), (384 if long else 512)


def prompt(r):
    """(prompt, negative, width, height) for one relic: the object first, then its metal, rarity and culture."""
    if r["set"] in SET_LOOK:
        return set_prompt(r)
    culture = r["myth"].split(":")[0].split(" ")[0]
    deco = CULTURE.get(culture, "dark fantasy").split(",")[0]   # just the culture: its motifs make Wan draw a flat emblem
    name = r["name"].lower()
    noun = WEAPON[r["weapon"]] if r["kind"] == "weapon" else KIND[r["kind"]]
    for key, n in ([] if r["weapon"] in ("gun", "claws") else NOUNS):   # a gun or claw relic is always that weapon (names like Vajra drew sceptres)
        if key in name:
            noun = n
            break
    metal = CULTURE_METAL.get(culture, ["iron", "steel", "bronze", "silver"])
    metal = metal[h(r["id"], len(metal))]
    long = r["kind"] == "weapon" and r["weapon"] in LONG_KIND
    neg = NEG + ("" if r["kind"] in ("amulet", "ring") else NEG_FLAT)
    return f"{noun}, {LONG + ', ' if long else ''}{metal}, {deco} style, {RARITY[r['rarity']]}, {STYLE}", neg, (1024 if long else 512), (384 if long else 512)


def main(only):
    os.makedirs(OUT, exist_ok=True)
    jobs = []
    for k, v in ALTAR.items():
        long = k[5:] in LONG_KIND
        jobs.append((k, (f"{v}, {LONG + ', ' if long else ''}{STYLE}", NEG + NEG_FLAT, 1024 if long else 512, 384 if long else 512)))
    jobs += [(r["id"], prompt(r)) for r in relics()]
    for i, (key, (p, neg, w, hh)) in enumerate(jobs):
        out = os.path.join(OUT, key + ".png")
        if (only and key not in only) or (not only and os.path.exists(out)):
            continue
        t = time.time()
        i2v.t2i(out, p, seed=7 + h(key, 1000) + int(os.environ.get("SEED_OFFSET", "0")), w=w, h=hh, neg=neg)   # SEED_OFFSET re-rolls a miss
        print(f"{i + 1}/{len(jobs)} {key} {time.time() - t:.0f}s", flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
