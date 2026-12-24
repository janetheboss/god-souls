"""Key paintings of every enemy, summon and boss (SDXL, tools/comfy/sdxl.py): one new picture each, facing right, cut out.
Their movement frames are animated from the picked key (tools/comfy/gen_foe_moves.py), so a creature never changes design.
Candidates: tools/_gen/foes/<id>__<take>.png.   Run: python tools/comfy/gen_foes.py [id ...]   (TAKES=2, FROM=0)
"""
import os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sdxl

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "foes")
VIEW = "(full body, feet visible:1.2), (side view, body turned in profile facing right:1.35), menacing combat stance"
NEG = "(front view, facing the viewer:1.2), facing left, back view, cropped, close-up, portrait, multiple characters, two people, base, pedestal, scenery, floor"
ENEMY = {
    "ash_thrall": "an undead swordsman, rotting skull face under a rusted chainmail cowl, ragged dark crimson robe, holding a curved rusty scimitar",
    "cinder_archer": "a hooded fire cultist archer in charred dark red leather and rags, drawing a black bow with a burning arrow",
    "gate_hound": "a gaunt demonic hellhound, black burnt hide with glowing ember cracks, exposed ribs, spiked iron collar, snarling jaws, four legs",
    "chain_warden": "a massive brute jailer in black spiked plate armour, heavy chains wrapped round huge fists, horned iron helm with faint red eyes",
    "soul_wraith": "a floating hooded spectral wraith of tattered dark violet shrouds, bony clawed hands, skull face with pale violet glow, no legs",
    "cursed_sentinel": "a hulking hollow suit of tarnished bronze plate armour, tall pointed helm, tower shield and heavy mace, faint green light inside",
    "spawnling": "a small hunched demon imp with raw dark red skin, bone spines on its back, oversized claws, needle teeth, crouching",
    "soul_leaper": "a crouching four legged chitinous demon beast, dark purple black carapace, long scythe like forelegs, faint violet veins, ready to leap",
    "infernal_slime": "(a legless shapeless slime blob:1.5) of oozing magma and black crust, a low wide puddle shaped mound with one huge toothed maw and small burning eyes, dripping lava, no limbs, no body",
    "voidbeast": "a huge hunched black furred demon beast with long arms, bone mask face, curled horns, dark violet smoke rising from its back",
    "forge_cultist": "a forge cultist in black and dark red robes with iron shoulder plates, iron half mask, holding a long hooked glaive",
    "ash_archer": "a skeletal archer in a ragged dark crimson hood and burnt leather armour drawing a horn bow",
    "lava_hound": "a stocky demonic hound of cracked black volcanic rock with molten orange seams, burning mane, heavy jaws, four legs",
    "forge_sentinel": "a tall skeletal knight in scorched bone grey plate armour with a tattered dark red cape holding a huge notched greatsword",
    "soulforge_mage": "a gaunt forge sorcerer in dark red and black robes with an iron crown, holding a burning violet soul flame in one raised hand",
    "thorn_crawler": "a giant armoured beetle insect with a thorny black and dark red carapace, huge mandibles, six spiked legs, side view",
    "spore_shaman": "a hunched swamp shaman overgrown with fungus, mushroom cap hood, moss rags, bone talismans, holding a crooked staff with a green glow",
    "root_stalker": "a humanoid creature of twisted dead roots and bark, antler like branches, hollow glowing green eyes, long clawed wooden arms",
    "bramble_brute": "a colossal hunched tree troll monster, (body made of black twisted thorn branches and bark:1.4), dark moss mane, glowing red sap in the cracks, enormous root fists, no skin",
    "astral_sentinel": "a fallen holy knight in weathered white and tarnished gold plate armour, closed visor helm with a broken halo, holding a longsword",
    "storm_wisp": "(a ghost made of dark storm cloud:1.4), a screaming pale skull face inside swirling black thunder clouds, pale blue lightning bolts, body fading into a trailing wisp of smoke below, no legs, no clothes",
    "gilded_lancer": "a skeletal lancer in tarnished gold and dark blue armour, holding a long ornate lance pointed forward",
    "seraph_knight": "a fallen winged seraph knight in battered silver plate armour with ragged grey feathered wings, holding a heavy halberd",
    "void_acolyte": "a hooded void acolyte in black and deep violet robes, faceless dark hood, holding a swirling dark violet energy sphere",
    "throne_guard": "a royal guard in black and dark crimson plate armour with gold trim, closed helm, tall spear and kite shield",
    "shade_stalker": "a slender shadow assassin of black smoke and rags with one burning red eye, holding a long crimson scythe",
    "fallen_champion": "a fallen champion in dark gold trimmed plate armour, horned skull helm, black cape, holding a burning greatsword",
}
ALLY = {
    "bat": "a large dark violet vampire bat in flight, leathery wings spread, side view",
    "crow": "a black raven in flight with a faint pale blue ghostly glow, wings spread, side view",
    "dread_knight": "an undead death knight in black and dark red plate armour raising a longsword",
    "executioner": "a black armoured executioner in smooth dark steel plate with green glowing seams, holding a tall straight sword",
    "fox": "a spectral dark fox with faint green glowing eyes and smoky tail, prowling, four legs, side view",
    "guardian": "(a faceless stone and iron statue golem:1.4), body built of cracked black boulders bolted together with iron bands, green glowing runes carved in the chest, huge block fists, no skin, no flesh",
    "hound": "a lean scarred grey war hound with a spiked iron collar, running, four legs, side view",
    "imp": "a small dark red winged demon imp with curved horns, hovering, claws out",
    "soldier": "an undead skeleton soldier in rusted armour with a green ghost flame in its skull, holding a sword",
    "succubus": "a horned demon sorceress in full black and crimson armoured robes with dark wings, casting violet magic",
    "void_lord": "a towering hooded void lord in long black robes, faceless hood with violet glow, clawed hands",
    "wraith": "a floating hooded skeletal wraith in torn dark teal shrouds, skeletal hands reaching, pale violet eyes, no legs",
}
BOSS = {
    "gate_warden": "a hulking giant jailer knight in thick battered black iron plate armour, (head is a huge square iron padlock helm with a glowing orange keyhole:1.3), "
                   "(gripping a long heavy two handed iron poleaxe:1.3), heavy chains and big keys hanging from his belt, dark red tabard",
    "forge_titan": "a colossal infernal forge titan boss of black iron and cracked obsidian, a roaring furnace in its chest, smoking chimney stacks "
                   "on its shoulders, horned iron skull head, holding an enormous glowing forge hammer",
    "heart_tree": "a towering corrupted treant boss of black rotten bark and thorns, crown of dead antler branches, a hollow chest with a burning "
                  "crimson heart inside, long clawed wooden arms, root legs, sickly green eyes",
    "storm_archon": "a towering fallen archangel boss in ornate tarnished gold and dark steel armour, faceless crowned helm, huge ragged grey feathered "
                    "wings, broken halo, holding a long crackling lightning spear",
    "god_king": "a towering undead god king boss in black and gold armour with a long tattered crimson and violet royal cape, crown of tall black thorns, "
                "rotting golden skull mask, holding a long black sceptre staff with a violet burning orb",
}
# sixteen more, three to a theme with the five above; most of them float, crawl or stand rooted, so they do not all move alike
BOSS2 = {
    "cinder_widow": "a gigantic demonic spider boss of black cracked volcanic chitin with molten orange seams, eight long armoured spiked legs, a swollen glowing ember abdomen, a cluster of burning eyes, huge mandibles, side view",
    "pyre_saint": "(a burning skeletal martyr saint hovering in the air:1.3), wrapped in long tattered flaming robes that end in fire instead of legs, a tall iron crown of burning candles, broken chains hanging from both wrists, arms spread wide, charred black bones glowing orange, huge flames rising behind",
    "bellows_drake": "a massive low slung wingless dragon boss of black iron scales and leather bellows ribs, four thick clawed legs, a furnace glowing deep in its open throat, iron rivets, smoking vents along the spine, long heavy tail, side view",
    "brass_magistrate": "(a floating clockwork judge automaton:1.3) of tarnished brass and black iron, a tall narrow metal judge's mask, a chest of turning gears, (a long ragged black robe hanging down with nothing below it, no legs, no feet:1.4), holding big iron weighing scales in one raised hand, large toothed gears floating behind its shoulders",
    "antlered_hunger": "a towering gaunt wendigo monster boss, a bleached deer skull head with enormous branching antlers, emaciated black furred body, very long arms with bone claws, hunched on two hoofed legs, moss and rags hanging",
    "rot_matron": "a colossal bloated swamp toad demon boss covered in fungus and mushrooms, warty dark green hide, wide gaping mouth with a long tongue, glowing sickly yellow spore sacs on the back, thick crouching legs, side view",
    "eclipse_oracle": "(a floating faceless seer in long flowing midnight blue robes:1.3), a black eclipsed sun disc with a thin golden corona in place of the head, many thin arms holding small moons, no legs, silver star embroidery, robe fading into mist",
    "comet_serpent": "a huge long celestial serpent dragon boss floating coiled in the air, dark indigo scales with glowing star constellations, silver mane, horned dragon head with open jaws, no legs, tail trailing blue light, side view",
    "mirror_queen": "(a floating ghostly pale queen in a black and crimson gothic high collared gown:1.2), a tall crown of broken mirror shards, a cracked porcelain mask, large floating shards of mirror around her, long torn train instead of legs",
    "headsman": "a gigantic executioner boss in a black leather hood and blood stained iron plate, bare scarred arms wrapped with chains, holding a colossal guillotine blade axe with both hands, a belt of keys and skulls",
    "abyss_priest": "a hulking deep sea priest boss with an anglerfish head, a glowing lure hanging before its toothed jaws, barnacle covered dark teal robes, fins and tentacles under the robe instead of legs, holding a tall coral crozier staff",
    "tidebound_hydra": "(a hydra with three long serpent necks and three snarling dragon heads:1.4) rising out of one thick coiled scaly body in a low mound, dark sea green wet scales, glowing teal spots, no legs, no arms, whole creature centered with empty space around it, side view",
    "casket_saint": "(a huge ornate black iron coffin walking on six long skeletal spider legs:1.4), the coffin lid half open with a mummified crowned saint inside reaching out, candles melted on top, hanging bones and prayer chains, side view",
    "rime_colossus": "a colossal hulking golem boss built of jagged blue glacier ice and frozen black rock, icicle beard, huge ice block fists, deep blue glow in the cracks and eyes, frozen swords stuck in its back",
    "pale_huntress": "a tall undead ice huntress boss, (fully covered in thick white wolf furs, heavy frosted steel plate armour and a long dark blue cloak:1.4), a hood with an antler circlet, a pale skull mask, hovering on trailing frozen mist, holding a huge longbow made of ice",
    "frozen_choir": "(three ghostly hooded skeleton monks standing pressed close together shoulder to shoulder:1.4), skull faces with open singing mouths, long heavy frosted pale blue ice robes covering everything down to the ground, icicles hanging from their wide sleeves and hems, cold blue light glowing inside the hoods, (full body from hood to hem, seen from far away:1.3)",
}
# made to be modelled (gen_3d.py): seen from the front, limbs clear of the body. Four to each of the four last places, and two bosses.
FRONT = "(full body, whole figure from head to feet visible, seen from a distance:1.3), (front view, facing the viewer, symmetrical stance, arms held away from the body:1.35), menacing"
FRONT_NEG = "back view, side view, cropped, close-up, portrait, multiple characters, two people, base, pedestal, scenery, floor, crossed arms, thin floating particles, smoke clouds, text, crucifix, christian cross, necklace"
NEW = {
    "plague_doctor": "a gaunt plague doctor in a long stained black leather coat with a wide brimmed hat and a long bone bird beak mask, belt of glowing sickly green flasks, one flask raised in a gloved hand",
    "lantern_ghoul": "a bloated grey ghoul in rags, swollen belly glowing yellow green from inside through cracked skin, an iron gas lantern chained around its neck, long arms with claws",
    "carrion_rat": "a giant mangy plague rat monster standing on four legs, bald scabby dark hide, exposed ribs, long yellow teeth, glowing yellow eyes, thick tail, facing the viewer",
    "toll_warden": "a massive hunched undead bell ringer in rusted iron armour, (a huge cracked bronze church bell worn over its head and shoulders:1.4), thick arms, holding a heavy iron bell hammer",
    "prism_watcher": "(a single giant floating eyeball monster:1.4) armoured in jagged violet amethyst crystal shards like a crown all around it, glowing violet iris, short crystal spikes hanging below, no body, no legs",
    "rift_walker": "a tall slender faceless void assassin wrapped in black cloth bands with glowing violet cracks across the body, two long curved crystal blades growing from its forearms",
    "gale_gargoyle": "a muscular grey stone gargoyle demon with horns and big folded stone bat wings, cracked granite skin, clawed hands and feet, glowing pale violet eyes, standing",
    "geode_golem": "(a massive headless golem built of rough grey boulders and slabs of stone:1.5), a big glowing violet amethyst crystal geode in the middle of the chest, clusters of tall purple crystal spikes growing out of both shoulders and the back, huge block shaped stone fists, stone block legs, no face, no head, no skin, no muscles",
    "spine_spitter": "a hunched hairless flesh demon with raw dark red hide, a mane of long white bone quills on its back and shoulders, no eyes, wide round mouth full of needle teeth, long arms",
    "brood_bearer": "a hunched flesh hag monster carrying a huge cluster of glowing dark red egg sacs on its back, tattered hide robe, long bony arms, hooked fingers, sunken face",
    "blood_leech": "(a gigantic segmented parasitic worm monster standing upright like a pillar:1.4), rough dark red armoured ring segments with short black spines, the whole top is (one round gaping lamprey maw packed with rings of long bone teeth:1.5) facing the viewer, thick coiled tail as a base, eyeless, limbless, horrifying",
    "stitched_ogre": "a gigantic fat ogre sewn together from patches of grey and red hide with thick black stitches and iron staples, small head sunk between the shoulders, iron cleaver for a right hand, chains, leather apron",
    "candle_monk": "(small full figure standing with bare feet on the ground, seen from far away:1.4), a gaunt undead monk in a simple long brown hooded habit with a rope belt, thick melted pale yellow candle wax running down over the hood and shoulders, (five lit candles stuck in the wax on top of the hood:1.4), empty glowing eye holes, both hands held out to the sides holding small orange flames, no necklace, no jewellery",
    "ink_wraith": "a spectral scholar made of dripping black ink, ragged black robe dissolving into ink below, pale paper mask face with written lines, long ink clawed fingers",
    "tome_mimic": "(a monstrous giant old leather book standing open like a mouth:1.4), rows of sharp teeth along the pages, a long red tongue, glowing orange eye on the cover, iron corners, four short clawed legs",
    "iron_scribe": "a tall automaton scribe of black iron and brass, a narrow helmet with a glowing orange slit, long robe of iron plates, six thin mechanical arms each ending in a sharp steel quill",
}
NEW_BOSS = {
    "carrion_regent": "a towering vulture headed plague king boss, bald wrinkled vulture head with a hooked beak and a crooked iron crown, huge black feathered cloak spread like wings, rotten green velvet robe, holding a tall staff with a smoking iron censer",
    "bell_tyrant": "a colossal undead giant boss in cracked verdigris bronze plate armour, (its whole head is a huge ancient cathedral bell with a glowing green crack:1.4), chains and small bells hanging from both arms, massive fists",
    "thousand_eye": "(a colossal floating sphere of dark flesh covered with many glowing violet eyes boss:1.4), one gigantic eye in the middle, a broken ring of black stone and amethyst crystal spikes around it, thick tentacles hanging below, no legs",
    "gravewing": "a skeletal wyvern dragon boss standing, huge spread tattered bone wings, amethyst crystals growing out of its spine and skull, horned dragon skull head, two clawed hind legs, long bone tail, front view",
    "hungering_maw": "(a colossal mound of dark red living flesh boss with one enormous vertical gaping mouth full of teeth in the middle:1.4), four thick tentacle arms with bone hooks, many small eyes, rooted base of flesh folds, no legs",
    "stitched_king": "a colossal undead butcher king monster, bloated rotting grey green flesh covered in thick black stitches, (a tall spiked rusty iron crown:1.3) on a stitched sack hood with glowing red eye holes, (a long heavy dark leather butcher apron stained dark red covering chest and legs down to the ankles:1.4), huge iron meat hooks in place of both hands, (two extra skeletal arms rising from behind the shoulders:1.3), iron chains, boots",
    "blind_archivist": "a towering robed skeletal librarian boss, bandaged eyes, tall mitre made of stacked old books, long dark green and gold robe reaching the ground, six long thin arms holding open burning books, chains with keys",
    "wax_matriarch": "a towering boss woman of melting pale yellow wax in a long heavy flowing wax gown reaching the ground, veil of dripping wax covering her face, tall crown of dozens of burning candles, long dripping wax fingers",
    "sun_king": "a towering mummified desert king boss, (smooth golden funeral face mask with glowing amber eyes:1.5), (striped blue and gold cloth headdress falling on both shoulders:1.5), body and arms wrapped in old torn linen bandages, wide golden collar, long pleated linen skirt with a golden apron down to the ankles, holding a tall golden hooked staff in one hand",
    "ossuary_giant": "(a colossal hulking giant built entirely of piled up old bones and skulls boss:1.4), massive ribcage with a glowing amber fire inside, one huge horned beast skull for a head, enormous fists made of skulls, thick legs of bundled thigh bones",
    "sirocco": "(a colossal faceless sand elemental monster:1.4), body built of cracked floating sandstone boulders and slabs with blazing amber light shining out between them, a headless hunched rock torso with one burning amber core in the chest, enormous arms of broken rock slabs with stone claws, (below the waist only a tall cone of heaped flowing sand, no legs:1.5), not human",
    "red_cardinal": "a towering vampiric high priest boss in immense heavy blood red and black velvet robes reaching the ground, tall pointed red mitre with gold thorns, gaunt pale skull like face, long bony fingers, holding a large golden chalice overflowing with blood in one hand and a tall gold staff topped with a spiked crown in the other",
    "thorn_abbess": "a towering faceless iron abbess monster boss, (her whole lower body is a massive solid bell shaped iron maiden casket of riveted black iron plates and rusty spikes reaching the ground:1.6), broad iron shoulder plates over a dark crimson heavy cloth mantle covering chest and neck, a blank smooth iron mask with two narrow glowing red eye slits under a heavy black iron veil hood, (a great round halo of thick iron thorns behind her head:1.4), thick arms in black iron sleeves with spikes, iron gauntlets",
    "grand_organist": "a towering undead lich boss completely wrapped in (a thick heavy black velvet robe with huge wide sleeves and a long crimson sash, falling in solid folds straight to the ground:1.5), very high stiff crimson collar behind the head, large pale horned skull with glowing red eyes, big thick bony claw hands held away from the body, golden embroidery",
    "lantern_jaw": "(a colossal hulking deep sea anglerfish monster standing upright on two thick legs boss:1.3), (a long bent stalk growing from its forehead with a big glowing cyan lantern bulb hanging at its end:1.7), enormous wide jaw with long thin translucent needle teeth, small pale blind eyes, black slimy skin with rows of glowing cyan spots, thick arms with claws, realistic horror",
    "geode_queen": "a towering queen boss grown entirely from raw glowing turquoise crystals and dark rock, (her wide bell shaped gown is a mass of huge sharp crystal shards and geode clusters reaching the ground:1.6), a crown of long radiating crystal spires, a smooth faceless crystal mask, thick crystal clusters on both shoulders, long stone arms held away from the body, hands of crystal",
    "moth_empress": "a towering moth empress boss, (two pairs of huge spread pale moth wings with glowing cyan eye patterns:1.3), thick white fur collar, long feathery antennae, black insect mask face with large glowing cyan eyes, long heavy robe of grey silk reaching the ground, four thin dark arms, front view",
}
ALL = {**ENEMY, **ALLY, **BOSS, **BOSS2, **NEW, **NEW_BOSS}


def main(only):
    takes, frm = int(os.environ.get("TAKES", "2")), int(os.environ.get("FROM", "0"))
    todo = [(k, t) for k in ALL for t in range(frm, takes) if not only or k in only]
    for i, (k, t) in enumerate(todo):
        out = os.path.join(OUT, f"{k}__{t}.png")
        if os.path.exists(out):
            continue
        if k in NEW or k in NEW_BOSS:
            sdxl.t2i(out, f"{ALL[k]}, {FRONT if k != "sirocco" else FRONT.replace("whole figure from head to feet visible", "whole figure visible")}", seed=zlib.crc32(k.encode()) % 100000 + t * 977, w=1024, h=1024 if k in ("carrion_rat", "gravewing", "tome_mimic", "prism_watcher", "thousand_eye", "moth_empress") else 1152, cut=True, neg=FRONT_NEG + (", legs, feet, knight, human, man, face, beard, clothes, turban" if k == "sirocco" else ", human, man, suit, tie, hat, photo, bare ribs, bare legs, thin" if k == "grand_organist" else ", tight clothes, breasts, bodice, corset, bare legs, legs, pretty woman, human face, skin" if k == "thorn_abbess" else ""))
            print(f"{i + 1}/{len(todo)} {k} {t}", flush=True)
            continue
        wide = any(w in ALL[k] for w in ("side view", "coffin", "hound", "four legs", "beetle", "in flight", "wings", "lance ", "bow"))
        sdxl.t2i(out, f"{ALL[k]}, {VIEW}", seed=zlib.crc32(k.encode()) % 100000 + t * 977, w=1024 if wide else 896, h=1024 if wide else 1152, cut=True, neg=NEG)
        print(f"{i + 1}/{len(todo)} {k} {t}", flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
