"""The painted world (SDXL, tools/comfy/sdxl.py): ground plates, walls, abyss, props per floor, floor litter, the hub and its
people, the title. Candidates go to tools/_gen/world/<group>/<name>__<take>.png; tools/install_world_real.py installs the picks.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_world.py [group | group/name ...]   (TAKES=2, FROM=0)
"""
import os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sdxl

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "world")
TOP = "(flat stone floor texture:1.3), top-down photo straight down, the same ground covering the whole picture, evenly lit, game texture"
TOPNEG = "(walls:1.4), pit, room, ledge, border, stairs, horizon, perspective, sky, people, objects, furniture, vignette, circle, carpet"
P34 = "three-quarter view slightly from above"
# (w, h, cut, negative)
KIND = {"floor": (1344, 768, False, TOPNEG), "abyss": (1344, 768, False, "people, characters, text"), "wall": (1024, 1024, False, "people, skulls, window, door, sky, floor, perspective, objects, trees, arch, path, landscape"),
        "hazard": (1024, 1024, False, TOPNEG + ", bricks"), "prop": (832, 1024, True, "person, floor, scenery, multiple objects, christian cross, crucifix"),
        "runner": (640, 1536, False, "people, room, furniture, wall, folded, perspective"),
        "decal": (1024, 768, True, "scenery, room, person"), "npc": (832, 1216, True, "(cropped, close-up, portrait:1.4), multiple people, scenery, modern, crucifix, christian cross, jesus"),
        "scene": (1344, 768, False, "text, title, logo")}

JOBS = {
    "floor": {
        "0": "ancient cracked dark basalt flagstones of a ruined crypt hall, ash and grey dust in the joints, faint dried blood stains, worn uneven slabs, a few thin glowing ember cracks",
        "1": "blackened iron plates and scorched dark stone slabs of an infernal forge floor, rivets, soot, slag stains, a few thin glowing molten seams",
        "2": "dark damp forest ruin ground, broken mossy flagstones sunk in black soil, roots creeping between the stones, dead leaves, moss",
        "3": "weathered pale grey marble slabs of a ruined celestial citadel, cold blue grey tone, thin tarnished gold inlay lines, cracks, puddles of rain water",
        "4": "large square dark charcoal black stone floor tiles of a cursed throne hall, dusty and cracked, faint dark violet tint, dried blood stains",
        "6": "flooded ancient catacomb floor of worn grey green stone slabs, thin black water standing in the joints and hollows, slime, silt, small bone fragments",
        "7": "smooth flat sheet of old frosted blue grey ice covered with thin packed snow, fine hairline cracks, scuffs, matte, calm even surface, no rocks, no boulders, no tiles",
        "8": "natural volcanic cave ground of rough dark basalt rock, ash drifts, gravel, a few thin glowing ember cracks, uneven bare rock, no tiles",
        "5": "old worn brown grey stone flagstones of an underworld great hall lit by fire, dust, cracks, wax drips, warm brown tone",
    },
    "abyss": {
        "0": "a bottomless dark chasm seen from above, jagged basalt cliffs falling away, faint red ember glow and smoke far below, very dark",
        "1": "a deep pit seen from above with a slow river of molten metal far below, black iron scaffolds, smoke, very dark",
        "2": "a deep dark ravine seen from above, giant dead roots and thorns, green mist far below, very dark",
        "3": "a storm abyss seen from high above, dark thunder clouds with faint blue lightning far below, very dark",
        "6": "a flooded black cistern seen from above, still dark green water with drowned stone arches far below, mist, very dark",
        "7": "a deep glacier crevasse seen from above, blue ice walls falling away into darkness, very dark",
        "8": "a bottomless dark volcanic chasm seen from above, faint red glow far below, very dark",
        "4": "a void abyss seen from above, black rock shards drifting over swirling dark violet nebula mist, very dark",
    },
    "wall": {
        "0": "flat front view of an ancient crypt wall of large rough dark grey basalt blocks, ash stains, cracks",
        "1": "flat front view of a forge wall of soot black iron plates and dark bricks, heavy rivets",
        "2": "(flat stone block wall texture:1.4), straight on, rough dark grey green stone blocks filling the whole picture, patches of dark moss",
        "3": "(flat stone block wall texture:1.4), straight on, rows of weathered pale blue grey marble blocks filling the whole picture, cracks",
        "6": "(flat stone wall texture:1.4), straight on, ancient damp catacomb wall of dark grey green stone blocks with burial niches, slime stains, water marks",
        "7": "(seamless flat texture of blue grey glacier ice:1.5), close up, vertical ridges of frosted ice and dark rock, evenly lit, covering the whole picture edge to edge, no ground, no snow drift",
        "8": "(flat natural rock cliff texture:1.4), straight on, jagged vertical dark basalt cave rock filling the whole picture, cracks, ash, no bricks",
        "9": "(seamless flat texture of dark mossy rock:1.5), close up, cracked grey green stone with thick black roots and thorny vines growing across it, evenly lit, covering the whole picture edge to edge, no sky, no ground",
        "4": "(flat stone block wall texture:1.4), straight on, rows of black charcoal stone blocks filling the whole picture, cracks, faint violet tint",
    },
    "hazard": {
        "0": "molten magma surface with cooled black crust plates and glowing orange cracks",
        "1": "bubbling pool of molten slag metal, glowing yellow orange liquid with dark dross floating",
        "2": "dense tangle of black thorny brambles over toxic green glowing swamp water",
        "3": "wet dark metal plates crackling with blue lightning arcs, glowing blue electricity",
        "6": "dark stagnant green black water surface with slow ripples, slime and faint ghostly green glow below, no objects",
        "7": "thin cracked blue ice over dark freezing water, glowing pale blue cracks",
        "4": "swirling rift of dark violet void energy, black liquid with glowing purple veins",
    },
    "prop": {
        # hub
        "gate": f"a colossal closed gothic iron double gate in a carved dark stone arch, skulls and chains, red glow behind the bars, front view",
        "statue": f"a weathered grey stone statue of a hooded kneeling mourner on a square plinth, {P34}",
        "brazier": f"a tall black iron brazier with burning coals and orange flames, {P34}",
        "candelabra": "a tall wrought iron floor candelabra with five lit dripping candles, front view",
        "column_ornate": f"a tall thick gothic dark stone pillar with carved skulls and an iron ring, square base, full height, {P34}",
        "banner": "a long tattered dark crimson cloth banner with a faded gold demon skull emblem hanging from an iron rod, front view",
        "chest": f"an old iron bound dark wooden treasure chest, closed, with a heavy lock, {P34}",
        "tree": "a gnarled ancient black tree with blood red leaves, glowing golden runes in its bark, thick roots, front view",
        "dais": "a round low stone dais platform with worn carved runes and a tarnished gold rim, empty, seen from above at a shallow angle, wide ellipse",
        "altar": f"a heavy black stone weapon altar carved with skulls, dark crimson cloth draped over it, iron weapon rack with a sword and an axe behind it, lit candles, {P34}",
        "wager_table": f"one small ornate dark wooden gothic side table with four tall carved legs standing on the ground, green felt top, a skull, gold coins and a red candle on top, whole table from top to feet, full view from a distance, {P34}",
        "reliquary": f"a small gothic gold and iron reliquary shrine pedestal with candles, open empty niche on top, {P34}",
        # floor 1: ash crypt
        "f0_column": f"a broken cracked dark basalt pillar with carved skulls, square base, {P34}",
        "f0_brazier": f"a squat stone brazier bowl with burning coals and flames, chains, {P34}",
        "f0_statue": f"a cracked stone statue of a hooded executioner leaning on a sword, on a plinth, {P34}",
        "f0_gate": "a tall heavy iron portcullis gate in a crumbling dark stone arch, chains and skulls, front view",
        "f0_rune": f"a pile of human skulls and bones with melted candles, {P34}",
        "f0_banner": "a torn burnt black cloth banner with a faded red sigil hanging from an iron pole stand, front view",
        # floor 2: forge
        "f1_column": f"a thick riveted black iron forge pillar with glowing furnace vents, square base, {P34}",
        "f1_brazier": f"a cast iron crucible full of glowing molten metal on a stand, {P34}",
        "f1_statue": f"a massive black iron anvil on a stone block with a huge hammer resting on it, glowing embers, {P34}",
        "f1_gate": "a massive riveted black iron furnace door in a brick arch, orange glow in the seams, front view",
        "f1_pot": f"a pile of iron ingots, coal and broken swords, {P34}",
        "f1_banner": "hanging heavy iron chains and meat hooks on an iron frame stand, front view",
        # floor 3: thornwild
        "f2_tree": "one single dead twisted black tree with thorny branches, isolated cutout, front view",
        "f2_crystal": f"a cluster of pale poisonous glowing green mushrooms on a rotten stump, {P34}",
        "f2_column": f"a ruined mossy ancient stone pillar strangled by roots and thorny vines, square base, {P34}",
        "f2_root": f"giant twisted black thorny roots bursting out of the ground, {P34}",
        "f2_pot": f"a rotting wooden cage with bones inside, overgrown with vines, {P34}",
        "f2_rune": f"a weathered mossy standing stone with faint glowing green runes, {P34}",
        "f2_gate": "an arched gate of woven black thorny roots around an old stone doorway, faint green glow, front view",
        # floor 4: citadel
        "f3_column": f"a tall cracked pale marble column with tarnished gold bands, square base, {P34}",
        "f3_statue": f"a weathered pale marble statue of a winged armoured angel with a broken sword, on a plinth, {P34}",
        "f3_crystal": f"a cluster of tall jagged pale blue storm crystals with faint inner lightning, {P34}",
        "f3_banner": "a long tattered dark blue cloth banner with a tarnished gold sun emblem on a gold pole stand, front view",
        "f3_brazier": f"an ornate tarnished gold brazier with cold blue white flames, {P34}",
        "f3_rune": f"a tarnished gold astrolabe of rings on a marble pedestal, {P34}",
        "f3_gate": "a tall ruined celestial marble and gold double door in an arch, cold blue light in the crack, front view",
        # floor 5: throne
        "f4_column": f"a tall black obsidian gothic pillar with gold thorns and carved screaming faces, square base, {P34}",
        "f4_statue": f"a black stone statue of a kneeling crowned skeleton king, on a plinth, {P34}",
        "f4_banner": "a long tattered dark violet and crimson royal banner with a gold crown emblem on a black iron stand, front view",
        "f4_brazier": f"a black iron spiked brazier with dark violet and crimson flames, {P34}",
        "f4_gate": "a towering black obsidian gothic palace gate with gold thorns and a skull crown on top, crimson glow, front view",
        "f4_rune": f"a pile of tarnished gold coins, goblets and skulls, {P34}",
        # floor 6: drowned catacombs
        "f6_column": f"a thick crumbling catacomb pillar of grey green stone with burial niches full of skulls, dripping slime, square base, {P34}",
        "f6_candelabra": "a tall rusted iron candelabra with pale green burning candles, dripping wax, front view",
        "f6_statue": f"a weathered stone statue of a veiled weeping woman green with slime, on a plinth, {P34}",
        "f6_pot": f"a cluster of old clay burial urns, one broken with bones inside, {P34}",
        "f6_rune": f"an open stone sarcophagus with a skeleton inside, {P34}",
        "f6_brazier": f"a rusted iron brazier with ghostly green flames, {P34}",
        # floor 7: frostbound hollow
        "f7_crystal": f"a cluster of tall jagged pale blue ice crystals, {P34}",
        "f7_column": f"a natural pillar of frozen rock and thick blue ice, icicles, {P34}",
        "f7_statue": f"a dead armoured knight frozen inside a block of blue ice, {P34}",
        "f7_rune": f"a frosted black standing stone with faint glowing blue runes, snow at its foot, {P34}",
        "f7_brazier": f"a frosted iron brazier with cold blue flames, icicles, {P34}",
        "f7_banner": "a frozen torn grey cloth banner stiff with ice on a leaning iron pole stand, front view",
    },
    "decal": {
        "f6_0": "a few old human bones and a skull, wet with green slime", "f6_1": "a broken clay burial urn with ash spilling out", "f6_2": "scattered wet dark grey green rubble stones",
        "f6_3": "a rusty broken chain with a shackle lying on the ground", "f6_4": "a small cluster of pale cave mushrooms", "f6_5": "a torn rotten burial shroud lying on the ground",
        "f7_0": "scattered shards of pale blue ice", "f7_1": "a small heap of snow with frozen gravel", "f7_2": "a frozen human skull in a block of ice", "f7_3": "a broken frosted sword lying on the ground",
        "f7_4": "a frozen animal ribcage lying on the ground", "f7_5": "scattered frosted grey rubble stones",
        "f0_0": "scattered broken dark basalt rubble stones", "f0_1": "a human skull with a few old bones", "f0_2": "a small heap of grey ash with glowing embers",
        "f0_3": "a length of rusty heavy iron chain lying on the ground", "f0_4": "broken burnt wooden planks and charcoal", "f0_5": "a broken rusty sword lying on the ground",
        "f1_0": "scattered lumps of black coal with glowing embers", "f1_1": "a row of rusty bent iron nails and spikes", "f1_2": "a pair of rusty blacksmith tongs lying on the ground",
        "f1_3": "a burnt human skull and ribs", "f1_4": "broken pieces of cooled black slag metal", "f1_5": "a broken iron gear and rivets lying on the ground",
        "f2_0": "a small cluster of dark red toadstool mushrooms", "f2_1": "twisted dead black roots lying on the ground", "f2_2": "a tuft of dark withered grass",
        "f2_3": "a rotten mossy log", "f2_4": "a small cluster of pale blue glowing mushrooms", "f2_5": "a mossy animal skull with antlers half buried in leaves",
        "f3_0": "a few scattered tarnished gold coins", "f3_1": "small shards of pale blue crystal", "f3_2": "a broken piece of marble cornice with gold trim",
        "f3_3": "a few white and grey feathers lying on the ground", "f3_4": "scattered broken pale marble rubble", "f3_5": "a broken marble statue hand",
        "f4_0": "a few spilled dark red rose petals and thorns", "f4_1": "small jagged shards of dark violet crystal", "f4_2": "a human skull wearing a broken gold crown",
        "f4_3": "broken shards of a dark mirror", "f4_4": "a torn dark crimson cloth lying on the ground", "f4_5": "a broken black iron spear lying on the ground",
    },
    "npc": {
        "ferryman": "(full body, standing, feet visible, seen from a distance:1.3), an ancient skeletal ferryman of the dead in a long ragged black hooded cloak, skull face in shadow, holding a tall wooden pole with a glowing lantern, standing, three-quarter view facing right",
        "keeper": "wide shot of a sinister hooded gambler priest standing, (whole figure from hood to boots:1.4), gold demon mask, long black and dark crimson robes reaching the ground, gold chains, worn playing cards in one hand, facing right, small in the frame",
        "dummy": "wide shot of an old scarecrow training dummy, (fat burlap sack torso stuffed with straw:1.4), tied with ropes, dented rusty bucket helmet for a head, short stick arms, mounted on a thick wooden pole with a wooden stand, small in the frame",
    },
    "runner": {"0": "a long narrow worn dark crimson carpet runner with a tarnished gold woven gothic border, laid flat and straight, seen from directly above, filling the picture top to bottom"},
    "scene": {
        "title": "a lone dark armoured knight with a long crimson cape standing on the left on a cliff before a colossal burning gothic gate of hell, embers, smoke, distant demonic towers, dark empty space on the right, epic wide shot, cinematic",
        "hub_wall": "wide front view of the back wall of a gothic underworld great hall, dark brown stone, tall pointed arches, hanging crimson banners, burning torches, chains, no floor, symmetrical",
    },
}


# three more places: the Bone Dunes, the Crimson Cathedral, the Glimmering Deep
for _g, _d in {
    "floor": {"10": "pale windblown sand drifted over cracked dry earth with a few half buried bleached bone fragments, muted ochre grey, calm",
              "11": "large polished dark crimson and black marble floor tiles of a gothic cathedral, thin tarnished gold inlay, cracks, dust, dried blood",
              "12": "damp dark violet black cave rock ground with thin veins of faint teal glowing fungus, wet gravel, moss"},
    "abyss": {"10": "a deep dry canyon seen from above, sandstone walls falling away into shadow, drifting sand, very dark", "11": "a deep dark cathedral crypt shaft seen from above, red candle glow far below, very dark",
              "12": "a deep dark cave chasm seen from above, faint teal glowing mushrooms far below, mist, very dark"},
    "wall": {"10": "(flat natural sandstone cliff texture:1.4), straight on, layered dusty ochre grey rock with fossil bones embedded, filling the whole picture", "11": "(flat stone block wall texture:1.4), straight on, rows of dark crimson brown stone blocks of a gothic cathedral, carved thin mouldings, soot, filling the whole picture",
             "12": "(flat natural cave rock texture:1.4), straight on, wet dark violet blue rock with faint teal glowing fungus growing in the cracks, filling the whole picture"},
    "hazard": {"10": "swirling quicksand surface, fine wet ochre sand with ripples", "11": "a pool of dark thick red blood with slow ripples and glossy highlights", "12": "bubbling glowing teal and violet slime covered with spores"},
    "prop": {"f10_column": f"a gigantic curved bleached rib bone standing upright out of sand, {P34}", "f10_statue": f"a cracked colossal sandstone head of a forgotten king half buried in sand, {P34}", "f10_brazier": f"a brazier made of bones and horns with burning flames, {P34}",
             "f10_rune": f"a weathered sandstone obelisk covered in worn glyphs, {P34}", "f10_pot": f"a cluster of cracked clay funeral jars half buried in sand, {P34}", "f10_tree": "one single dead bleached leafless desert tree with hanging bones, isolated cutout, front view",
             "f11_column": f"a tall dark crimson marble gothic cathedral pillar with gold capital and carved skulls, square base, {P34}", "f11_statue": f"a dark stone statue of a praying hooded angel with broken wings, on a plinth, {P34}", "f11_candelabra": "a tall ornate gold floor candelabra with many burning red candles, dripping wax, front view",
             "f11_banner": "a long tattered blood red cloth banner with a black thorn crown emblem on a black iron stand, front view", "f11_brazier": f"an ornate gold censer brazier with red flames and smoke, {P34}", "f11_rune": f"a broken black wooden cathedral pew with skulls and candles on it, {P34}",
             "f12_crystal": f"a cluster of tall glowing teal crystals, {P34}", "f12_tree": "one single giant glowing violet mushroom with a tall stalk, isolated cutout, front view", "f12_column": f"a natural pillar of wet dark violet rock overgrown with glowing teal shelf fungus, {P34}",
             "f12_pot": f"a cluster of round glowing violet puffball mushrooms, {P34}", "f12_rune": f"an ancient standing stone overgrown with glowing teal moss, faint runes, {P34}", "f12_root": f"thick twisted pale fungus roots bursting out of the ground, {P34}"},
    "decal": {"f10_0": "scattered bleached bone fragments", "f10_1": "a horned animal skull half buried in sand", "f10_2": "scattered ochre sandstone rubble", "f10_3": "a rusty curved sword lying in sand", "f10_4": "a broken clay jar", "f10_5": "a dry tumbleweed",
              "f11_0": "scattered broken red marble rubble", "f11_1": "a few melted red candles burned down", "f11_2": "a torn old prayer book lying open on the ground", "f11_3": "a human skull with a gold crown", "f11_4": "a broken gold chalice lying on the ground", "f11_5": "shards of broken coloured stained glass",
              "f12_0": "a small cluster of glowing teal mushrooms", "f12_1": "scattered dark violet cave rubble stones", "f12_2": "a patch of glowing violet moss", "f12_3": "a human ribcage overgrown with fungus", "f12_4": "a few round puffball mushrooms", "f12_5": "scattered glowing teal crystal shards"},
}.items():
    JOBS[_g].update(_d)



# four more, each with a floor plan of its own (RiftMap): the Plague Quarter, the Shattered Isles, the Flesh Warrens, the Endless Library
for _g, _d in {
    "floor": {"13": "wet dark cobblestones of an old plague city street, mud and straw in the joints, faint yellow green slime, puddles, worn uneven stones",
              "14": "weathered pale violet grey flagstones of a ruined sky temple, thin amethyst crystal veins glowing faintly in the cracks, dust",
              "15": "dark red brown leathery living flesh ground, thin veins and folds, wet sheen, muted, calm even surface",
              "16": "old dark walnut wooden parquet floor of a gothic library, worn boards, dust, scattered ink stains, faint gold inlay lines"},
    "abyss": {"13": "a deep dark city sewer shaft seen from above, green water far below, very dark", "14": "an endless night sky abyss seen from high above, drifting violet clouds and tiny broken islands far below, stars, very dark",
              "15": "a deep dark throat of living flesh seen from above, faint red glow far below, very dark", "16": "a bottomless shaft of endless bookshelves seen from above, tiny candle lights far below, very dark"},
    "wall": {"13": "(flat old city house wall texture:1.4), straight on, dark timber framed soot stained plaster and rough brick filling the whole picture, no windows, no doors",
             "14": "(flat natural rock cliff texture:1.4), straight on, dark violet grey rock with glowing amethyst crystal clusters, filling the whole picture",
             "15": "(flat living flesh wall texture:1.4), straight on, dark red muscle folds with ribs of bone and thin veins, wet, filling the whole picture edge to edge",
             "r13": "(seamless flat texture of old roof slates:1.5), rows of dark grey cracked roof tiles with moss, seen straight on, evenly lit, covering the whole picture edge to edge",
             "r16": "(seamless flat texture of old dark walnut wood planks:1.5), dusty boards, seen straight on, evenly lit, covering the whole picture edge to edge",
             "16": "(flat bookshelf wall texture:1.5), straight on, rows of dark wooden shelves completely filled with old leather books, filling the whole picture edge to edge"},
    "hazard": {"13": "bubbling yellow green toxic sewage slime surface", "14": "cracked violet crystal surface glowing brightly from within, purple light", "15": "pool of bubbling dark red orange stomach acid with foam", "16": "pool of thick glossy black ink with slow ripples and faint blue sheen"},
    "prop": {"f13_column": f"a crooked black iron street lamp post with a green glowing gas lantern, {P34}", "f13_statue": f"a wooden cart piled with covered bodies under grey cloth, {P34}", "f13_brazier": f"an iron barrel with burning rubbish and yellow green flames, {P34}",
             "f13_pot": f"a stack of old wooden crates and barrels with rats, {P34}", "f13_rune": f"a wooden gallows post with a hanging iron cage and skeleton, {P34}", "f13_banner": "a tattered yellow plague warning flag with a black skull on a leaning wooden pole, front view",
             "f14_column": f"a broken pale violet marble temple pillar wrapped in amethyst crystals, square base, {P34}", "f14_crystal": f"a cluster of tall jagged glowing violet amethyst crystals, {P34}", "f14_statue": f"a broken stone statue of a winged guardian without a head, {P34}",
             "f14_rune": f"a floating broken ring of black stone with glowing violet runes, on a small rock, {P34}", "f14_brazier": f"a stone bowl brazier with violet flames, {P34}", "f14_banner": "a long torn violet silk banner on a tall broken stone spear, front view",
             "f15_column": f"a thick pillar of twisted dark red muscle and bone, {P34}", "f15_root": f"a cluster of dark red flesh tentacles rising out of the ground, {P34}", "f15_pot": f"a cluster of glowing dark red egg sacs, {P34}",
             "f15_statue": f"a rib cage of giant bones overgrown with dark red flesh, {P34}", "f15_brazier": f"a bone bowl with burning fat and red orange flames, {P34}", "f15_rune": f"a standing slab of bone with a big closed eye and veins, {P34}",
             "f16_column": f"a tall dark carved wooden library pillar with gold trim and books stacked at its base, {P34}", "f16_statue": f"a tall crooked pile of old leather books and scrolls, {P34}", "f16_candelabra": "a tall ornate brass floor candelabra with many burning candles dripping wax, front view",
             "f16_rune": f"a carved wooden lectern with an open glowing book chained to it, {P34}", "f16_brazier": f"an iron basket brazier with burning books and scrolls, {P34}", "f16_pot": f"a small dark wooden writing desk with ink pots, quills and skull, {P34}"},
    "decal": {"f13_0": "scattered wet cobblestones and mud", "f13_1": "a dead rat lying on the ground", "f13_2": "a heap of dirty straw", "f13_3": "a broken wooden wheel lying on the ground", "f13_4": "a discarded bone bird beak mask lying on the ground", "f13_5": "a puddle of yellow green slime",
              "f14_0": "scattered small violet amethyst shards", "f14_1": "broken pale marble rubble", "f14_2": "a broken stone wing lying on the ground", "f14_3": "a few black feathers", "f14_4": "a cracked bronze star disc lying on the ground", "f14_5": "scattered violet grey stones",
              "f15_0": "a few teeth and small bones lying on the ground", "f15_1": "a puddle of dark red slime", "f15_2": "a burst dark red egg sac", "f15_3": "a patch of dark veins and roots", "f15_4": "a gnawed human skull", "f15_5": "scattered bone hooks and rusty chain",
              "f16_0": "scattered torn yellow book pages", "f16_1": "a spilled ink pot with a black ink stain", "f16_2": "an old leather book lying open on the ground", "f16_3": "a rolled up parchment scroll", "f16_4": "a melted candle in a brass holder", "f16_5": "a heap of ash and burnt paper"},
}.items():
    JOBS[_g].update(_d)


def main(only):
    takes, frm = int(os.environ.get("TAKES", "2")), int(os.environ.get("FROM", "0"))
    todo = [(g, n, p, t) for g, d in JOBS.items() for n, p in d.items() for t in range(frm, takes)
            if not only or g in only or f"{g}/{n}" in only]
    for i, (g, n, p, t) in enumerate(todo):
        out = os.path.join(OUT, g, f"{n}__{t}.png")
        if os.path.exists(out):
            continue
        w, h, cut, neg = KIND[g]
        text = f"{p}, {TOP}" if g in ("floor", "hazard") else p
        sdxl.t2i(out, text, seed=zlib.crc32(f"{g}/{n}".encode()) % 100000 + t * 977, w=w, h=h, cut=cut, neg=neg)
        print(f"{i + 1}/{len(todo)} {g}/{n} {t}", flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
