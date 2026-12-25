class_name SkillsData
extends RefCounted
## Twelve spells for each class, his from the start; any four lie on Q W E R. SkillRunner plays them from a few shapes.
## tag: strike (cheap, again and again), move, power (every few seconds), guard, summon, great (rare and huge): what items speak of.
## mult: damage of one hit in SECONDS OF PLAIN BLOWS, so every class is measured alike. cost: Power. cd: seconds.
## coef: how much one hit counts for things that happen "on hit" (1 for a great blow, little for a tick). heavy: counts as a heavy attack.
## sway: what a hit leaves (burn, chill, poison, plague, stun, doom). move: the painted attack he does. runes: four enhancements, bought at the
## altar, one in use (merged over the spell), and what each says. Which keys a shape reads: READS (tests hold every enhancement and item to it).

const BAR := 4
const RUNES := 4

const FIRE := Color(1.0, 0.45, 0.12)
const FROST := Color(0.55, 0.85, 1.0)
const STORM := Color(0.5, 0.7, 1.0)
const BLOOD := Color(0.95, 0.12, 0.16)
const SHADE := Color(0.65, 0.35, 1.0)
const HOLY := Color(1.0, 0.86, 0.45)
const STONE := Color(0.85, 0.66, 0.42)
const VENOM := Color(0.5, 0.9, 0.2)
const STEEL := Color(0.9, 0.93, 1.0)
const LEAF := Color(0.45, 0.95, 0.5)

## The four elements, in the order the Mantle of Empedocles turns through them. Every blow is of one: the spells' and procs' "el",
## and what plain blows with each arm are. Burning is fire, poison and helpers are shadow.
const ELEMENTS: Array[String] = ["fire", "frost", "storm", "shadow"]
const EL_COL: Dictionary = {"fire": FIRE, "frost": FROST, "storm": Color(1.0, 0.92, 0.35), "shadow": SHADE}
const PLAIN_EL: Dictionary = {"sword": "frost", "spear": "shadow", "hammer": "frost", "bow": "storm", "gun": "fire", "daggers": "shadow", "claws": "fire", "staff": "storm", "orb": "fire", "axe": "frost"}
const TAG_SAY: Dictionary = {"strike": "strike", "move": "movement spell", "power": "power spell", "guard": "guard spell", "summon": "summoning spell", "great": "great spell"}

const ALL_READ: Array[String] = ["mult", "cost", "cd", "coef", "sway", "el", "col", "heavy", "name", "say", "tag"]
const READS: Dictionary = {
	"whirl": ["r", "dur", "tick"], "wave": ["n", "spread", "w", "len", "speed", "look"], "volley": ["n", "spread", "speed", "pierce", "life", "look"], "leap": ["dist", "r", "heal"], "rush": ["dist", "w"],
	"blink": ["dist", "r", "leave", "seek", "open"], "nova": ["r", "kb", "heal", "wait", "times"], "cone": ["r", "arc", "kb"], "pull": ["r"], "smoke": ["r", "dur", "hide"], "chain": ["n", "r"], "orbit": ["n", "r", "dur", "tick", "swarm"],
	"cry": ["r", "dur", "mods", "heal", "ward"], "spiral": ["n", "r", "dur", "size"], "strikes": ["n", "r", "hit_r"], "hunt": ["n", "dur", "kind", "mods", "heal"], "field": ["r", "dur", "tick", "pull", "row", "shelter", "mend"],
	"rain": ["r", "n", "dur", "hit_r", "below", "leaves", "round"], "sentry": ["dur", "rate", "r", "speed", "max", "heads", "look"], "strafe": ["dur", "rate", "n", "r", "pierce"], "bomb": ["n", "spread", "speed", "r", "life", "leaves"],
	"orb": ["n", "spread", "speed", "dur", "r", "tick", "pull", "kb", "end", "end_r", "look"], "form": ["form", "r", "mods"]}

const SKILLS: Dictionary = {
	"hunter": [
		{"id": "splinter_volley", "tag": "strike", "el": "frost", "name": "Splinter Volley", "shape": "volley", "cost": 20, "cd": 0.3, "mult": 0.55, "coef": 0.3, "n": 9, "spread": 56.0, "speed": 980.0, "pierce": 1, "col": STEEL, "move": "shoot", "text": "Loose a fan of nine arrows.",
			"runes": [
				{"name": "Thirteen", "n": 13, "pierce": 3, "say": "thirteen arrows that pass through more"},
				{"name": "Tight Fan", "spread": 18.0, "mult": 0.85, "n": 7, "say": "seven arrows close together, each far harder"},
				{"name": "Burning Splinters", "el": "fire", "sway": "burn", "mult": 0.66, "col": FIRE, "say": "every arrow burns"},
				{"name": "Light String", "cost": 11, "say": "nearly half the cost"}]},
		{"id": "skewer", "tag": "strike", "el": "storm", "name": "Skewering Shot", "shape": "wave", "n": 1, "cost": 20, "cd": 0.35, "mult": 1.5, "coef": 0.6, "w": 60.0, "len": 820.0, "speed": 1350.0, "look": "spear", "col": STEEL, "move": "shoot", "text": "One great bolt through everything in a long line.",
			"runes": [
				{"name": "Three Bolts", "n": 3, "spread": 22.0, "mult": 0.95, "say": "three bolts instead of one"},
				{"name": "Frozen Head", "el": "frost", "sway": "chill", "mult": 1.9, "col": FROST, "say": "a bolt of ice that chills and strikes harder"},
				{"name": "Siege Bolt", "w": 130.0, "mult": 1.75, "cost": 24, "say": "a bolt twice as wide"},
				{"name": "Barbed Head", "el": "shadow", "sway": "poison", "mult": 1.65, "col": VENOM, "say": "it leaves venom in every wound"}]},
		{"id": "skipping_bolt", "tag": "strike", "el": "storm", "name": "Skipping Bolt", "shape": "chain", "cost": 18, "cd": 0.3, "mult": 1.1, "coef": 0.5, "n": 6, "r": 300.0, "col": STORM, "move": "shoot", "text": "A bolt that will not lie down: it leaps from foe to foe, six times.",
			"runes": [
				{"name": "Ten Skulls", "n": 10, "say": "ten leaps"},
				{"name": "Heavy Bolt", "n": 4, "mult": 2.3, "say": "four leaps, each twice as hard"},
				{"name": "Cold Bolt", "el": "frost", "sway": "chill", "mult": 1.4, "col": FROST, "say": "it chills every foe it finds"},
				{"name": "Long Skip", "r": 460.0, "cost": 13, "say": "it leaps half again as far, for less"}]},
		{"id": "knife_fan", "tag": "strike", "el": "fire", "name": "Fan of Knives", "shape": "volley", "cost": 18, "cd": 0.3, "mult": 0.45, "coef": 0.25, "n": 9, "spread": 84.0, "speed": 1050.0, "pierce": 1, "life": 0.42, "look": "knife", "sway": "doom", "col": BLOOD, "move": "shoot", "text": "Nine knives out of nowhere. Those who die of the wounds burst.",
			"runes": [
				{"name": "The Whole Circle", "n": 18, "spread": 360.0, "say": "eighteen knives, all around you"},
				{"name": "Three for the Heart", "n": 3, "spread": 12.0, "mult": 1.5, "pierce": 4, "life": 0.6, "say": "three heavy knives that go through everyone"},
				{"name": "Poisoned Knives", "el": "shadow", "sway": "plague", "mult": 0.55, "col": VENOM, "say": "they leave a plague that spreads instead"},
				{"name": "Long Throw", "life": 0.8, "mult": 0.56, "say": "they fly twice as far and strike harder"}]},
		{"id": "black_powder", "tag": "power", "el": "fire", "name": "Black Powder", "shape": "rain", "cost": 25, "cd": 5.0, "mult": 1.35, "coef": 0.4, "r": 120.0, "n": 5, "dur": 0.7, "hit_r": 92.0, "sway": "burn", "col": FIRE, "move": "shoot", "text": "Scatter five charges that go off one after another.",
			"runes": [
				{"name": "The Whole Keg", "n": 9, "r": 170.0, "dur": 1.1, "say": "nine charges over a wider ground"},
				{"name": "One Great Charge", "n": 1, "r": 4.0, "mult": 6.4, "hit_r": 190.0, "heavy": true, "say": "one charge that shakes the hall"},
				{"name": "Flash Charges", "el": "storm", "sway": "stun", "col": STORM, "say": "they stun instead of burning"},
				{"name": "Short Fuse", "cd": 2.8, "cost": 18, "say": "nearly twice as often"}]},
		{"id": "running_fire", "tag": "strike", "el": "storm", "name": "Running Fire", "shape": "strafe", "cost": 24, "cd": 0.4, "mult": 0.62, "coef": 0.3, "dur": 1.3, "rate": 0.11, "n": 1, "r": 430.0, "pierce": 0, "col": STEEL, "move": "shoot", "text": "Shoot as you run, at whoever is nearest. Hold to keep on.",
			"runes": [
				{"name": "Two at a Time", "n": 2, "mult": 0.42, "say": "two arrows to the two nearest foes"},
				{"name": "Burning Heads", "el": "fire", "sway": "burn", "mult": 0.72, "col": FIRE, "say": "every arrow burns"},
				{"name": "Straight Through", "pierce": 3, "say": "the arrows go through three foes"},
				{"name": "Never Stopping", "cost": 14, "dur": 1.7, "say": "longer, for little more than half"}]},
		{"id": "tumble", "tag": "move", "el": "fire", "name": "Tumble and Loose", "shape": "blink", "cost": 10, "cd": 2.5, "mult": 1.2, "dist": 260.0, "leave": true, "r": 125.0, "sway": "stun", "col": STEEL, "move": "shoot", "text": "Tumble to where you point, leaving a burst where you stood.",
			"runes": [
				{"name": "Light Feet", "cd": 1.6, "sway": "burn", "say": "sooner again, and the burst burns"},
				{"name": "Frozen Step", "el": "frost", "sway": "chill", "r": 195.0, "mult": 1.9, "col": FROST, "say": "a large burst of ice where you stood"},
				{"name": "The Long Tumble", "dist": 430.0, "mult": 2.2, "say": "much farther, and a harder burst"},
				{"name": "Into the Thick", "leave": false, "mult": 2.9, "say": "the burst comes with you, and is far harder"}]},
		{"id": "smoke_bomb", "tag": "guard", "el": "frost", "name": "Smoke Bomb", "shape": "smoke", "cost": 20, "cd": 7.0, "mult": 1.5, "r": 200.0, "dur": 3.0, "hide": 2.5, "sway": "chill", "col": Color(0.55, 0.6, 0.72), "move": "shoot", "text": "It breaks at your feet and you are gone. For 2.5 s nothing finds you, you run faster, and the blow you come back with strikes for 2.5 times as much.",
			"runes": [
				{"name": "Choking Smoke", "el": "shadow", "sway": "plague", "mult": 2.2, "col": VENOM, "say": "it carries a plague"},
				{"name": "The Longer Night", "r": 270.0, "dur": 4.0, "hide": 4.0, "say": "a wider cloud, and you stay unseen for 4 s"},
				{"name": "Flash Powder", "el": "storm", "sway": "stun", "mult": 2.1, "col": STORM, "say": "it stuns, and strikes harder"},
				{"name": "Pocketful", "cd": 4.2, "cost": 12, "say": "much sooner again, for less"}]},
		{"id": "iron_thorns", "tag": "power", "el": "frost", "name": "Iron Thorns", "shape": "field", "cost": 18, "cd": 6.0, "mult": 0.34, "coef": 0.12, "r": 150.0, "dur": 7.0, "tick": 0.5, "sway": "chill", "col": STEEL, "move": "shoot", "text": "Strew the floor with iron thorns. Whoever walks there is slowed and bleeds.",
			"runes": [
				{"name": "Two Handfuls", "r": 215.0, "say": "a far wider ground"},
				{"name": "Hooked Thorns", "mult": 0.62, "say": "they bite nearly twice as hard"},
				{"name": "Rusted Thorns", "el": "shadow", "sway": "poison", "mult": 0.42, "col": VENOM, "say": "they poison instead of slowing"},
				{"name": "Every Pocket Full", "cd": 3.0, "cost": 11, "say": "twice as often, for less"}]},
		{"id": "watcher", "tag": "summon", "el": "shadow", "name": "The Watcher", "shape": "sentry", "heads": 1, "cost": 25, "cd": 7.0, "mult": 0.42, "coef": 0.2, "dur": 12.0, "rate": 0.4, "r": 460.0, "speed": 1100.0, "max": 1, "col": SHADE, "move": "shoot", "text": "Set down an iron eye that shoots whatever it sees.",
			"runes": [
				{"name": "Cold Watcher", "el": "frost", "rate": 0.28, "sway": "chill", "col": FROST, "say": "it shoots faster and chills"},
				{"name": "Twin Watchers", "max": 2, "cd": 5.0, "say": "two may stand at once"},
				{"name": "Far Watcher", "r": 690.0, "mult": 0.75, "rate": 0.5, "say": "it sees half again as far and shoots harder, slower"},
				{"name": "Three-Eyed Watcher", "heads": 3, "mult": 0.24, "say": "it shoots at three foes at once"}]},
		{"id": "night_companions", "tag": "summon", "el": "shadow", "name": "Night Companions", "shape": "hunt", "cost": 20, "cd": 14.0, "mult": 0.0, "n": 2, "dur": 16.0, "kind": "crow", "col": SHADE, "move": "shoot", "text": "Two spirit crows fly with you and shoot feathers that mark their prey.",
			"runes": [
				{"name": "Three Crows", "n": 3, "say": "three crows"},
				{"name": "The Hounds", "kind": "hound", "say": "two hounds instead, that charge and bite"},
				{"name": "The Emerald Fox", "kind": "fox", "mods": {"crit": 0.15}, "say": "two foxes that curse, and +15% critical chance for you"},
				{"name": "Old Friends", "dur": 26.0, "cd": 12.0, "say": "they stay far longer"}]},
		{"id": "arrow_storm", "tag": "great", "el": "storm", "name": "Arrow Storm", "shape": "rain", "cost": 0, "cd": 35.0, "mult": 0.8, "coef": 0.2, "r": 230.0, "n": 40, "dur": 3.4, "hit_r": 62.0, "col": STORM, "move": "shoot", "text": "Darken the sky over a place and let it fall.",
			"runes": [
				{"name": "Black Sky", "n": 56, "r": 260.0, "say": "a wider, denser storm"},
				{"name": "Rain of Fire", "el": "fire", "sway": "burn", "mult": 1.1, "col": FIRE, "say": "burning arrows that strike harder"},
				{"name": "Quick Storm", "dur": 1.6, "cd": 24.0, "say": "it falls in half the time and comes back far sooner"},
				{"name": "It Follows", "round": true, "r": 200.0, "say": "it falls around you, wherever you go"}]}],
	"druid": [
		{"id": "bear_shape", "tag": "guard", "el": "frost", "name": "Shape of the Bear", "shape": "form", "cost": 0, "cd": 4.0, "mult": 2.4, "heavy": true, "form": "bear", "r": 170.0, "sway": "stun", "mods": {"max_health": 0.35, "guard": 0.2}, "col": STONE, "move": "special", "text": "Become the bear: slow, enormous blows that shake the ground, a third more life, a fifth less harm. Again: yourself.",
			"runes": [
				{"name": "Old Hide", "mods": {"max_health": 0.5, "guard": 0.3}, "say": "half again your life, and 30% less harm"},
				{"name": "Mauler", "mods": {"max_health": 0.35, "guard": 0.1, "damage": 0.45}, "say": "+45% damage as the bear, a little less hide"},
				{"name": "Winter Bear", "mods": {"max_health": 0.35, "guard": 0.2, "thorn_chill": 1.0}, "say": "whoever strikes the bear is chilled"},
				{"name": "Earthshaker", "r": 260.0, "mult": 5.0, "say": "the change itself shakes the whole hall"}]},
		{"id": "wolf_shape", "tag": "move", "el": "shadow", "name": "Shape of the Wolf", "shape": "form", "cost": 0, "cd": 4.0, "mult": 1.4, "form": "wolf", "r": 130.0, "sway": "chill", "mods": {"move_speed": 0.25, "lifesteal": 0.02}, "col": FROST, "move": "special", "text": "Become the wolf: fast claws, fast feet, and every wound feeds you. Again: yourself.",
			"runes": [
				{"name": "Blood Scent", "mods": {"move_speed": 0.25, "lifesteal": 0.045}, "say": "you drink more than twice as much"},
				{"name": "Lone Wolf", "mods": {"move_speed": 0.25, "lifesteal": 0.02, "attack_speed": 0.3}, "say": "+30% attack speed as the wolf"},
				{"name": "Rabid", "mods": {"move_speed": 0.3, "lifesteal": 0.02, "crit": 0.2}, "say": "+20% critical chance as the wolf"},
				{"name": "The Howl", "r": 280.0, "sway": "stun", "say": "the change is a howl that stuns all around"}]},
		{"id": "stag_shape", "tag": "guard", "el": "storm", "name": "Shape of the Stag", "shape": "form", "cost": 0, "cd": 4.0, "mult": 1.6, "form": "stag", "r": 150.0, "sway": "burn", "mods": {"skill_dmg": 0.2, "power_gain": 0.3}, "col": LEAF, "move": "special", "text": "Become the stag: lightning leaps from your antlers, spells strike harder and Power comes faster. Again: yourself.",
			"runes": [
				{"name": "Crowned", "mods": {"skill_dmg": 0.42, "power_gain": 0.3}, "say": "spells strike 42% harder"},
				{"name": "Spring in Him", "mods": {"skill_dmg": 0.2, "power_gain": 0.3, "regen": 0.015}, "say": "1.5% of your life comes back every second"},
				{"name": "Quick Sap", "mods": {"skill_dmg": 0.2, "power_gain": 0.8, "cost_red": 0.12}, "say": "far more Power, and spells cost less"},
				{"name": "Evergreen", "mods": {"skill_dmg": 0.2, "power_gain": 0.3, "special_cd": 0.18}, "say": "all your spells are ready 18% sooner"}]},
		{"id": "cutting_gale", "tag": "strike", "el": "frost", "name": "Cutting Gale", "shape": "wave", "n": 1, "cost": 18, "cd": 0.3, "mult": 1.2, "coef": 0.6, "w": 115.0, "len": 520.0, "speed": 900.0, "col": FROST, "move": "special", "text": "Claws of wind that go on without you.",
			"runes": [
				{"name": "Two Gales", "n": 2, "spread": 24.0, "sway": "chill", "say": "two gales, and they chill"},
				{"name": "The Long Gale", "len": 880.0, "w": 165.0, "mult": 1.35, "say": "wider, and across the whole room"},
				{"name": "Burning Gale", "el": "fire", "sway": "burn", "mult": 1.55, "col": FIRE, "say": "a wind of flame that burns"},
				{"name": "Breeze", "cost": 10, "say": "nearly half the cost"}]},
		{"id": "thorns_below", "tag": "strike", "el": "shadow", "name": "Thorns Below", "shape": "rain", "cost": 22, "cd": 0.8, "mult": 0.75, "coef": 0.3, "r": 95.0, "n": 5, "dur": 0.45, "hit_r": 66.0, "below": true, "sway": "poison", "col": VENOM, "move": "special", "text": "Thorns as thick as spears burst up where you point.",
			"runes": [
				{"name": "Thicket", "n": 9, "r": 150.0, "dur": 0.7, "say": "nine, over a wider ground"},
				{"name": "Stone Thorns", "el": "frost", "sway": "stun", "mult": 0.85, "col": STONE, "say": "thorns of stone that stun"},
				{"name": "Heartwood", "n": 1, "r": 4.0, "mult": 3.6, "hit_r": 105.0, "heavy": true, "say": "one trunk that goes through anything"},
				{"name": "Walking Thorns", "round": true, "n": 8, "r": 140.0, "say": "eight, all around you"}]},
		{"id": "whirlwind_child", "tag": "strike", "el": "storm", "name": "Child of the Whirlwind", "shape": "orb", "n": 1, "cost": 24, "cd": 0.7, "mult": 0.36, "coef": 0.15, "speed": 170.0, "dur": 3.2, "r": 84.0, "tick": 0.25, "pull": 120.0, "look": "wind", "col": FROST, "move": "special", "text": "A small storm that wanders off and drags them along.",
			"runes": [
				{"name": "Twins", "n": 2, "spread": 40.0, "mult": 0.28, "say": "two of them"},
				{"name": "Elder Storm", "r": 135.0, "mult": 0.42, "cost": 30, "say": "a far wider storm"},
				{"name": "Firestorm", "el": "fire", "sway": "burn", "mult": 0.44, "col": FIRE, "say": "it burns all it touches"},
				{"name": "Restless", "dur": 5.0, "speed": 250.0, "say": "it goes farther and stays longer"}]},
		{"id": "savage_leap", "tag": "move", "el": "storm", "name": "Savage Leap", "shape": "leap", "cost": 8, "cd": 2.6, "mult": 1.5, "heavy": true, "dist": 380.0, "r": 120.0, "col": BLOOD, "move": "dash", "text": "Spring onto them from across the room.",
			"runes": [
				{"name": "Sudden Leap", "cd": 1.6, "sway": "stun", "say": "sooner again, and it stuns"},
				{"name": "Crushing Leap", "r": 190.0, "mult": 2.4, "say": "you land much wider and harder"},
				{"name": "The Drinking Leap", "heal": 0.07, "say": "it heals 7% of your life"},
				{"name": "Across the Valley", "dist": 600.0, "cost": 0, "say": "much farther, for nothing"}]},
		{"id": "storm_call", "tag": "power", "el": "storm", "name": "Storm Call", "shape": "rain", "cost": 25, "cd": 7.0, "mult": 1.3, "coef": 0.3, "r": 190.0, "n": 9, "dur": 2.2, "hit_r": 74.0, "col": STORM, "move": "special", "text": "Nine bolts of lightning where you point.",
			"runes": [
				{"name": "Eye of the Storm", "round": true, "r": 220.0, "say": "it breaks around you and goes where you go"},
				{"name": "Fifteen Bolts", "n": 15, "dur": 3.0, "say": "fifteen bolts"},
				{"name": "Stunning Bolts", "sway": "stun", "mult": 1.45, "say": "they stun and strike harder"},
				{"name": "Summer Storm", "cd": 4.0, "cost": 18, "say": "far more often"}]},
		{"id": "rolling_stone", "tag": "power", "el": "frost", "name": "Rolling Stone", "shape": "orb", "n": 1, "cost": 25, "cd": 4.5, "mult": 1.1, "heavy": true, "coef": 0.5, "speed": 330.0, "dur": 2.2, "r": 78.0, "tick": 0.4, "kb": 260.0, "look": "stone", "sway": "stun", "col": STONE, "move": "special", "text": "A boulder that rolls over everything and pushes the rest before it.",
			"runes": [
				{"name": "Mountain Child", "r": 128.0, "mult": 1.5, "say": "a far greater stone"},
				{"name": "Three Stones", "n": 3, "spread": 46.0, "mult": 0.7, "say": "three smaller stones"},
				{"name": "Burning Stone", "el": "fire", "sway": "burn", "mult": 1.45, "end": 2.0, "end_r": 150.0, "col": FIRE, "say": "it burns, and bursts at the end of its way"},
				{"name": "Loose Scree", "cd": 2.4, "cost": 17, "say": "nearly twice as often"}]},
		{"id": "great_hunt", "tag": "summon", "el": "shadow", "name": "The Great Hunt", "shape": "hunt", "cost": 0, "cd": 26.0, "n": 3, "dur": 16.0, "mult": 0.0, "kind": "hound", "mods": {"attack_speed": 0.15}, "col": FROST, "move": "special", "text": "Three spirit wolves hunt at your side, and you hunt faster with them.",
			"runes": [
				{"name": "Five Wolves", "n": 5, "say": "five wolves"},
				{"name": "The Dire Pack", "n": 2, "mods": {"attack_speed": 0.15, "minion_dmg": 1.4}, "say": "two wolves, each far stronger"},
				{"name": "The Hunter Himself", "n": 2, "mods": {"attack_speed": 0.3, "move_speed": 0.15, "damage": 0.35}, "say": "two wolves, and you become the third"},
				{"name": "They Never Tire", "dur": 26.0, "say": "they stay until they are called again"}]},
		{"id": "locust_crown", "tag": "power", "el": "shadow", "name": "Locust Crown", "shape": "orbit", "cost": 25, "cd": 9.0, "mult": 0.32, "coef": 0.15, "n": 26, "r": 150.0, "dur": 7.0, "tick": 0.4, "sway": "plague", "swarm": true, "col": VENOM, "move": "special", "text": "A plague walks with you, and passes from the dying to the living.",
			"runes": [
				{"name": "The Wider Crown", "r": 200.0, "dur": 9.0, "say": "a wider swarm that stays longer"},
				{"name": "Ravenous Crown", "mult": 0.54, "say": "they bite far harder"},
				{"name": "Quick Swarm", "tick": 0.22, "dur": 5.0, "cost": 15, "say": "they bite twice as often, for a shorter while"},
				{"name": "Winter Flies", "el": "frost", "sway": "chill", "mult": 0.42, "col": FROST, "say": "a swarm of ice that slows"}]},
		{"id": "the_uprooting", "tag": "great", "el": "storm", "name": "The Uprooting", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 1.15, "coef": 0.2, "r": 270.0, "n": 34, "dur": 6.0, "hit_r": 84.0, "round": true, "sway": "stun", "col": LEAF, "move": "special", "text": "Everything that grows and storms breaks loose around you, and walks with you.",
			"runes": [
				{"name": "Longer Fury", "dur": 9.0, "n": 50, "say": "half again as long"},
				{"name": "Wildfire", "el": "fire", "sway": "burn", "mult": 1.6, "col": FIRE, "say": "it burns, and strikes harder"},
				{"name": "The Whole Forest", "r": 370.0, "n": 52, "hit_r": 92.0, "say": "over a far larger ground"},
				{"name": "Sudden Spring", "cd": 24.0, "dur": 4.0, "say": "shorter, and ready far sooner"}]}],
	"monk": [
		{"id": "open_palm", "tag": "strike", "el": "frost", "name": "Wind of the Open Palm", "shape": "wave", "n": 1, "cost": 18, "cd": 0.3, "mult": 1.2, "coef": 0.6, "w": 110.0, "len": 500.0, "speed": 900.0, "col": HOLY, "move": "rake1", "text": "A palm that never touches them, and throws them all the same.",
			"runes": [
				{"name": "Both Palms", "n": 2, "spread": 26.0, "mult": 0.85, "say": "two winds"},
				{"name": "The Long Breath", "len": 900.0, "w": 165.0, "say": "wider, and across the whole room"},
				{"name": "Burning Palm", "el": "fire", "sway": "burn", "mult": 1.6, "col": FIRE, "say": "a wind of fire"},
				{"name": "Empty Hand", "cost": 10, "say": "nearly half the cost"}]},
		{"id": "crane_kick", "tag": "strike", "el": "storm", "name": "Crane Kick", "shape": "cone", "cost": 18, "cd": 0.45, "mult": 1.75, "heavy": true, "coef": 0.7, "r": 155.0, "arc": 130.0, "kb": 260.0, "col": STORM, "move": "rake2", "text": "A turning kick that clears the space before you.",
			"runes": [
				{"name": "Full Turn", "arc": 360.0, "r": 165.0, "say": "all the way round"},
				{"name": "Thunderclap", "sway": "stun", "mult": 1.95, "say": "it stuns"},
				{"name": "Rooted Crane", "kb": 0.0, "mult": 2.5, "say": "they stay where they are, and it strikes far harder"},
				{"name": "Heron's Reach", "r": 245.0, "say": "it reaches much farther"}]},
		{"id": "bursting_palm", "tag": "power", "el": "fire", "name": "Bursting Palm", "shape": "cone", "cost": 22, "cd": 2.4, "mult": 1.6, "r": 150.0, "arc": 110.0, "kb": 0.0, "sway": "doom", "col": BLOOD, "move": "rake3", "text": "A touch they do not feel. When they die of anything, they burst, and it passes on.",
			"runes": [
				{"name": "The Quiet Touch", "mult": 3.0, "say": "the touch itself is nearly twice as hard"},
				{"name": "Many Hands", "arc": 360.0, "r": 185.0, "say": "all around you, and farther"},
				{"name": "Quick Fingers", "cd": 0.9, "cost": 16, "say": "far more often"},
				{"name": "Withering Palm", "el": "shadow", "sway": "plague", "mult": 2.1, "col": VENOM, "say": "a plague that spreads instead"}]},
		{"id": "shadow_step", "tag": "move", "el": "shadow", "name": "Shadow Step", "shape": "blink", "cost": 8, "cd": 1.8, "mult": 2.0, "heavy": true, "dist": 380.0, "r": 90.0, "seek": true, "open": 2.0, "col": SHADE, "move": "rake3", "text": "Step out of a foe's shadow, fists first. For 2 s it stands open: every blow on it counts double.",
			"runes": [
				{"name": "Many Shadows", "r": 150.0, "cd": 1.2, "say": "sooner again, and it strikes wider"},
				{"name": "The Executioner's Step", "mult": 3.5, "cd": 2.4, "say": "far more damage, a little slower"},
				{"name": "Silent Step", "cost": 0, "dist": 530.0, "say": "free, and much farther"},
				{"name": "The Door Left Open", "open": 5.0, "say": "they stand open for 5 s"}]},
		{"id": "drawn_circle", "tag": "power", "el": "shadow", "name": "The Drawn Circle", "shape": "pull", "cost": 18, "cd": 5.0, "mult": 2.0, "heavy": true, "r": 330.0, "sway": "stun", "col": HOLY, "move": "rake3", "text": "One breath in, and every foe around stands at your feet.",
			"runes": [
				{"name": "The Deeper Breath", "cd": 3.4, "r": 400.0, "say": "farther and sooner again"},
				{"name": "Breath Out", "mult": 3.6, "say": "what follows is far harder"},
				{"name": "Cold Breath", "el": "frost", "sway": "chill", "cost": 7, "mult": 2.3, "col": FROST, "say": "it chills instead of stunning, for little"},
				{"name": "Burning Breath", "el": "fire", "sway": "burn", "mult": 2.6, "col": FIRE, "say": "it sets them alight"}]},
		{"id": "walking_storm", "tag": "power", "el": "storm", "name": "Walking Storm", "shape": "orbit", "cost": 25, "cd": 9.0, "mult": 0.42, "coef": 0.15, "n": 5, "r": 120.0, "dur": 9.0, "tick": 0.4, "col": STORM, "move": "rake2", "text": "A ring of cutting wind walks with you.",
			"runes": [
				{"name": "The Wider Ring", "r": 180.0, "say": "a far wider ring"},
				{"name": "Storm of Blades", "mult": 0.7, "say": "it cuts much deeper"},
				{"name": "Ring of Embers", "el": "fire", "sway": "burn", "mult": 0.48, "col": FIRE, "say": "a ring of fire"},
				{"name": "It Never Ends", "dur": 15.0, "say": "it lasts far longer than it takes to come back"}]},
		{"id": "spirit_host", "tag": "summon", "el": "shadow", "name": "Spirit Host", "shape": "hunt", "cost": 20, "cd": 16.0, "mult": 0.0, "n": 2, "dur": 18.0, "kind": "spirit", "mods": {"damage": 0.08}, "col": HOLY, "move": "rake3", "text": "Two spirits of old masters fight beside you, and their knowing eyes make you stronger.",
			"runes": [
				{"name": "Three Masters", "n": 3, "say": "three spirits"},
				{"name": "Masters of Iron", "mods": {"damage": 0.08, "guard": 0.2}, "say": "while they stand, you take 20% less harm"},
				{"name": "Masters of Breath", "mods": {"damage": 0.08, "power_gain": 0.7}, "say": "while they stand, Power comes 70% faster"},
				{"name": "Masters of the Fist", "mods": {"damage": 0.3}, "say": "while they stand, you deal 30% more damage"}]},
		{"id": "stillness", "tag": "guard", "el": "frost", "name": "Stillness", "shape": "cry", "cost": 15, "cd": 14.0, "mult": 0.0, "r": 0.0, "dur": 4.0, "ward": 0.3, "mods": {"guard": 0.5}, "col": HOLY, "move": "rake3", "text": "Nothing hurries you. A ward worth 30% of your life, and for 4 s half the harm.",
			"runes": [
				{"name": "Longer Stillness", "dur": 7.0, "say": "for 7 s"},
				{"name": "Healing Stillness", "heal": 0.25, "say": "it heals a quarter of your life"},
				{"name": "The Mountain", "ward": 0.6, "say": "a ward twice as strong"},
				{"name": "Before the Storm", "mods": {"guard": 0.5, "damage": 0.4}, "say": "and you deal 40% more damage while it lasts"}]},
		{"id": "breath_of_dawn", "tag": "power", "el": "fire", "name": "Breath of Dawn", "shape": "nova", "cost": 22, "cd": 6.0, "mult": 2.0, "r": 190.0, "kb": 160.0, "heal": 0.08, "col": HOLY, "move": "rake3", "text": "Light breaks out of you: it burns them and heals 8% of your life.",
			"runes": [
				{"name": "High Noon", "mult": 3.6, "say": "it burns them far harder"},
				{"name": "Gentle Dawn", "heal": 0.18, "say": "it heals 18% of your life"},
				{"name": "The Whole Sky", "r": 290.0, "say": "it reaches much farther"},
				{"name": "Three Dawns", "times": 3, "mult": 1.0, "say": "three times, one after another"}]},
		{"id": "great_bell", "tag": "power", "el": "storm", "name": "The Great Bell", "shape": "nova", "cost": 30, "cd": 3.5, "mult": 4.2, "heavy": true, "r": 175.0, "kb": 120.0, "wait": 0.45, "sway": "stun", "col": HOLY, "move": "rake3", "text": "Strike a bell nobody else can see. A moment later, everyone hears it.",
			"runes": [
				{"name": "Two Strokes", "times": 2, "mult": 2.9, "say": "it rings twice"},
				{"name": "Cathedral Bell", "r": 265.0, "say": "a far greater bell"},
				{"name": "Death Knell", "mult": 7.0, "cd": 5.0, "say": "one terrible stroke, a little slower"},
				{"name": "Hand Bell", "wait": 0.1, "cost": 18, "say": "at once, for little more than half"}]},
		{"id": "seven_names", "tag": "great", "el": "storm", "name": "Seven Unspoken Names", "shape": "strikes", "cost": 0, "cd": 32.0, "mult": 2.0, "heavy": true, "n": 7, "r": 420.0, "hit_r": 80.0, "col": SHADE, "move": "rake1", "text": "From one back to the next, seven times, before the first has fallen. Nothing touches you until the last.",
			"runes": [
				{"name": "Eleven Names", "n": 11, "say": "eleven names"},
				{"name": "Louder Names", "hit_r": 135.0, "mult": 2.5, "say": "each strike is wider and harder"},
				{"name": "Whispered Names", "cd": 20.0, "n": 6, "say": "six names, but far sooner again"},
				{"name": "Burning Names", "el": "fire", "sway": "burn", "mult": 2.6, "col": FIRE, "say": "each name burns"}]},
		{"id": "waking_hour", "tag": "great", "el": "fire", "name": "The Waking Hour", "shape": "cry", "cost": 0, "cd": 40.0, "mult": 0.0, "r": 220.0, "dur": 14.0, "heal": 0.2, "sway": "stun", "mods": {"attack_speed": 0.4, "power_gain": 1.0, "damage": 0.35, "move_speed": 0.2}, "col": HOLY, "move": "rake3", "text": "For 14 s you are awake and all else dreams: faster, stronger, full of Power.",
			"runes": [
				{"name": "Long Day", "dur": 20.0, "say": "for 20 s"},
				{"name": "Morning Fire", "mods": {"attack_speed": 0.4, "power_gain": 1.0, "damage": 0.8, "move_speed": 0.2}, "say": "+80% damage instead of 35%"},
				{"name": "Untouched", "mods": {"attack_speed": 0.4, "power_gain": 1.0, "damage": 0.35, "guard": 0.4}, "say": "and 40% less harm"},
				{"name": "Early Riser", "cd": 28.0, "say": "ready far sooner"}]}],
	"mage": [
		{"id": "fireball", "tag": "strike", "el": "fire", "name": "Fireball", "shape": "bomb", "cost": 20, "cd": 0.35, "mult": 2.8, "coef": 0.5, "n": 1, "spread": 0.0, "speed": 760.0, "r": 100.0, "life": 0.95, "sway": "burn", "col": FIRE, "move": "shot", "text": "It flies, and where it meets anyone it bursts.",
			"runes": [
				{"name": "Greater Fireball", "r": 165.0, "mult": 1.6, "cost": 26, "say": "a far larger burst"},
				{"name": "Three Embers", "n": 3, "spread": 34.0, "mult": 0.68, "say": "three smaller ones"},
				{"name": "White Heat", "mult": 2.0, "r": 80.0, "say": "smaller, and half again as hot"},
				{"name": "Burning Ground", "leaves": {"shape": "field", "mult": 0.16, "coef": 0.05, "r": 85.0, "dur": 3.0, "tick": 0.5}, "say": "the floor burns on where it burst"}]},
		{"id": "ice_teeth", "tag": "strike", "el": "frost", "name": "Teeth of Ice", "shape": "volley", "cost": 18, "cd": 0.3, "mult": 0.74, "coef": 0.35, "n": 5, "spread": 34.0, "speed": 1050.0, "pierce": 1, "life": 0.75, "look": "shard", "sway": "chill", "col": FROST, "move": "shot", "text": "Five shards of ice, each cold enough to slow what it cuts.",
			"runes": [
				{"name": "Nine Teeth", "n": 9, "spread": 60.0, "say": "nine shards"},
				{"name": "Long Teeth", "pierce": 5, "life": 1.1, "say": "they go through everyone, and farther"},
				{"name": "Fangs", "n": 2, "spread": 8.0, "mult": 1.9, "say": "two great fangs instead"},
				{"name": "Thin Ice", "cost": 10, "say": "nearly half the cost"}]},
		{"id": "leaping_light", "tag": "strike", "el": "storm", "name": "Leaping Light", "shape": "chain", "cost": 18, "cd": 0.3, "mult": 1.9, "coef": 0.5, "n": 6, "r": 300.0, "col": STORM, "move": "shot", "text": "Lightning that leaps from one to the next, six times.",
			"runes": [
				{"name": "Ten Leaps", "n": 10, "say": "ten leaps"},
				{"name": "Heavy Light", "n": 4, "mult": 2.3, "say": "four leaps, each twice as hard"},
				{"name": "Stunning Light", "sway": "stun", "mult": 1.2, "say": "it stuns all it finds"},
				{"name": "Wandering Light", "r": 460.0, "cost": 13, "say": "it leaps half again as far, for less"}]},
		{"id": "winters_heart", "tag": "power", "el": "frost", "name": "Winter's Heart", "shape": "orb", "n": 1, "cost": 28, "cd": 3.0, "mult": 0.5, "coef": 0.15, "speed": 200.0, "dur": 2.4, "r": 120.0, "tick": 0.2, "end": 2.4, "end_r": 165.0, "look": "ice", "sway": "chill", "col": FROST, "move": "shot", "text": "A slow heart of ice that cuts all around it, and breaks at the end of its way.",
			"runes": [
				{"name": "Two Hearts", "n": 2, "spread": 34.0, "mult": 0.3, "say": "two of them"},
				{"name": "The Breaking", "end": 5.2, "end_r": 220.0, "say": "it breaks far harder and wider"},
				{"name": "Blue Heart", "mult": 0.68, "say": "it cuts far deeper on its way"},
				{"name": "Warm Winter", "cd": 1.5, "cost": 20, "say": "twice as often, for less"}]},
		{"id": "three_heads", "tag": "summon", "el": "fire", "name": "Three Burning Heads", "shape": "sentry", "cost": 25, "cd": 9.0, "mult": 0.52, "coef": 0.15, "dur": 13.0, "rate": 0.55, "r": 440.0, "speed": 820.0, "max": 1, "heads": 3, "look": "heads", "sway": "burn", "col": FIRE, "move": "shot", "text": "A serpent with three heads comes out of the floor and spits fire at whoever is near.",
			"runes": [
				{"name": "Five Heads", "heads": 5, "say": "five heads"},
				{"name": "Heads of Ice", "el": "frost", "sway": "chill", "mult": 0.42, "col": FROST, "say": "they spit ice that slows"},
				{"name": "Two Serpents", "max": 2, "cd": 6.0, "say": "two may stand at once"},
				{"name": "Hungry Heads", "rate": 0.32, "say": "they spit nearly twice as often"}]},
		{"id": "white_silence", "tag": "power", "el": "frost", "name": "White Silence", "shape": "rain", "cost": 28, "cd": 8.0, "mult": 0.42, "coef": 0.12, "r": 210.0, "n": 26, "dur": 5.0, "hit_r": 74.0, "sway": "chill", "col": FROST, "move": "shot", "text": "Ice falls over a wide ground for 5 s, and nothing there moves quickly.",
			"runes": [
				{"name": "It Follows", "round": true, "say": "it falls around you and goes where you go"},
				{"name": "Deep Winter", "n": 40, "dur": 7.5, "say": "longer"},
				{"name": "Hailstones", "mult": 0.8, "n": 22, "say": "fewer stones, twice as heavy"},
				{"name": "The Whole Valley", "r": 310.0, "n": 38, "say": "over a far wider ground"}]},
		{"id": "burning_wall", "tag": "power", "el": "fire", "name": "Burning Wall", "shape": "field", "cost": 22, "cd": 6.0, "mult": 0.42, "coef": 0.12, "r": 72.0, "row": 5, "dur": 6.0, "tick": 0.5, "sway": "burn", "col": FIRE, "move": "shot", "text": "A wall of fire across their way.",
			"runes": [
				{"name": "The Long Wall", "row": 8, "say": "a wall half again as long"},
				{"name": "The High Wall", "mult": 0.72, "say": "it burns far hotter"},
				{"name": "The Cold Wall", "el": "frost", "sway": "chill", "mult": 0.5, "col": FROST, "say": "a wall of frost"},
				{"name": "Many Walls", "cd": 3.0, "cost": 15, "say": "twice as often, for less"}]},
		{"id": "thunderstep", "tag": "move", "el": "storm", "name": "Thunderstep", "shape": "blink", "cost": 10, "cd": 3.0, "mult": 1.5, "dist": 360.0, "r": 135.0, "sway": "stun", "col": STORM, "move": "shot", "text": "You are elsewhere, and the thunder arrives with you.",
			"runes": [
				{"name": "The Farther Step", "cd": 2.0, "dist": 460.0, "say": "farther and sooner again"},
				{"name": "Firestep", "el": "fire", "sway": "burn", "mult": 2.6, "r": 175.0, "col": FIRE, "say": "you arrive in a burst of fire"},
				{"name": "Froststep", "el": "frost", "sway": "chill", "leave": true, "mult": 2.6, "col": FROST, "say": "ice breaks where you stood"},
				{"name": "Featherstep", "cost": 0, "say": "for nothing"}]},
		{"id": "ring_of_frost", "tag": "power", "el": "frost", "name": "Ring of Frost", "shape": "nova", "cost": 18, "cd": 7.0, "mult": 1.7, "r": 210.0, "kb": 0.0, "sway": "chill", "col": FROST, "move": "shot", "text": "The cold goes out from you in a ring and stops them.",
			"runes": [
				{"name": "Black Ice", "sway": "stun", "say": "it freezes them where they stand"},
				{"name": "The Wide Ring", "r": 310.0, "say": "it goes much farther"},
				{"name": "Shattering Ring", "mult": 3.4, "say": "twice the damage"},
				{"name": "Quick Frost", "cd": 3.6, "say": "twice as often"}]},
		{"id": "mail_of_frost", "tag": "guard", "el": "frost", "name": "Mail of Frost", "shape": "cry", "cost": 15, "cd": 16.0, "mult": 0.0, "r": 150.0, "dur": 8.0, "ward": 0.35, "sway": "chill", "mods": {"armor": 0.25}, "col": FROST, "move": "shot", "text": "Ice closes round you: a ward worth 35% of your life, a quarter less harm for 8 s, and those near are chilled.",
			"runes": [
				{"name": "Thicker Ice", "ward": 0.65, "say": "a ward nearly twice as strong"},
				{"name": "Mail of Fire", "el": "fire", "sway": "burn", "mods": {"armor": 0.15, "skill_dmg": 0.35}, "col": FIRE, "say": "fire instead: +35% spell damage, a little less armour"},
				{"name": "Mail of Storms", "el": "storm", "mods": {"armor": 0.2, "power_gain": 0.8, "move_speed": 0.2}, "col": STORM, "say": "lightning instead: faster, and far more Power"},
				{"name": "Second Skin", "dur": 14.0, "say": "for 14 s"}]},
		{"id": "hungry_dark", "tag": "power", "el": "shadow", "name": "The Hungry Dark", "shape": "field", "cost": 25, "cd": 9.0, "mult": 0.45, "coef": 0.2, "r": 200.0, "dur": 2.8, "tick": 0.3, "pull": 260.0, "col": SHADE, "move": "shot", "text": "Open a hole in the world. It drags them in and chews.",
			"runes": [
				{"name": "The Larger Hole", "r": 260.0, "dur": 3.8, "say": "a larger hole that stays longer"},
				{"name": "Starving Dark", "mult": 0.78, "tick": 0.26, "say": "it chews far harder and faster"},
				{"name": "Small Hunger", "cd": 4.5, "cost": 14, "say": "twice as often, for little"},
				{"name": "Burning Dark", "el": "fire", "sway": "burn", "mult": 0.55, "col": FIRE, "say": "what falls in burns"}]},
		{"id": "falling_sun", "tag": "great", "el": "fire", "name": "Falling Sun", "shape": "rain", "cost": 0, "cd": 36.0, "mult": 11.0, "heavy": true, "r": 10.0, "n": 1, "dur": 0.7, "hit_r": 210.0, "sway": "burn", "col": FIRE, "move": "shot", "text": "Bring down a sun. The ground burns long after.",
			"leaves": {"shape": "field", "mult": 0.4, "coef": 0.1, "r": 190.0, "dur": 5.0, "tick": 0.5}, "runes": [
				{"name": "The Greater Sun", "mult": 13.0, "hit_r": 250.0, "say": "a greater sun"},
				{"name": "Three Suns", "n": 3, "mult": 4.3, "r": 160.0, "dur": 1.5, "say": "three smaller suns, one after another"},
				{"name": "Quick Dawn", "cd": 22.0, "say": "far sooner again"},
				{"name": "Frozen Sun", "el": "frost", "sway": "stun", "mult": 11.0, "col": FROST, "say": "a sun of ice that freezes all it falls on"}]}],
	"knight": [
		{"id": "shield_bash", "tag": "strike", "el": "storm", "name": "Shield Bash", "shape": "cone", "cost": 18, "cd": 0.5, "mult": 1.9, "heavy": true, "coef": 0.7, "r": 140.0, "arc": 110.0, "kb": 300.0, "col": HOLY, "move": "swing", "text": "The whole shield, in all their faces.",
			"runes": [
				{"name": "Ringing Skulls", "sway": "stun", "say": "it stuns"},
				{"name": "Wall of Iron", "arc": 200.0, "r": 175.0, "say": "much wider"},
				{"name": "Spiked Boss", "mult": 2.8, "kb": 60.0, "say": "it runs them through instead of throwing them"},
				{"name": "Burning Crest", "el": "fire", "sway": "burn", "mult": 2.2, "col": FIRE, "say": "it sets them alight"}]},
		{"id": "circling_bells", "tag": "strike", "el": "storm", "name": "Circling Bells", "shape": "spiral", "cost": 18, "cd": 0.35, "mult": 1.2, "coef": 0.4, "n": 1, "r": 300.0, "dur": 1.7, "size": 34.0, "col": HOLY, "move": "swing", "text": "A ringing hammer of light winds outward around you.",
			"runes": [
				{"name": "Twin Bells", "n": 2, "mult": 0.95, "say": "two hammers at a time"},
				{"name": "The Great Bell", "size": 58.0, "mult": 1.7, "say": "one huge hammer that hits harder"},
				{"name": "Frozen Bell", "el": "frost", "sway": "chill", "r": 390.0, "dur": 2.2, "col": FROST, "say": "it chills, and winds out farther"},
				{"name": "Evening Bells", "cost": 10, "say": "nearly half the cost"}]},
		{"id": "oath_wave", "tag": "power", "el": "storm", "name": "Oath Wave", "shape": "wave", "n": 1, "cost": 25, "cd": 5.0, "mult": 2.8, "heavy": true, "w": 120.0, "len": 640.0, "speed": 820.0, "sway": "stun", "col": HOLY, "move": "cut3", "text": "Break the ground with an oath: a wall of light stuns all it passes.",
			"runes": [
				{"name": "Three Oaths", "n": 3, "spread": 40.0, "mult": 2.1, "say": "three walls instead of one"},
				{"name": "The Long Word", "len": 1050.0, "w": 175.0, "say": "a wider wall that crosses the whole room"},
				{"name": "Burning Word", "el": "fire", "sway": "burn", "mult": 3.9, "col": FIRE, "say": "a wall of fire instead: far more damage, no stun"},
				{"name": "Often Sworn", "cd": 2.6, "cost": 18, "say": "nearly twice as often"}]},
		{"id": "reaping_circle", "tag": "strike", "el": "fire", "name": "Reaping Circle", "shape": "whirl", "cost": 20, "cd": 0.2, "mult": 0.32, "coef": 0.2, "r": 125.0, "dur": 1.1, "tick": 0.14, "col": STEEL, "move": "special", "text": "Spin with the blade out and walk through them. Hold to keep turning.",
			"runes": [
				{"name": "Red Harvest", "r": 160.0, "sway": "burn", "say": "a wider circle that sets them alight"},
				{"name": "Cold Steel", "el": "frost", "sway": "chill", "mult": 0.38, "col": FROST, "say": "it freezes what it cuts, and cuts deeper"},
				{"name": "Endless Turn", "cost": 11, "dur": 1.6, "say": "half the cost, and it turns longer"},
				{"name": "Heavy Blade", "tick": 0.24, "mult": 0.78, "heavy": true, "say": "slower turns, each a heavy blow"}]},
		{"id": "iron_charge", "tag": "move", "el": "shadow", "name": "Iron Charge", "shape": "rush", "cost": 10, "cd": 4.0, "mult": 1.9, "heavy": true, "dist": 340.0, "w": 90.0, "col": HOLY, "move": "dash", "text": "Shield up and straight through the middle of them.",
			"runes": [
				{"name": "The Longer Road", "dist": 480.0, "cd": 3.0, "say": "farther and sooner again"},
				{"name": "Wake of Fire", "el": "fire", "sway": "burn", "mult": 2.6, "col": FIRE, "say": "it burns, and strikes harder"},
				{"name": "Broad Shoulders", "w": 150.0, "sway": "stun", "say": "much wider, and it stuns"},
				{"name": "At a Run", "cd": 1.9, "cost": 6, "say": "twice as often, for less"}]},
		{"id": "falling_star", "tag": "move", "el": "fire", "name": "Falling Star", "shape": "leap", "cost": 15, "cd": 5.5, "mult": 2.6, "heavy": true, "dist": 420.0, "r": 180.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Leap and strike like a burning stone from the sky.",
			"runes": [
				{"name": "Crater", "r": 230.0, "sway": "stun", "say": "a wider crash that stuns"},
				{"name": "Quick Star", "cd": 3.0, "cost": 9, "say": "far sooner again, for less"},
				{"name": "Heavy Star", "mult": 4.2, "cd": 6.5, "say": "a crushing blow, a little slower to come back"},
				{"name": "Star of Mercy", "heal": 0.12, "say": "it heals 12% of your life"}]},
		{"id": "deep_pull", "tag": "power", "el": "shadow", "name": "The Deep Pull", "shape": "pull", "cost": 20, "cd": 6.0, "mult": 2.3, "heavy": true, "r": 330.0, "sway": "stun", "col": SHADE, "move": "slam", "text": "Your weight drags every foe around to your feet, then falls on them.",
			"runes": [
				{"name": "The Deeper Pull", "cd": 4.2, "r": 400.0, "say": "farther and sooner again"},
				{"name": "Crushing Weight", "mult": 3.8, "say": "it falls on them far harder"},
				{"name": "Frozen Depth", "el": "frost", "sway": "chill", "cost": 8, "mult": 2.6, "col": FROST, "say": "it chills instead of stunning, for less than half the cost"},
				{"name": "Depth of Fire", "el": "fire", "sway": "burn", "mult": 2.9, "col": FIRE, "say": "it sets them alight"}]},
		{"id": "hallowed_ground", "tag": "power", "el": "fire", "name": "Hallowed Ground", "shape": "field", "cost": 24, "cd": 9.0, "mult": 0.42, "coef": 0.12, "r": 175.0, "dur": 7.0, "tick": 0.5, "shelter": {"guard": 0.2}, "sway": "burn", "col": HOLY, "move": "slam", "text": "This floor is yours now. It burns them, and on it you take a fifth less harm.",
			"runes": [
				{"name": "Sanctuary", "shelter": {"guard": 0.42}, "say": "on it you take 42% less harm"},
				{"name": "Altar", "mend": 0.018, "say": "on it 1.8% of your life comes back every half second"},
				{"name": "Pyre", "mult": 0.78, "say": "it burns them far hotter"},
				{"name": "The Whole Nave", "r": 260.0, "say": "a far wider ground"}]},
		{"id": "iron_vow", "tag": "guard", "el": "frost", "name": "Iron Vow", "shape": "cry", "cost": 15, "cd": 16.0, "mult": 0.0, "r": 0.0, "dur": 6.0, "ward": 0.35, "mods": {"guard": 0.45}, "col": STEEL, "move": "swing", "text": "You will not fall. A ward worth 35% of your life, and for 6 s nearly half the harm.",
			"runes": [
				{"name": "The Longer Vow", "dur": 10.0, "say": "for 10 s"},
				{"name": "Vow of Blood", "heal": 0.25, "say": "it heals a quarter of your life"},
				{"name": "Vow of Wrath", "mods": {"guard": 0.35, "damage": 0.5}, "say": "+50% damage while it lasts, a little less iron"},
				{"name": "Often Tested", "cd": 10.0, "say": "ready far sooner"}]},
		{"id": "old_guard", "tag": "summon", "el": "shadow", "name": "The Old Guard", "shape": "hunt", "cost": 20, "cd": 18.0, "mult": 0.0, "n": 3, "dur": 16.0, "kind": "soldier", "mods": {"guard": 0.08}, "col": HOLY, "move": "swing", "text": "Three who died for this cause get up again and stand before you.",
			"runes": [
				{"name": "Five Shields", "n": 5, "say": "five of them"},
				{"name": "The Captain", "n": 1, "kind": "guardian", "say": "their captain alone, worth all of them"},
				{"name": "Shield Wall", "mods": {"guard": 0.28}, "say": "while they stand you take 28% less harm"},
				{"name": "For the Banner", "mods": {"guard": 0.08, "damage": 0.28}, "say": "while they stand you deal 28% more damage"}]},
		{"id": "day_of_stones", "tag": "great", "el": "fire", "name": "Day of Stones", "shape": "rain", "cost": 0, "cd": 38.0, "mult": 3.2, "heavy": true, "r": 210.0, "n": 6, "dur": 2.4, "hit_r": 135.0, "sway": "burn", "col": FIRE, "move": "quake", "text": "Six great burning stones, called down one after another.",
			"runes": [
				{"name": "Nine Stones", "n": 9, "dur": 3.0, "say": "nine stones"},
				{"name": "One Mountain", "n": 3, "mult": 8.0, "hit_r": 215.0, "say": "three mountains instead of six stones"},
				{"name": "Hail of Stones", "n": 17, "mult": 1.6, "hit_r": 100.0, "r": 290.0, "dur": 3.0, "say": "seventeen smaller stones over a wide ground"},
				{"name": "Stones of the North", "el": "frost", "sway": "stun", "mult": 3.6, "col": FROST, "say": "stones of ice that stun"}]},
		{"id": "oath_kept", "tag": "great", "el": "storm", "name": "The Oath Kept", "shape": "cry", "cost": 0, "cd": 40.0, "mult": 0.0, "r": 240.0, "dur": 13.0, "mods": {"damage": 0.7, "attack_speed": 0.3, "guard": 0.15}, "sway": "stun", "col": HOLY, "move": "cut2", "text": "Every vow at once: for 13 s you strike harder and faster, and little touches you.",
			"runes": [
				{"name": "Long Fury", "dur": 18.0, "heal": 0.3, "say": "longer, and it heals 30% of your life"},
				{"name": "Iron Fury", "mods": {"damage": 0.55, "attack_speed": 0.2, "guard": 0.45}, "say": "45% less harm while it lasts, a little less fury"},
				{"name": "Swift Fury", "cd": 30.0, "mods": {"damage": 0.5, "attack_speed": 0.55, "guard": 0.1, "move_speed": 0.25}, "say": "far faster hands and feet, and ready sooner"},
				{"name": "Red Fury", "mods": {"damage": 1.15, "attack_speed": 0.3}, "say": "+115% damage, and nothing for safety"}]}],
}

static func of(cls: String) -> Array:
	return SKILLS.get(cls, []) as Array

static var _by_id: Dictionary = {}      ## spell id -> it (ids are one of a kind across the classes)
static func find(id: String) -> Dictionary:
	if _by_id.is_empty():
		for c in SKILLS:
			for s in SKILLS[c]: _by_id[s.id] = s
	return _by_id.get(id, {}) as Dictionary

static func spell(cls: String, id: String) -> Dictionary:
	for s in of(cls):
		if s.id == id: return s
	return {}

## Which of a spell's four enhancements is in use (-1: none). tree: what is learned for this class (GemData).
static func rune_of(id: String, tree: Dictionary) -> int:
	var k := int((tree.get("pick", {}) as Dictionary).get(id, -1))
	return k if (tree.get("own", {}) as Dictionary).has("%s:%d" % [id, k]) else -1

## A spell as its enhancement leaves it.
static func with_rune(s: Dictionary, k: int) -> Dictionary:
	var out := s.duplicate()
	if k >= 0:
		out.merge((s.runes as Array)[k] as Dictionary, true)
		out["name"] = s.name
	return out

## Is this spell meant by `who`: its id, "tag:<its tag>" or "*"?
static func meant(who: String, s: Dictionary) -> bool:
	return who == "*" or who == s.get("id", "") or (who.begins_with("tag:") and who.substr(4) == s.get("tag", ""))
