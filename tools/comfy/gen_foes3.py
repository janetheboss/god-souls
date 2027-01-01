"""The creatures of the six new places (2027-01-01), painted to be made solid. Worn matter and plain daylight colours, one strong idea each; beasts stand on all their legs.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_foes3.py [id ...]   -> tools/_gen/foes2/<id>_<take>.png     TAKES=0,1
"""
import os, sys, zlib, subprocess
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import sdxl
from gen_foes2 import OUT, POSE, LORD, NO
TAIL = ", dark fantasy action game monster concept sheet, single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, hand painted oil realism, worn weathered natural materials, muted earthy colours, simple strong readable silhouette"
WILD = "one single {}, whole animal standing on all its legs, front three quarter view from slightly above, legs apart and clearly separate, mouth visible, "
FOE = {
    # The Wreckers' Shore
    "drowned_mate": POSE.format("drowned sailor corpse") + "(barnacles and mussels grown over half of the face and one shoulder:1.4), bloated blue grey skin, torn striped shirt, wide leather sea boots, old leather belt with brass buckle, rope round the waist, strands of brown seaweed",
    "reef_crab": WILD.format("monstrous giant crab") + "(broad thick shell overgrown with barnacles, coral and a broken anchor stuck in it:1.4), two enormous heavy claws of unequal size, six thick jointed legs, small black stalk eyes, dull orange brown and grey shell",
    "net_hag": POSE.format("old sea witch") + "(a heavy hooded cloak made of tangled brown fishing net covered with cork floats, shells and dead fish hanging over the shoulders and back:1.5), gaunt pale green face with a hooked nose, long wet grey hair, webbed clawed hands, layered ragged dark skirt above bare feet",
    "wrecker_king": LORD.format("pirate wrecker lord") + "(a broken ship's figurehead and ship planks nailed on as armour, a rusty ship's lantern hanging from a bent pole on his back:1.4), long salt crusted black coat, three cornered iron hat, thick grey beard of rope and seaweed, one hand a huge iron anchor hook",
    "old_barnacle": WILD.format("giant hermit crab") + "(a hermit crab whose shell is a broken wooden ship cabin with a window and planks:1.5), two huge red armoured claws in front, six thick spiny crab legs spread wide on the ground, black eyes on stalks, long feelers, barnacles, plain empty background",
    # The Weeping Mire
    "bog_toad": WILD.format("huge fat toad monster") + "(back overgrown with moss, reeds and mushrooms like a small swamp island:1.4), very wide mouth with small crooked teeth, warty olive brown skin, bulging yellow eyes, thick short legs",
    "reed_wicker": POSE.format("wicker man golem") + "(thick body, arms and legs all tightly woven like a basket from brown willow rods and straw:1.6), round woven basket head with two burning eye holes, orange embers inside the ribcage, twine bindings, mud on the feet, no bones, no skeleton",
    "peat_hulk": POSE.format("massive fat swamp ogre golem") + "(enormously broad bulky body made of black wet mud, peat and roots:1.5), no neck, small sunk amber eyes in a lump of a head between huge shoulders with grass growing on them, gigantic thick arms with heavy fists, short thick stump legs, old planks and bones stuck in the mud",
    "bog_mother": WILD.format("colossal swamp toad queen boss") + "(a crown of dead branches and a mossy gravestone grown into her back:1.5), huge warty belly, enormous mouth with rows of teeth and a long tongue, pale throat sac, olive green and ochre skin, thick webbed feet",
    "last_ferryman": LORD.format("ferryman of the dead") + "(a wide flat reed hat and a cracked pale wooden mask for a face:1.5), long patched brown oilskin coat open at the legs, coil of thick rope over one shoulder, small iron lantern on the belt, long bony hands, high muddy boots, plain empty background",
    # The Black Caldera
    "ash_drake": WILD.format("wingless lava lizard drake") + "(thick black basalt scales with dull red skin between them:1.4), broad flat head with blunt horns, short strong legs with big claws, long heavy tail, smoke grey",
    "cinder_shaman": POSE.format("volcano shaman") + "(a big mask carved from black lava stone with tusks:1.4), body smeared with grey ash and white painted stripes, necklace of obsidian blades, skirt of dried leaves and hide, bone bracelets, bare feet",
    "obsidian_guard": POSE.format("obsidian stone warrior golem") + "(body chipped from black volcanic glass with sharp facets:1.4), flat featureless wedge head, huge forearms like axe blades, broad chest, thick legs, dull red light deep in a few cracks",
    "salamander_queen": WILD.format("colossal fire salamander dragon boss") + "(crest of long black spines along head and back and a throat glowing like embers:1.4), black and deep orange spotted heavy body, huge jaws, four thick legs with claws, long tail, no wings",
    "mountain_smith": LORD.format("volcanic rock giant blacksmith") + "(body built of hexagonal basalt stone columns, tall stone pillars rising from both shoulders:1.5), long beard of cooled lava, heavy leather smith apron with iron studs down to the knees, thick stone legs, dull orange cracks at the chest, one fist larger than the other",
    # The Field of the Last War
    "trench_dead": POSE.format("dead medieval foot soldier") + "(kettle hat helmet and a face wrapped in dirty bandages, caked with brown mud:1.4), torn padded gambeson, one rusty shoulder plate, leather belts, arrows stuck in the chest, mud covered boots",
    "dead_bowman": POSE.format("dead medieval archer") + "(hood and padded coat bristling with many broken arrows in the back:1.4), skull face under the hood, leather bracer, quiver at the hip, ragged short tabard faded red, thin bony legs in hose",
    "war_boar": WILD.format("huge armoured war boar") + "(rusty riveted iron plates and a spiked iron headpiece strapped on with leather belts:1.5), long yellow tusks, bristly dark brown fur, scars, broken spear shafts in its back, muddy legs",
    "last_general": LORD.format("ancient undead general") + "(a tall plumed iron helm with a broken visor over a skull, a long torn war banner fixed on his back:1.5), dented dark plate armour with medals and ribbons, moth eaten fur mantle on the shoulders, faded crimson sash, mud up to the knees",
    "gravemaker": LORD.format("war golem") + "(body built from the wreckage of a battlefield: shields, broken wagon wheels, spears, swords and helmets bound with chains:1.6), no face only a dented iron cauldron helm, one arm a battering ram log, heavy legs of timber beams and iron",
    # The Thousand Steps
    "stone_lion": WILD.format("living stone temple guardian lion statue") + "(weathered carved sandstone with moss and cracks, curled carved mane:1.4), broad square muzzle with fangs, powerful legs, one ear broken off, pale grey beige stone",
    "step_pilgrim": POSE.format("starved pilgrim zombie") + "(a huge heavy bronze bell chained to his bent back:1.5), head wrapped in saffron rags, emaciated body in a dusty ochre robe torn at the knees, rope sandals, bleeding bandaged hands",
    "sky_monk": POSE.format("temple ascetic warrior") + "(bronze blank mask with closed eyes and a tall top knot:1.4), long prayer bead chain round the neck, one bare shoulder, heavy pleated dark red and ochre cloth wrapped round the waist, bronze bracers, bandaged feet",
    "bell_keeper": LORD.format("giant temple bell keeper") + "(massive fat bronze skinned giant wearing a cracked bell as a hat down to the eyes, thick ropes over both shoulders:1.5), broad belly with a wide rope belt, heavy dark red cloth trousers, big wooden prayer beads, iron rings on the arms",
    "step_colossus": LORD.format("colossal temple guardian statue golem") + "(built of stacked square carved sandstone blocks with worn carved patterns, blocky square shoulders, block fists:1.6), broken square stone face with a small stone roof as a crown, ivy and moss in the joints, straight block legs, no skin, no muscles",
    # The Clockwork Deep
    "brass_soldier": POSE.format("clockwork automaton soldier") + "(worn brass plates with visible gears in the chest and a big winding key in the back:1.4), simple round helmet head with one glass lens, thin jointed piston arms and legs, scratched dark iron and old brass",
    "spring_spider": WILD.format("giant mechanical spider") + "(eight long thin jointed black iron spider legs spread wide:1.6), small round brass clock body with a clock face on its back, coiled springs, red glass eyes, scratched old brass",
    "boiler_brute": POSE.format("steam boiler robot giant") + "(body is a round riveted iron boiler with a small furnace door in the belly and a chimney on the shoulder:1.5), tiny domed head with a grille, huge iron pincer fists, short thick piston legs, soot, rust and old brass",
    "clockmaker": LORD.format("old clockmaker automaton lord") + "(tall thin figure with a large white enamel clock face for a head with two black hands:1.6), long tailcoat of dark green worn velvet with brass buttons, brass skeleton hands with long fingers, pendulum hanging in the open ribcage, thin brass legs",
    "iron_regent": LORD.format("colossal war machine king") + "(iron throne shaped body armour with a crown of gears, a round turning cog behind the shoulders:1.5), heavy riveted black iron and brass plates, grille face, big piston arms ending in hammer fists, thick mechanical legs, steam pipes",
}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for t in [int(q) for q in os.environ.get("TAKES", "0,1").split(",")]:
        for n in sys.argv[1:] or list(FOE):
            out = os.path.join(OUT, f"{n}_{t}.png")
            if os.path.exists(out): continue
            if os.environ.get("GUARD"): subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.environ["GUARD"], "-Wait"])      # not while somebody plays here
            wild = FOE[n].startswith("one single"); sdxl.t2i(out, FOE[n] + TAIL, seed=7000 + zlib.crc32(n.encode()) % 9000 + t * 977, w=1152 if wild else 1024, h=1024, neg=(NO.replace("side view, ", "") + ", human, man, rider") if wild else NO + ", neon, glowing everywhere", style=""); print(n, t, flush=True)
